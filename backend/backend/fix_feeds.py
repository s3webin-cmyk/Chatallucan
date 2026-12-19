import re

file_path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend/server/post/post.controller.js"
with open(file_path, "r") as f:
    content = f.read()

getForYouFeed_replacement = """
exports.getForYouFeed = async (req, res) => {
  try {
    if (!req.query.loginUser) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const User = require("../user/user.model");
    const loginUserId = new mongoose.Types.ObjectId(req.query.loginUser);
    
    // 1. Get Blocked & Followed Users
    const [blocked1, blocked2, followedIds] = await Promise.all([
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
      Follow.find({ from: loginUserId }).distinct("to")
    ]);
    const blockedIds = [...blocked1, ...blocked2].map(id => id.toString());

    // 2. Fetch High-Performing Live Streams (>= 3000 coins)
    const highLive = await LiveUser.find({
      userId: { $nin: blockedIds },
      coin: { $gte: 3000 }
    }).populate("userId");

    // 3. Fetch High-Performing Videos (>= 300 views)
    const highVideos = await Post.find({
      userId: { $nin: blockedIds },
      video: { $exists: true, $ne: "" },
      views: { $gte: 300 },
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(20);

    // 4. Fetch Followed Content (Live & Video)
    const followedLive = await LiveUser.find({
      userId: { $in: followedIds, $nin: blockedIds },
      coin: { $lt: 3000 } // Exclude if already in high-performing
    }).populate("userId");

    const followedVideos = await Post.find({
      userId: { $in: followedIds, $nin: blockedIds },
      video: { $exists: true, $ne: "" },
      views: { $lt: 300 }, // Exclude if already in high-performing
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(20);

    // 5. Combine and Normalize
    let unifiedFeed = [];

    // Add Live Streams
    [...highLive, ...followedLive].forEach(live => {
      unifiedFeed.push({
        _id: live._id,
        isLive: true,
        type: live.type, // 0: Normal, 1: Multi, 2: Audio
        userId: live.userId ? live.userId._id : null,
        name: live.userId ? live.userId.name : live.name,
        profileImage: live.userId ? live.userId.profileImage : live.profileImage,
        coverImage: live.coverImage,
        token: live.token,
        channel: live.channel,
        coin: live.coin,
        view: live.view,
        liveStreamingId: live.liveStreamingId,
        agoraUID: live.agoraUID,
        createdAt: live.createdAt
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

    // ── INTEGRATE FAKE USER VIDEOS AS MOCK POSTS ──
    try {
      const fakeUsers = await User.aggregate([
        { $match: { isFake: true, video: { $ne: null, $ne: "" } } },
        { $sample: { size: 15 } }
      ]);
      const fakePosts = fakeUsers.map(u => ({
        _id: "fake_post_foryou_" + u._id.toString(),
        postImage: "",
        video: u.video,
        description: "Loving this vibe ❤️✨",
        date: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
        createdAt: new Date(),
        userLike: [],
        isLike: false,
        like: Math.floor(Math.random() * 500) + 120,
        comment: Math.floor(Math.random() * 50) + 5,
        gift: 0,
        userGift: [],
        userId: u._id.toString(),
        name: u.name,
        email: u.email || "",
        isLive: false,
        profileImage: u.profileImage,
        isFake: true,
      }));
      unifiedFeed.push(...fakePosts);
    } catch (err) {
      console.log("Error merging fake posts:", err);
    }
    
    const uniqueMap = new Map();
    unifiedFeed.forEach(p => uniqueMap.set(p._id.toString(), p));
    unifiedFeed = Array.from(uniqueMap.values());
    unifiedFeed.sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));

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
""".strip()

getStoryFeed_replacement = """
exports.getStoryFeed = async (req, res) => {
  try {
    if (!req.query.loginUser) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }

    const loginUserId = new mongoose.Types.ObjectId(req.query.loginUser);
    const User = require("../user/user.model");
    
    const [blocked1, blocked2] = await Promise.all([
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
    ]);
    const blockedIds = [...blocked1, ...blocked2].map(id => id.toString());

    // Permanent Story Feed: Photos and Text only (Strictly NO videos)
    const userPost = await Post.find({
      userId: { $nin: blockedIds },
      video: { $exists: false },
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(50);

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

    userPost.forEach(post => unifiedFeed.push(formatPost(post)));

    try {
      const fakeUsers = await User.aggregate([
        { $match: { isFake: true, profileImage: { $ne: null, $ne: "" }, video: { $exists: false } } },
        { $sample: { size: 10 } }
      ]);
      const fakePosts = fakeUsers.map(u => ({
        _id: "fake_story_" + u._id.toString(),
        postImage: u.profileImage,
        video: "",
        description: "Living my best life 💫",
        date: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
        createdAt: new Date(),
        userLike: [],
        isLike: false,
        like: Math.floor(Math.random() * 50) + 12,
        comment: Math.floor(Math.random() * 10) + 1,
        gift: 0,
        userGift: [],
        userId: u._id.toString(),
        name: u.name,
        email: u.email || "",
        profileImage: u.profileImage,
        isFake: true,
      }));
      unifiedFeed.push(...fakePosts);
    } catch (err) {
      console.log(err);
    }

    const uniqueMap = new Map();
    unifiedFeed.forEach(p => uniqueMap.set(p._id.toString(), p));
    unifiedFeed = Array.from(uniqueMap.values());
    unifiedFeed.sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt));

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
""".strip()

content = re.sub(
    r"exports\.getForYouFeed\s*=\s*async\s*\(req,\s*res\)\s*=>\s*\{.*?\n(?:.*?\n)*?  \}\n\};\n\nexports.getStoryFeed",
    getForYouFeed_replacement + "\n\nexports.getStoryFeed",
    content,
    flags=re.MULTILINE
)

content = re.sub(
    r"exports\.getStoryFeed\s*=\s*async\s*\(req,\s*res\)\s*=>\s*\{.*?\n(?:.*?\n)*?  \}\n\};",
    getStoryFeed_replacement + "\n",
    content,
    flags=re.MULTILINE
)

with open(file_path, "w") as f:
    f.write(content)
