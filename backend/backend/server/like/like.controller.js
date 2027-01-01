const Like = require("./like.model");
const User = require("../user/user.model");
const Post = require("../post/post.model");
const Notification = require("../notification/notification.model");

const mongoose = require("mongoose");
const crypto = require("crypto");

const admin = require("../../util/privateKey");

const getDeterministicObjectId = (idStr) => {
  const hash = crypto.createHash("md5").update(idStr).digest("hex").substring(0, 24);
  return new mongoose.Types.ObjectId(hash);
};


exports.likePost = async (req, res) => {
  try {
    if (!req.query.postId || !req.query.userId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    if (!mongoose.Types.ObjectId.isValid(req.query.userId)) {
      return res.status(400).json({ status: false, message: "Invalid userId" });
    }
    const userId = new mongoose.Types.ObjectId(req.query.userId);
    let postIdStr = String(req.query.postId);
    let postId;
    if (postIdStr.startsWith("fake_")) {
      postId = getDeterministicObjectId(postIdStr);
    } else if (mongoose.Types.ObjectId.isValid(postIdStr)) {
      postId = new mongoose.Types.ObjectId(postIdStr);
    } else {
      return res.status(400).json({ status: false, message: "Invalid postId" });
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
      return res.status(200).json({ status: false, message: "UserId Or PostId Doesn't Match" });
    }

    const likes = await Like.findOne({
      $and: [{ postId: postId }, { userId: userId }],
    });

    if (likes) {
      await Like.deleteOne({
        postId: post._id,
        userId: user._id,
      });

      return res.status(200).send({
        status: true,
        message: "Dislike Successfully......! ",
        like: false,
      });
    }

    const like = new Like();
    like.postId = post._id;
    like.userId = user._id;
    await like.save();

    res.status(200).json({
      status: true,
      message: "Successfully Like......!",
      like: true,
    });

    try {
      const receiverId = await User.findById(post.userId);

      if (receiverId && receiverId.fcm_token) {
        const adminPromise = await admin;

        const payload = {
          token: receiverId.fcm_token,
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
            notification.type = 1;
            notification.userId = user._id;
            notification.postImage = post.postImage;
            notification.description = post.description;
            await notification.save();
          })
          .catch((error) => {
            console.log("Error sending message:      ", error);
          });
      }
    } catch (notifErr) {
      console.log("likePost notification error:", notifErr.message);
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// [App]
exports.showPostLike = async (req, res) => {
  try {
    if (!req.query.postId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    let postIdStr = String(req.query.postId);
    let postId;
    if (postIdStr.startsWith("fake_")) {
      postId = getDeterministicObjectId(postIdStr);
    } else if (mongoose.Types.ObjectId.isValid(postIdStr)) {
      postId = new mongoose.Types.ObjectId(postIdStr);
    } else {
      return res.status(400).json({ status: false, message: "Invalid postId" });
    }
    if (!req.query.loginUserId || !mongoose.Types.ObjectId.isValid(req.query.loginUserId)) {
      return res.status(400).json({ status: false, message: "Valid loginUserId is required" });
    }
    const loginUserId = new mongoose.Types.ObjectId(req.query.loginUserId);

    const likes = await Like.aggregate([
      {
        $match: { postId: postId },
      },
      {
        $lookup: {
          from: "follows",
          as: "friends",
          let: {
            fromId: loginUserId,
            toId: "$userId",
          },
          pipeline: [
            {
              $match: {
                $expr: {
                  $and: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$toId"] }],
                },
              },
            },
          ],
        },
      },
      {
        $unwind: {
          path: "$friends",
          preserveNullAndEmptyArrays: true,
        },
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
          friends: {
            $switch: {
              branches: [
                { case: { $eq: ["$friends.friends", true] }, then: "Friends" },
                {
                  case: { $eq: ["$friends.friends", false] },
                  then: "Following",
                },
                {
                  case: {
                    $eq: [loginUserId, "$userId._id"],
                  },
                  then: "me",
                },
              ],
              default: "Follow",
            },
          },
        },
      },
    ]);

    return res.status(200).json({
      status: true,
      message: "Successfully Likes......!",
      likes,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
