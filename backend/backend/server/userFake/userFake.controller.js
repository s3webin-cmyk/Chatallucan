// Required User Model
const User = require("../user/user.model");
const config = require("../../config");
const History = require("../history/history.model");
const Block = require("../block/block.model");
const Post = require("../post/post.model");
const { default: mongoose } = require("mongoose");
const UserGift = require("../userGift/userGift.model");
const Gift = require("../gift/gift.model");
const Comment = require("../comment/comment.model");
const Like = require("../like/like.model");
const fs = require("fs");

//moment
const moment = require("moment");
const { deleteFile, deleteFiles } = require("../../util/deleteFile");

exports.userCreate = async (req, res) => {
  try {
    if (!req.body.name || !req.body.email || !req.body.age || !req.body.gender || !req.body.bio || !req.body.country || !req.files) {
      return res.status(200).json({ status: false, message: "Invalid Details....!" });
    }

    const user = await new User();

    user.name = req.body.name;
    user.email = req.body.email;
    user.age = req.body.age;
    user.gender = req.body.gender;
    user.bio = req.body.bio;
    user.country = req.body.country;
    user.isFake = true;
    user.profileImage = config.baseURL + req.files.profileImage[0].path;
    user.video = config.baseURL + req.files.video[0].path;

    const randomChars = "0123456789";
    let uniqueId = "";
    for (let i = 0; i < 8; i++) {
      uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
    }
    user.uniqueId = uniqueId;

    const dates = new Date();
    user.date = moment(dates).format("YYYY-MM-DD, HH:mm:ss A");
    await user.save();

    return res.status(200).json({
      status: true,
      message: "fakeUser Created by admin!!",
      user,
    });
  } catch (error) {
    if (req.files) deleteFiles(req.files);
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.updatefakeUser = async (req, res) => {
  try {
    if (!req.query.userId) return res.status(200).json({ status: false, message: "Oops ! Invalid details!!" });

    const fakeUser = await User.findById(req.query.userId);
    if (!fakeUser) return res.status(200).json({ status: false, message: "fakeUser does not found!!" });

    fakeUser.name = req.body.name ? req.body.name : fakeUser.name;
    fakeUser.email = req.body.email ? req.body.email : fakeUser.email;
    fakeUser.age = req.body.age ? req.body.age : fakeUser.age;
    fakeUser.gender = req.body.gender ? req.body.gender : fakeUser.gender;
    fakeUser.bio = req.body.bio ? req.body.bio : fakeUser.bio;
    fakeUser.country = req.body.country ? req.body.country : fakeUser.country;
    fakeUser.uniqueId = fakeUser.uniqueId;
    fakeUser.isFake = true;

    if (req.files.profileImage) {
      fakeUser.profileImage = config.baseURL + req.files?.profileImage[0].path;
    }

    if (req.files && req.files.video) {
      if (fakeUser.video) {
        const fakeUser_ = fakeUser.video.split("storage");

        if (fakeUser_ && fakeUser_[1]) {
          if (fs.existsSync("storage" + fakeUser_[1])) {
            fs.unlinkSync("storage" + fakeUser_[1]);
          }
        }
      }

      fakeUser.video = config.baseURL + req.files.video[0].path;
    } else {
      fakeUser.video = req.body.video ? req.body.video : fakeUser.video;
    }

    const dates = new Date();
    fakeUser.date = moment(dates).format("YYYY-MM-DD, HH:mm:ss A");

    await fakeUser.save();

    return res.status(200).json({ status: true, message: "fakeUser updated by admin!!", fakeUser });
  } catch (error) {
    if (req.files) deleteFiles(req.files);
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.deletefakeUser = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "Oops ! Invalid details!!" });
    }

    const fakeUser = await User.findById(req.query.userId);
    if (!fakeUser) {
      return res.status(200).json({ status: false, message: "User does not found!!" });
    }

    const fakeUserVideo = fakeUser?.video?.split("storage");
    if (fakeUserVideo) {
      if (fs.existsSync("storage" + fakeUserVideo[1])) {
        fs.unlinkSync("storage" + fakeUserVideo[1]);
      }
    }

    const fakeUserProfileImage = fakeUser?.profileImage?.split("storage");
    if (fakeUserProfileImage) {
      if (fs.existsSync("storage" + fakeUserProfileImage[1])) {
        fs.unlinkSync("storage" + fakeUserProfileImage[1]);
      }
    }

    await fakeUser?.deleteOne();

    return res.status(200).json({ status: true, message: "fakeUser deleted by admin!!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error",
    });
  }
};

exports.isLive = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, massage: "UserId must be requried!" });
    }

    const user = await User.findById(req.query.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not found!" });
    }

    if (!user.video) {
      return res.status(200).json({ status: false, message: "user must have upload the video when fakeUser going for live!" });
    }

    user.isLive = !user.isLive;
    await user.save();

    return res.status(200).json({
      status: true,
      message: "Success!",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error",
    });
  }
};

exports.addFakePost = async (req, res) => {
  try {
    if (!req.body.userId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!req.files || (!req.files.postImage && !req.files.video)) {
      return res.status(200).json({ status: false, message: "Please upload an image or video" });
    }

    const userId = await User.findById(req.body.userId);
    if (!userId) {
      return res.status(200).json({ status: false, message: "User does not exists !" });
    }

    const post = new Post();
    post.userId = userId._id;
    post.isFake = true;
    post.description = req.body.description;
    if (req.files.postImage) {
      post.postImage = config.baseURL + req.files.postImage[0].path;
    }
    if (req.files.video) {
      post.video = config.baseURL + req.files.video[0].path;
    }
    post.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await post.save();

    return res.status(200).json({
      status: true,
      message: "Create fakePost Successfully!!",
      post,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.userFakeUpdatePost = async (req, res) => {
  try {
    if (!req.query.postId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const post = await Post.findById(req.query.postId).populate("userId");
    if (!post) {
      return res.status(200).json({ status: false, message: "post does not found!!" });
    }

    post.description = req.body.description ? req.body.description : post.description;
    post.isFake = true;
    post.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    if (req.files && req.files.postImage) {
      if (post.postImage) {
        const imgPath = post.postImage.split("storage")[1];
        if (imgPath && fs.existsSync("storage" + imgPath)) fs.unlinkSync("storage" + imgPath);
      }
      post.postImage = config.baseURL + req.files.postImage[0].path;
    }

    if (req.files && req.files.video) {
      if (post.video) {
        const vidPath = post.video.split("storage")[1];
        if (vidPath && fs.existsSync("storage" + vidPath)) fs.unlinkSync("storage" + vidPath);
      }
      post.video = config.baseURL + req.files.video[0].path;
    }

    await post.save();

    return res.status(200).json({
      status: true,
      message: "Post Update Successfully",
      post,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Sever Error",
    });
  }
};

exports.userFakePost = async (req, res) => {
  try {
    const fakePost = await Post.find({ isFake: true }).sort({ createdAt: -1 }).populate("userId");

    return res.status(200).json({
      status: true,
      message: "Post Get Successfully",
      fakePost,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Sever Error" });
  }
};

exports.userFakeDeletePost = async (req, res) => {
  try {
    if (!req.query.postId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const post = await Post.findById(req.query.postId);
    if (!post) {
      return res.status(200).json({ status: false, message: "Post Does Not Exist...!" });
    }

    // Delete physical post image from disk
    if (post.postImage) {
      const imgParts = post.postImage.split("storage");
      if (imgParts && imgParts[1]) {
        const imgPath = "storage" + imgParts[1];
        if (fs.existsSync(imgPath)) {
          fs.unlinkSync(imgPath);
        }
      }
    }

    // Delete physical video from disk
    if (post.video) {
      const vidParts = post.video.split("storage");
      if (vidParts && vidParts[1]) {
        const vidPath = "storage" + vidParts[1];
        if (fs.existsSync(vidPath)) {
          fs.unlinkSync(vidPath);
        }
      }
    }

    await post.deleteOne();

    return res.status(200).json({
      status: true,
      message: "Post Deleted Successfully",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Server Error" });
  }
};

// Remove only the live video from a fake user (keeps user account)
exports.removeFakeUserVideo = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const fakeUser = await User.findById(req.query.userId);
    if (!fakeUser) {
      return res.status(200).json({ status: false, message: "Fake User Not Found" });
    }

    // Delete the physical video file from disk
    if (fakeUser.video) {
      const vidParts = fakeUser.video.split("storage");
      if (vidParts && vidParts[1]) {
        const vidPath = "storage" + vidParts[1];
        if (fs.existsSync(vidPath)) {
          fs.unlinkSync(vidPath);
        }
      }
      fakeUser.video = undefined;
      fakeUser.isLive = false; // can't be live without a video
    }

    await fakeUser.save();

    return res.status(200).json({
      status: true,
      message: "Video removed successfully",
      fakeUser,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.fakeUserCutCoin = async (req, res) => {
  try {
    if (!req.query.senderId || !req.query.receiverId || !req.query.giftId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const senderId = new mongoose.Types.ObjectId(req.query.senderId);
    const receiverId = new mongoose.Types.ObjectId(req.query.receiverId);
    const giftId = new mongoose.Types.ObjectId(req.query.giftId);

    const [sender, receiver, gift] = await Promise.all([User.findById(senderId), User.findById(receiverId), Gift.findById(giftId)]);

    if (!sender || !receiver) {
      return res.status(200).json({ status: false, message: "User Done Not Exist...!" });
    }

    if (!gift) {
      return res.status(200).json({ status: false, message: "Gift Done Not Exist...!" });
    }

    const coin = parseInt(gift.coin);
    // Calculate Diamond Conversion (1:1 conversion per user requirement)
    const diamondGain = coin;

    sender.coin -= coin;
    sender.spentCoin = (sender.spentCoin || 0) + coin; // Increment spentCoin for ranking
    receiver.diamond = (receiver.diamond || 0) + diamondGain; // Add diamonds, not coins

    const userSpend = new History();
    userSpend.userId = sender._id;
    userSpend.coin = coin;
    userSpend.type = 0;
    userSpend.isIncome = false;
    userSpend.receiverId = receiver._id;
    userSpend.giftId = gift._id;
    userSpend.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    const userEarn = new History();
    userEarn.receiverId = receiver._id;
    userEarn.diamond = diamondGain; 
    userEarn.type = 0;
    userEarn.isIncome = true;
    userEarn.userId = sender._id;
    userEarn.giftId = gift._id;
    userEarn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await Promise.all([sender.save(), receiver.save(), userSpend.save(), userEarn.save()]);

    return res.status(200).json({
      status: true,
      message: "Gift Send Successfully......!",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};
