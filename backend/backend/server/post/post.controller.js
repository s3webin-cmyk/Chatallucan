const Post = require("./post.model");
const User = require("../user/user.model");
const Like = require("../like/like.model");
const Comment = require("../comment/comment.model");
const Block = require("../block/block.model");
const UserGift = require("../userGift/userGift.model");
const Setting = require("../setting/setting.model");
const Admin = require("../admin/admin.model");
const LiveUser = require("../liveUser/liveUser.model");
const Follow = require("../follow/follow.model");

const config = require("../../config");
const { baseURL } = config;
const mongoose = require("mongoose");
const crypto = require("crypto");

const getDeterministicObjectId = (idStr) => {
  const hash = crypto.createHash("md5").update(idStr).digest("hex").substring(0, 24);
  return new mongoose.Types.ObjectId(hash);
};

const captionService = require("../ai/caption_service");
const moderationService = require("../ai/moderation_service");
const ffmpeg = require("fluent-ffmpeg");
const fs = require("fs");
const path = require("path");
const net = require("net");

const storageRoot = path.resolve(__dirname, "../../storage");
const viewedPostCache = new Map();
const VIEW_DEDUP_TTL_MS = 24 * 60 * 60 * 1000;

function safeUnlinkStorageFile(fileUrl) {
  if (!fileUrl || typeof fileUrl !== "string") return;
  const normalized = fileUrl.replace(/\\/g, "/");
  const markerIdx = normalized.indexOf("storage/");
  if (markerIdx === -1) return;
  const relPart = normalized.slice(markerIdx + "storage/".length);
  if (!relPart) return;
  const resolved = path.resolve(storageRoot, relPart);
  if (!resolved.startsWith(storageRoot + path.sep)) return;
  if (fs.existsSync(resolved) && fs.statSync(resolved).isFile()) {
    fs.unlinkSync(resolved);
  }
}

function isPrivateOrLoopbackHost(hostname) {
  if (!hostname) return true;
  const host = hostname.toLowerCase().replace(/^\[|\]$/g, "");
  if (host === "localhost" || host.endsWith(".localhost") || host === "0.0.0.0") {
    return true;
  }
  const ipVersion = net.isIP(host);
  if (ipVersion === 4) {
    const parts = host.split(".").map(Number);
    if (parts[0] === 127) return true; // 127.0.0.0/8
    if (parts[0] === 10) return true; // 10.0.0.0/8
    if (parts[0] === 172 && parts[1] >= 16 && parts[1] <= 31) return true; // 172.16.0.0/12
    if (parts[0] === 192 && parts[1] === 168) return true; // 192.168.0.0/16
    if (parts[0] === 169 && parts[1] === 254) return true; // 169.254.0.0/16 link-local / metadata
    if (parts[0] === 0) return true;
  } else if (ipVersion === 6) {
    if (host === "::1" || host === "::" || host.startsWith("fe80:") || host.startsWith("fc") || host.startsWith("fd")) {
      return true;
    }
    if (host.startsWith("::ffff:")) {
      return isPrivateOrLoopbackHost(host.slice("::ffff:".length));
    }
  }
  return false;
}

function isSafeClientMediaUrl(val) {
  if (val === "") return true;
  if (typeof val !== "string") return false;
  const trimmed = val.trim();
  if (!trimmed) return true;
  if (trimmed.includes("\0") || trimmed.includes("\\")) return false;
  if (trimmed.includes("..") || /%2e%2e/i.test(trimmed)) return false;
  let parsed;
  try {
    parsed = new URL(trimmed);
  } catch (_) {
    return false;
  }
  if (parsed.protocol !== "http:" && parsed.protocol !== "https:") {
    return false;
  }
  if (isPrivateOrLoopbackHost(parsed.hostname)) {
    return false;
  }
  const idx = parsed.pathname.indexOf("/storage/");
  if (idx !== -1) {
    const rel = parsed.pathname.slice(idx + "/storage/".length);
    const resolved = path.resolve(storageRoot, rel);
    if (!resolved.startsWith(storageRoot + path.sep)) return false;
  }
  return true;
}

function isAuthorizedPostActor(req, post) {
  if (req.admin) return true;
  if (req.user) {
    if (req.user.isAdmin || req.user.isAppAdmin) return true;
    return String(post.userId) === String(req.user._id);
  }
  const callerId = (req.query.userId || req.body?.userId || "").toString().trim();
  if (!callerId || !mongoose.Types.ObjectId.isValid(callerId)) return false;
  return String(post.userId) === callerId;
}

exports.addPost = async (req, res) => {
  try {
    if (!req.body.userId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    
    // Allow post if it has EITHER an image, a video, OR a text description.
    const hasImage = Boolean(req.files?.postImage && req.files.postImage[0]);
    const hasVideo = Boolean(req.files?.video && req.files.video[0]);
    const hasDescription = req.body.description && req.body.description.trim().length > 0;
    
    if (!hasImage && !hasVideo && !hasDescription) {
      return res.status(200).json({ status: false, message: "Please enter some text, or upload an image/video" });
    }

    const userId = await User.findById(req.body.userId);
    if (!userId) {
      return res.status(200).json({ status: false, message: "User does not exists !" });
    }

    const setting = await Setting.findOne({});

    const post = new Post();
    post.userId = req.body.userId;
    post.isFake = userId.isFake; // Inherit isFake status
    post.description = req.body.description;
    if (req.files?.postImage && req.files.postImage[0]) {
      post.postImage = baseURL + req.files.postImage[0].path;
    }
    if (req.files?.video && req.files.video[0]) {
        let videoPath = req.files.video[0].path;
        const trimStart = req.body.trimStart; // in seconds
        const trimEnd = req.body.trimEnd;   // in seconds
        const musicUrl = req.body.musicUrl;   // optional music to merge

        if (musicUrl && !isSafeClientMediaUrl(musicUrl)) {
          return res.status(400).json({ status: false, message: "Invalid musicUrl" });
        }

        // If trimming or music replacement is requested, process on server
        if (trimStart || trimEnd || musicUrl) {
           const outputName = "processed_" + Date.now() + ".mp4";
           const outputPath = path.join("storage", outputName);
           
           try {
             let command = ffmpeg(videoPath);
             
             if (trimStart && trimEnd) {
               command = command.setStartTime(trimStart).setDuration(trimEnd - trimStart);
             } else if (trimStart) {
               command = command.setStartTime(trimStart);
             }

             if (musicUrl) {
               // Replace original audio with selected music
               // musicUrl might be a full URL, we need to handle it or download it.
               // For now, assume it's a relative path or we download it.
               // Simple version: just use the audio stream from musicUrl
               command = command.input(musicUrl).outputOptions("-map 0:v:0").outputOptions("-map 1:a:0").outputOptions("-shortest");
             }

             await new Promise((resolve, reject) => {
               command.output(outputPath)
                 .on("end", () => resolve())
                 .on("error", (err) => reject(err))
                 .run();
             });
             
             post.video = baseURL + outputPath;
           } catch (err) {
             console.log("FFmpeg Processing Error:", err);
             // Fallback to original video if processing fails
             post.video = baseURL + videoPath;
           }
        } else {
           post.video = baseURL + videoPath;
        }

        // Generate thumbnail if no image was uploaded
        if (!req.files?.postImage) {
           const thumbName = "thumb_" + Date.now() + ".png";
           const localVideoPath = req.files.video[0].path; // Use fresh local path, not the URL
           try {
             await new Promise((resolve, reject) => {
               ffmpeg(localVideoPath)
                 .screenshots({
                   timestamps: [0.0],
                   filename: thumbName,
                   folder: "storage",
                   size: "640x?"
                 })
                 .on("end", resolve)
                 .on("error", (err) => { console.log("Thumbnail error:", err); resolve(); /* Don't reject - fallback gracefully */ });
             });
             const thumbPath = "storage/" + thumbName;
             if (fs.existsSync(thumbPath)) {
               post.postImage = baseURL + thumbPath;
             }
           } catch (e) {
             console.log("Error generating thumbnail: ", e);
           }
        }
    }

    if (req.body.musicUrl) {
      post.musicUrl = req.body.musicUrl;
      post.audio = req.body.musicUrl;
    }
    if (req.body.songTitle) {
      post.songTitle = req.body.songTitle;
    }

    post.isCollection = req.body.isCollection === "true" || req.body.isCollection === true;
    post.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await post.save();

    // Async AI caption generation (does not block response)
    if (setting?.isAICaption && post.video) {
      captionService.transcribeVideo(post.video).then(async (result) => {
        if (result.status && result.caption) {
          post.aiCaption = result.caption;
          await post.save();
        }
      }).catch((e) => console.log("Caption error:", e.message));
    }

    // Async content moderation (does not block response)
    if (setting?.isContentFiltering) {
      const mediaUrl = post.video || post.postImage;
      const mediaType = post.video ? "video" : "image";
      if (mediaUrl) {
        moderationService.moderateURL(mediaUrl, mediaType).then(async (result) => {
          if (result.status) {
            post.isFlagged = result.isFlagged;
            post.moderationScore = result.score;
            post.moderationReasons = result.reasons;
            await post.save();
          }
        }).catch((e) => console.log("Moderation error:", e.message));
      }
    }

    return res.status(200).json({
      status: true,
      message: "Post Successfully......!",
      post,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.deletePost = async (req, res) => {
  try {
    if (!req.query.postId || !mongoose.Types.ObjectId.isValid(req.query.postId)) {
      return res.status(400).json({ status: false, message: "Valid postId is required" });
    }

    const post = await Post.findById(req.query.postId);
    if (!post) {
      return res.status(404).json({ status: false, message: "Post not found" });
    }

    if (!isAuthorizedPostActor(req, post)) {
      return res.status(403).json({ status: false, message: "Forbidden: only the post owner or admin can delete this post" });
    }

    safeUnlinkStorageFile(post.postImage);
    safeUnlinkStorageFile(post.video);

    await Promise.all([Like.deleteMany({ postId: post._id }), Comment.deleteMany({ postId: post._id }), UserGift.deleteMany({ postId: post._id }), Post.deleteOne({ _id: post._id })]);

    return res.status(200).json({
      status: true,
      message: "Successfully Delete Post......!",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.showPost = async (req, res) => {
  try {
    if (!req.query.loginUser) {
      return res.status(200).json({ status: false, message: "OOps ! Invalid details!!" });
    }

    const loginUserIdStr = String(req.query.loginUser).replace(/[^a-fA-F0-9]/g, "");
    if (loginUserIdStr.length !== 24) {
      return res.status(200).json({ status: false, message: "OOps ! Invalid details!!" });
    }

    const loginUserId = new mongoose.Types.ObjectId(loginUserIdStr);

    const [user, array1, array2] = await Promise.all([
      User.findOne({ _id: loginUserId }),
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
    ]);

    let loginUser = user;
    if (!loginUser) {
      loginUser = await Admin.findById(loginUserId);
      if (!loginUser) {
        return res.status(200).json({ status: false, message: "Invalid Login User Details" });
      }
    }

    const validBlockUser = [...array1, ...array2]
      .map(id => String(id).replace(/[^a-fA-F0-9]/g, ""))
      .filter(id => id.length === 24)
      .map(id => new mongoose.Types.ObjectId(id));

    const matchQuery = {
      isCollection: { $ne: true },
    };
    const userConditions = [{ userId: { $nin: validBlockUser } }];
    const targetUserIdStr = req.query.userId ? String(req.query.userId).replace(/[^a-fA-F0-9]/g, "") : null;
    if (targetUserIdStr === String(loginUser._id)) {
      delete matchQuery.isCollection;
    }
    if (targetUserIdStr && targetUserIdStr.length === 24) {
      userConditions.push({ userId: { $eq: new mongoose.Types.ObjectId(targetUserIdStr) } });
    }
    matchQuery.$and = userConditions;

    const userPost = await Post.aggregate([
      {
        $match: matchQuery,
      },
      {
        $sort: { createdAt: -1 },
      },
      {
        $lookup: {
          from: "users",
          as: "userId",
          localField: "userId",
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: "$userId",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $lookup: {
          from: "comments",
          as: "comment",
          localField: "_id",
          foreignField: "postId",
        },
      },
      {
        $lookup: {
          from: "likes",
          as: "userLike",
          let: { postId: "$_id" },
          pipeline: [
            {
              $match: { $expr: { $eq: ["$$postId", "$postId"] } },
            },
            {
              $lookup: {
                localField: "userId",
                foreignField: "_id",
                from: "users",
                as: "userId",
              },
            },
            {
              $unwind: {
                path: "$userId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $sort: { createdAt: -1 },
            },
            {
              $project: {
                _id: 1,
                postId: 1,
                userId: "$userId._id",
                name: "$userId.name",
                profileImage: "$userId.profileImage",
              },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "usergifts",
          as: "userGift",
          let: { postId: "$_id" },
          pipeline: [
            {
              $match: { $expr: { $eq: ["$$postId", "$postId"] } },
            },
            {
              $lookup: {
                localField: "userId",
                foreignField: "_id",
                from: "users",
                as: "userId",
              },
            },
            {
              $unwind: {
                path: "$userId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $lookup: {
                localField: "giftId",
                foreignField: "_id",
                from: "gifts",
                as: "giftId",
              },
            },
            {
              $unwind: {
                path: "$giftId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $sort: { createdAt: -1 },
            },
            {
              $project: {
                _id: 1,
                postId: 1,
                userId: "$userId._id",
                name: "$userId.name",
                profileImage: "$userId.profileImage",
                gift: "$giftId.image",
              },
            },
          ],
        },
      },
      {
        $addFields: {
          isLike: {
            $size: {
              $filter: {
                input: "$userLike",
                cond: {
                  $and: [
                    {
                      $eq: ["$$this.postId", "$_id"],
                      $eq: ["$$this.userId", loginUser._id],
                    },
                  ],
                },
              },
            },
          },
        },
      },
      {
        $project: {
          postImage: 1,
          video: 1,
          audio: { $ifNull: ["$audio", { $ifNull: ["$musicUrl", ""] }] },
          musicUrl: { $ifNull: ["$musicUrl", { $ifNull: ["$audio", ""] }] },
          songTitle: { $ifNull: ["$songTitle", "Original Sound - Chat All U Can Music"] },
          description: 1,
          date: 1,
          isCollection: { $ifNull: ["$isCollection", false] },
          createdAt: 1,
          views: { $ifNull: ["$views", 0] },
          userLike: { $slice: ["$userLike", 2] },
          isLike: { $cond: [{ $eq: ["$isLike", 1] }, true, false] },
          like: { $size: "$userLike" },
          comment: { $size: "$comment" },
          gift: { $size: "$userGift" },
          userGift: { $slice: ["$userGift", 2] },
          userId: "$userId._id",
          name: "$userId.name",
          email: "$userId.email",
          isLive: "$userId.isLive",
          profileImage: "$userId.profileImage",
          isFake: { $ifNull: ["$isFake", "$userId.isFake", false] },
        },
      },
    ]);

    // Fake user mock posts removed to fix infinite empty ash screen issue
    const uniqueMap = new Map();
    userPost.forEach(p => uniqueMap.set(p._id.toString(), p));
    let uniqueUserPost = Array.from(uniqueMap.values());

    uniqueUserPost.sort((a, b) => {
      if (a.isFake !== b.isFake) {
        return a.isFake ? 1 : -1;
      }
      return new Date(b.createdAt) - new Date(a.createdAt);
    });

    return res.status(200).json({
      status: true,
      message: "Successfully Post Show!!",
      userPost: uniqueUserPost,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getForYouFeed = async (req, res) => {
  try {
    if (!req.query.loginUser) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const loginUserIdStr = String(req.query.loginUser).replace(/[^a-fA-F0-9]/g, "");
    if (loginUserIdStr.length !== 24) {
       return res.status(200).json({ status: false, message: "Invalid user identity format" });
    }

    const loginUserId = new mongoose.Types.ObjectId(loginUserIdStr);
    
    // 1. Get Blocked & Followed Users
    const [blocked1, blocked2, followedIds] = await Promise.all([
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
      Follow.find({ from: loginUserId }).distinct("to")
    ]);
    const blockedIds = [...blocked1, ...blocked2].map(id => id.toString());

    // 2. Fetch High-Performing Live Streams (>= 0 coins - ADJUSTED FROM 3000)
    // Only fetch streams with a valid non-empty token AND created within last 24 hours
    const liveStreamCutoff = new Date(Date.now() - 24 * 60 * 60 * 1000);
    const highLive = await LiveUser.find({
      userId: { $nin: blockedIds },
      coin: { $gte: 0 },
      token: { $type: "string", $ne: "" },
      createdAt: { $gte: liveStreamCutoff }
    }).populate("userId");

    // 3. Fetch High-Performing Content (All Posts)
    const highVideos = await Post.find({
      userId: { $nin: blockedIds },
      views: { $gte: 0 },
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(20);

    // 4. Fetch Followed Content (Live & Videos)
    const followedLive = await LiveUser.find({
      userId: { $in: followedIds, $nin: blockedIds },
      coin: { $lt: 3000 }, // Exclude if already in high-performing
      token: { $type: "string", $ne: "" },
      createdAt: { $gte: liveStreamCutoff }
    }).populate("userId");

    const followedVideos = await Post.find({
      userId: { $in: followedIds, $nin: blockedIds },
      views: { $lt: 300 }, // Exclude if already in high-performing
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(20);

    // 5. Combine and Normalize
    let unifiedFeed = [];

    // Add Live Streams
    [...highLive, ...followedLive].forEach(live => {
      // Skip stale entries where user was deleted
      if (!live.userId) return;
      const profileImg = live.userId.profileImage || live.profileImage || "";

      // Force profileImage as cover if requested for thumbnails
      const thumbnailCover = live.userId ? live.userId.profileImage : (live.profileImage || live.coverImage);
      
      const liveTypes = ["Solo Live", "Multi-Live", "Audio-Party"];
      const liveTypeDesc = (live.type >= 0 && live.type < liveTypes.length) ? liveTypes[live.type] : "Live";

      unifiedFeed.push({
        _id: live._id,
        isLive: true,
        type: live.type, // 0: Normal, 1: Multi, 2: Audio
        liveType: liveTypeDesc,
        userId: live.userId ? live.userId._id : null,
        name: live.userId ? live.userId.name : live.name,
        profileImage: live.userId ? live.userId.profileImage : live.profileImage,
        coverImage: thumbnailCover,
        token: live.token,
        channel: live.channel,
        coin: live.coin,
        view: live.view,
        liveStreamingId: live.liveStreamingId,
        agoraUID: live.agoraUID,
        createdAt: live.createdAt,
        isFollowed: followedIds.includes(live.userId?._id.toString()),
        isFake: live.userId ? (live.userId.isFake || false) : false,
        video: live.userId ? (live.userId.video || "") : ""
      });
    });

    // Add Videos and format populated objects
    const formatPost = (post) => {
      const p = { ...post._doc };
      if (p.userId && p.userId._id) {
        p.name = p.userId.name;
        p.email = p.userId.email;
        p.profileImage = p.userId.profileImage;
        p.isFake = p.userId.isFake || false;
        p.userId = p.userId._id;
      }
      p.isLive = false;
      p.isLike = false;
      p.like = post.like || 0;
      p.comment = post.comment || 0;
      p.gift = post.gift || 0;
      return p;
    };

    [...highVideos, ...followedVideos].forEach(post => {
      unifiedFeed.push(formatPost(post));
    });

    // Fake user posts removed to allow feed to end naturally
    
    const uniqueMap = new Map();
    unifiedFeed.forEach(p => uniqueMap.set(p._id.toString(), p));
    unifiedFeed = Array.from(uniqueMap.values());
    unifiedFeed.sort((a, b) => {
      // Prioritize normal users (isFake: false) over fake users (isFake: true)
      if (a.isFake !== b.isFake) {
        return a.isFake ? 1 : -1;
      }
      return new Date(b.createdAt) - new Date(a.createdAt);
    });

    return res.status(200).json({
      status: true,
      message: "For You feed retrieved successfully",
      userPost: unifiedFeed
    });

  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getStoryFeed = async (req, res) => {
  try {
    const loginUserIdStr = String(req.query.userId || req.query.loginUser || "").replace(/[^a-fA-F0-9]/g, "");
    if (loginUserIdStr.length !== 24) {
       return res.status(200).json({ status: false, message: "Invalid user identity format" });
    }

    const loginUserId = new mongoose.Types.ObjectId(loginUserIdStr);
    const User = require("../user/user.model");
    
    const followedIds = await Follow.find({ from: loginUserId }).distinct("to");

    // Retrieve blocked users to filter them out of the feed
    const [array1, array2] = await Promise.all([
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
    ]);
    const blockedIds = [...array1, ...array2].map(id => id.toString());

    // 1. Followed Stories (Strictly NO videos)
    const followedStories = await Post.find({
      userId: { $in: followedIds, $nin: blockedIds },
      $or: [
        { video: { $exists: false } },
        { video: null },
        { video: "" }
      ],
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(30);

    // 2. Global Stories (Strictly NO videos)
    const globalStories = await Post.find({
      userId: { $nin: [...blockedIds, ...followedIds] },
      $or: [
        { video: { $exists: false } },
        { video: null },
        { video: "" }
      ],
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(30);

    let unifiedFeed = [];

    const formatPost = (post) => {
      const p = { ...post._doc };
      if (p.userId && p.userId._id) {
        p.name = p.userId.name;
        p.email = p.userId.email;
        p.profileImage = p.userId.profileImage;
        p.isFake = p.userId.isFake || false;
        p.userId = p.userId._id;
      }
      p.isLive = false;
      p.isLike = false;
      return p;
    };

    followedStories.forEach(post => unifiedFeed.push(formatPost(post)));
    globalStories.forEach(post => unifiedFeed.push(formatPost(post)));

    // Fake user mock posts removed to fix infinite empty ash screen issue

    const uniqueMap = new Map();
    unifiedFeed.forEach(p => uniqueMap.set(p._id.toString(), p));
    unifiedFeed = Array.from(uniqueMap.values());
    unifiedFeed.sort((a, b) => {
      // Prioritize normal users (isFake: false) over fake users (isFake: true)
      if (a.isFake !== b.isFake) {
        return a.isFake ? 1 : -1;
      }
      return new Date(b.createdAt) - new Date(a.createdAt);
    });

    return res.status(200).json({
      status: true,
      message: "Story feed retrieved successfully",
      userPost: unifiedFeed
    });

  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};


exports.getPostById = async (req, res) => {
  try {
    if (!req.query.loginUser || !req.query.postId) {
      return res.status(200).json({ status: false, message: "OOps ! Invalid details!!" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.loginUser) || !mongoose.Types.ObjectId.isValid(req.query.postId)) {
      return res.status(400).json({ status: false, message: "Invalid loginUser or postId" });
    }

    const loginUserId = new mongoose.Types.ObjectId(req.query.loginUser);
    const postId = new mongoose.Types.ObjectId(req.query.postId);

    const [user, post, array1, array2] = await Promise.all([
      User.findOne({ _id: loginUserId }),
      Post.findById(postId),
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
    ]);

    let loginUser = user;
    if (!loginUser) {
      const admin = await Admin.findById(loginUserId);
      if (!admin) {
        return res.status(200).json({ status: false, message: "LoginUser does not found!!" });
      }
      loginUser = admin;
    }

    if (!post) {
      return res.status(200).json({ status: false, message: "No data found!!" });
    }

    const blockUser = [...array1, ...array2];

    var matchQuery;
    if (req.query.userId) {
      if (!mongoose.Types.ObjectId.isValid(req.query.userId)) {
        return res.status(400).json({ status: false, message: "Invalid userId" });
      }
      var userPost_ = await Post.findOne({ userId: req.query.userId });
      if (!userPost_) {
        return res.status(200).json({
          status: true,
          message: "get particular post Successfully!!",
          userPost: [],
        });
      }

      matchQuery = {
        $and: [{ userId: { $eq: userPost_.userId } }, { userId: { $nin: blockUser } }, { _id: { $eq: post._id } }],
      };
    } else {
      matchQuery = {
        $and: [{ userId: { $ne: null } }, { userId: { $nin: blockUser } }, { _id: { $eq: post._id } }],
      };
    }

    const userPost = await Post.aggregate([
      {
        $match: matchQuery,
      },
      {
        $sort: { createdAt: -1 },
      },
      {
        $lookup: {
          from: "users",
          as: "userId",
          localField: "userId",
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: "$userId",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $lookup: {
          from: "comments",
          as: "comment",
          localField: "_id",
          foreignField: "postId",
        },
      },
      {
        $lookup: {
          from: "likes",
          as: "userLike",
          let: { postId: "$_id" },
          pipeline: [
            {
              $match: { $expr: { $eq: ["$$postId", "$postId"] } },
            },
            {
              $lookup: {
                localField: "userId",
                foreignField: "_id",
                from: "users",
                as: "userId",
              },
            },
            {
              $unwind: {
                path: "$userId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $sort: { createdAt: -1 },
            },
            {
              $project: {
                _id: 1,
                postId: 1,
                userId: "$userId._id",
                name: "$userId.name",
                profileImage: "$userId.profileImage",
              },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "usergifts",
          as: "userGift",
          let: { postId: "$_id" },
          pipeline: [
            {
              $match: { $expr: { $eq: ["$$postId", "$postId"] } },
            },
            {
              $lookup: {
                localField: "userId",
                foreignField: "_id",
                from: "users",
                as: "userId",
              },
            },
            {
              $unwind: {
                path: "$userId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $lookup: {
                localField: "giftId",
                foreignField: "_id",
                from: "gifts",
                as: "giftId",
              },
            },
            {
              $unwind: {
                path: "$giftId",
                preserveNullAndEmptyArrays: false,
              },
            },
            {
              $sort: { createdAt: -1 },
            },
            {
              $project: {
                _id: 1,
                postId: 1,
                userId: "$userId._id",
                name: "$userId.name",
                profileImage: "$userId.profileImage",
                gift: "$giftId.image",
              },
            },
          ],
        },
      },
      {
        $addFields: {
          isLike: {
            $size: {
              $filter: {
                input: "$userLike",
                cond: {
                  $and: [
                    {
                      $eq: ["$$this.postId", "$_id"],
                      $eq: ["$$this.userId", loginUser._id],
                    },
                  ],
                },
              },
            },
          },
        },
      },
      {
        $project: {
          postImage: 1,
          video: 1,
          audio: { $ifNull: ["$audio", { $ifNull: ["$musicUrl", ""] }] },
          musicUrl: { $ifNull: ["$musicUrl", { $ifNull: ["$audio", ""] }] },
          songTitle: { $ifNull: ["$songTitle", "Original Sound - Chat All U Can Music"] },
          description: 1,
          date: 1,
          isCollection: { $ifNull: ["$isCollection", false] },
          createdAt: 1,
          views: { $ifNull: ["$views", 0] },
          userLike: { $slice: ["$userLike", 2] },
          isLike: { $cond: [{ $eq: ["$isLike", 1] }, true, false] },
          like: { $size: "$userLike" },
          comment: { $size: "$comment" },
          gift: { $size: "$userGift" },
          userGift: { $slice: ["$userGift", 2] },
          userId: "$userId._id",
          name: "$userId.name",
          email: "$userId.email",
          profileImage: "$userId.profileImage",
        },
      },
    ]);

    return res.status(200).json({
      status: true,
      message: "get particular post Successfully!!",
      userPost,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// Admin: get all flagged posts for moderation queue
exports.adminGetFlagged = async (req, res) => {
  try {
    const posts = await Post.find({ isFlagged: true })
      .populate("userId", "name profileImage")
      .sort({ moderationScore: -1, createdAt: -1 })
      .limit(100);
    return res.status(200).json({ status: true, posts });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Admin: update a post's moderation flag (approve/unflag)
exports.adminModerate = async (req, res) => {
  try {
    const { id } = req.params;
    if (!id || !mongoose.Types.ObjectId.isValid(id)) {
      return res.status(400).json({ status: false, message: "Valid post id is required." });
    }
    const { isFlagged } = req.body;
    const updated = await Post.findByIdAndUpdate(id, { isFlagged: Boolean(isFlagged) }, { new: true });
    if (!updated) {
      return res.status(404).json({ status: false, message: "Post not found." });
    }
    return res.status(200).json({ status: true, message: "Post updated." });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Admin: get all posts for a specific user (no user auth required)
exports.adminGetUserPosts = async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId required" });
    }

    const posts = await Post.find({ userId: new mongoose.Types.ObjectId(userId) })
      .populate("userId", "name uniqueId profileImage")
      .sort({ createdAt: -1 });

    return res.status(200).json({ status: true, message: "Success", posts });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Admin: get all posts across the app
exports.adminGetAllPosts = async (req, res) => {
  try {
    const posts = await Post.find()
      .populate("userId", "name uniqueId profileImage")
      .sort({ createdAt: -1 });

    return res.status(200).json({ status: true, message: "Success", posts });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Update Post (Admin/User)
exports.updatePost = async (req, res) => {
  try {
    const postId = req.query.postId || req.body.postId;
    if (!postId || !mongoose.Types.ObjectId.isValid(postId)) {
      return res.status(400).json({ status: false, message: "Valid postId is required" });
    }

    const post = await Post.findById(postId);
    if (!post) {
      return res.status(404).json({ status: false, message: "Post not found" });
    }

    if (!isAuthorizedPostActor(req, post)) {
      return res.status(403).json({ status: false, message: "Forbidden: only the post owner or admin can update this post" });
    }

    if (req.body.video !== undefined && !isSafeClientMediaUrl(req.body.video)) {
      return res.status(400).json({ status: false, message: "Invalid video URL/path" });
    }
    if (req.body.postImage !== undefined && !isSafeClientMediaUrl(req.body.postImage)) {
      return res.status(400).json({ status: false, message: "Invalid postImage URL/path" });
    }

    if (req.body.description !== undefined) post.description = req.body.description;
    if (req.body.video !== undefined) post.video = req.body.video;
    if (req.body.postImage !== undefined) post.postImage = req.body.postImage;

    await post.save();

    return res.status(200).json({
      status: true,
      message: "Post updated successfully",
      post,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
// Increment Views
exports.incrementViews = async (req, res) => {
  try {
    const postId = req.query.postId || req.body?.postId;
    if (!postId || !mongoose.Types.ObjectId.isValid(postId)) {
      return res.status(400).json({ status: false, message: "Valid postId is required" });
    }

    const viewerId = req.user
      ? String(req.user._id)
      : (req.admin ? `admin:${req.admin._id}` : (req.query.userId || req.body?.userId || "").toString().trim());
    if (!viewerId) {
      return res.status(401).json({ status: false, message: "Authentication or userId is required" });
    }

    const existingPost = await Post.findById(postId).select("_id views userId video").lean();
    if (!existingPost) {
      return res.status(404).json({ status: false, message: "Post not found" });
    }

    const now = Date.now();
    const dedupKey = `${postId}:${viewerId}`;
    const lastViewed = viewedPostCache.get(dedupKey);
    if (lastViewed && now - lastViewed < VIEW_DEDUP_TTL_MS) {
      return res.status(200).json({
        status: true,
        message: "View already counted",
        views: existingPost.views || 0,
        deduplicated: true,
      });
    }
    viewedPostCache.set(dedupKey, now);
    if (viewedPostCache.size > 10000) {
      for (const [k, ts] of viewedPostCache) {
        if (now - ts >= VIEW_DEDUP_TTL_MS) viewedPostCache.delete(k);
      }
    }

    // Atomically increment post views
    const post = await Post.findByIdAndUpdate(postId, { $inc: { views: 1 } }, { new: true });

    // Atomically increment user's total views
    if (post && post.userId) {
      const updateData = { $inc: { totalViews: 1 } };
      
      // If it's a Reel (video), increment Reel views and check milestones
      if (post.video) {
        updateData.$inc.totalReelViews = 1;
        
        const user = await User.findByIdAndUpdate(post.userId, updateData, { new: true });
        if (user) {
          const newTotalReelViews = user.totalReelViews || 0;
          let newTier = user.verificationTier || "none";
          
          if (newTotalReelViews >= 100000) {
            newTier = "gold";
          } else if (newTotalReelViews >= 10000 && (newTier === "ash" || newTier === "none")) {
            newTier = "blue";
          } else if (newTotalReelViews >= 1000 && newTier === "none") {
            newTier = "ash";
          }
          
          if (newTier !== user.verificationTier) {
            await User.findByIdAndUpdate(post.userId, { $set: { verificationTier: newTier } });
          }
        }
      } else {
        await User.findByIdAndUpdate(post.userId, updateData);
      }
    }

    return res.status(200).json({
      status: true,
      message: "View incremented successfully",
      views: post ? post.views : (existingPost.views || 0) + 1,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
// Publish post from collection
exports.publishPost = async (req, res) => {
  try {
    if (!req.body.postId) {
      return res.status(200).json({ status: false, message: "postId is required" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.body.postId)) {
      return res.status(400).json({ status: false, message: "Invalid postId" });
    }

    const post = await Post.findById(req.body.postId);
    if (!post) {
      return res.status(200).json({ status: false, message: "Post not found" });
    }

    if (!isAuthorizedPostActor(req, post)) {
      return res.status(403).json({ status: false, message: "Forbidden: you do not own this post" });
    }

    post.isCollection = false;
    await post.save();

    return res.status(200).json({
      status: true,
      message: "Post published to feed successfully",
      post,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
