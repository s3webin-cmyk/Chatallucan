const Post = require("../post/post.model");
const User = require("../user/user.model");
const Notification = require("../notification/notification.model");
const Comment = require("./comment.model");

const mongoose = require("mongoose");
const crypto = require("crypto");

const admin = require("../../util/privateKey");

const getDeterministicObjectId = (idStr) => {
  const hash = crypto.createHash("md5").update(idStr).digest("hex").substring(0, 24);
  return new mongoose.Types.ObjectId(hash);
};


exports.comment = async (req, res) => {
  try {
    if (!req.query.postId || !req.query.userId || !req.body.comment) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.userId)) {
      return res.status(400).json({ status: false, message: "Invalid userId" });
    }

    const userId = new mongoose.Types.ObjectId(req.query.userId);
    let postIdStr = req.query.postId;
    let postId;
    if (postIdStr.startsWith("fake_")) {
      postId = getDeterministicObjectId(postIdStr);
    } else {
      if (!mongoose.Types.ObjectId.isValid(postIdStr)) {
        return res.status(400).json({ status: false, message: "Invalid postId" });
      }
      postId = new mongoose.Types.ObjectId(postIdStr);
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "UserId Doesn't Match" });
    }

    let post = await Post.findById(postId);
    if (!post && postIdStr.startsWith("fake_")) {
      const lastUnderscore = postIdStr.lastIndexOf('_');
      const fakeUserIdStr = postIdStr.substring(lastUnderscore + 1);
      const fakeUser = await User.findById(fakeUserIdStr);
      if (fakeUser) {
        post = new Post({
          _id: postId,
          userId: fakeUser._id,
          postImage: fakeUser.profileImage,
          video: fakeUser.video,
          description: "Vibe check ✨",
          isFake: true,
          date: new Date().toISOString()
        });
        await post.save();
      }
    }

    if (!post) {
      return res.status(200).json({ status: false, message: "PostId Doesn't Match" });
    }

    if (!user.isApproved) {
      return res.status(200).json({ 
        status: false, 
        message: "Your account is not approved by SuperAdmin yet. Access to this feature is restricted." 
      });
    }

    const comment = new Comment();
    comment.postId = post._id;
    comment.userId = user._id;
    comment.comment = req.body.comment;
    comment.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
    await comment.save();

    res.status(200).json({
      status: true,
      message: "Successfully Comment......!",
      comment,
    });

    const receiverId = await User.findById(post.userId);

    if (receiverId && receiverId.fcm_token !== null) {
      const adminPromise = await admin;

      const payload = {
        token: receiverId?.fcm_token,
        notification: {
          body: post.description,
          title: user.name,
          image: post ? post.postImage : "",
        },
        data: {
          type: "ADMIN",
        },
      };

      adminPromise
        .messaging()
        .send(payload)
        .then(async (response) => {
          console.log("Successfully sent with response: ", response);

          const notification = new Notification();
          notification.receiverId = receiverId._id;
          notification.type = 3;
          notification.userId = user._id;
          notification.comment = comment.comment;
          notification.postImage = post.postImage;
          notification.description = post.description;
          await notification.save();
        })
        .catch((error) => {
          console.log("Error sending message:      ", error);
        });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.showComment = async (req, res) => {
  try {
    if (!req.query.postId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    let postIdStr = req.query.postId;
    let postId;
    if (postIdStr.startsWith("fake_")) {
      postId = getDeterministicObjectId(postIdStr);
    } else {
      if (!mongoose.Types.ObjectId.isValid(postIdStr)) {
        return res.status(400).json({ status: false, message: "Invalid postId" });
      }
      postId = new mongoose.Types.ObjectId(postIdStr);
    }

    let post = await Post.findById(postId);
    if (!post && postIdStr.startsWith("fake_")) {
      const lastUnderscore = postIdStr.lastIndexOf('_');
      const fakeUserIdStr = postIdStr.substring(lastUnderscore + 1);
      const fakeUser = await User.findById(fakeUserIdStr);
      if (fakeUser) {
        post = new Post({
          _id: postId,
          userId: fakeUser._id,
          postImage: fakeUser.profileImage,
          video: fakeUser.video,
          description: "Vibe check ✨",
          isFake: true,
          date: new Date().toISOString()
        });
        await post.save();
      }
    }

    const [comment] = await Promise.all([
      Comment.aggregate([
        {
          $match: { postId: postId },
        },
        {
          $lookup: {
            from: "users",
            as: "userId",
            let: { userId: "$userId" },
            pipeline: [
              {
                $match: { $expr: { $eq: ["$$userId", "$_id"] } },
              },
            ],
          },
        },
        {
          $unwind: {
            path: "$userId",
            preserveNullAndEmptyArrays: true,
          },
        },
        {
          $sort: { createdAt: -1 },
        },
        {
          $project: {
            _id: 1,
            postId: 1,
            comment: 1,
            createdAt: 1,
            date: 1,
            userId: "$userId._id",
            profileImage: "$userId.profileImage",
            name: "$userId.name",
            totalViews: { $ifNull: ["$userId.totalViews", 0] },
          },
        },
      ]),
    ]);

    if (!post) {
      return res.status(200).json({ status: false, message: "postId Doesn't Match" });
    }

    return res.status(200).json({
      status: true,
      message: "Successfully Comment......!",
      comment,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
