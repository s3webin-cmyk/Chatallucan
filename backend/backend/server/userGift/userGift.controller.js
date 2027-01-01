const History = require("../history/history.model");
const User = require("../user/user.model");
const Post = require("../post/post.model");
const Gift = require("../gift/gift.model");
const Notification = require("../notification/notification.model");
const UserGift = require("./userGift.model");

const mongoose = require("mongoose");

const admin = require("../../util/privateKey");

exports.sendGift = async (req, res) => {
  try {
    const postId_req = req.query.postId || req.body.postId;
    const userId_req = req.query.userId || req.body.userId;
    const giftId_req = req.query.giftId || req.body.giftId;

    if (!postId_req || !userId_req || !giftId_req) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (
      !mongoose.Types.ObjectId.isValid(userId_req) ||
      !mongoose.Types.ObjectId.isValid(postId_req) ||
      !mongoose.Types.ObjectId.isValid(giftId_req)
    ) {
      return res.status(400).json({ status: false, message: "Invalid ObjectId parameters" });
    }
    if (req.user && String(req.user._id) !== String(userId_req)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot send gift on behalf of another user." });
    }

    const userId = new mongoose.Types.ObjectId(userId_req);
    const postId = new mongoose.Types.ObjectId(postId_req);
    const giftId = new mongoose.Types.ObjectId(giftId_req);

    const [existingUser, post, gift] = await Promise.all([User.findById(userId), Post.findById(postId), Gift.findById(giftId)]);

    if (!existingUser) {
      return res.status(200).json({ status: false, message: "user does not found!!" });
    }

    if (!post) {
      return res.status(200).json({ status: false, message: "post does not found!!" });
    }

    if (!gift) {
      return res.status(200).json({ status: false, message: "gift does not found!!" });
    }

    if (gift.isActive === false) {
      return res.status(400).json({ status: false, message: "Gift is no longer active." });
    }

    const coin = Number(gift.coin || gift.diamond || 0);
    if (!Number.isFinite(coin) || coin <= 0) {
      return res.status(400).json({ status: false, message: "Invalid gift price configuration" });
    }

    if (String(post.userId) === String(userId)) {
      return res.status(400).json({ status: false, message: "Cannot send a gift to your own post." });
    }

    const receiverDoc = await User.findById(post.userId);
    if (!receiverDoc) {
      return res.status(200).json({ status: false, message: "recevier user does not found!!" });
    }

    const user = await User.findOneAndUpdate(
      { _id: userId, coin: { $gte: coin } },
      { $inc: { coin: -coin, spentCoin: coin, vipExp: 0.1 } },
      { new: true }
    );
    if (!user) {
      return res.status(200).json({ status: false, message: "user does not have sufficient coin!!!" });
    }

    // Atomically increment receiver EXP; coins and diamonds are NOT added to receiver
    const receiverId = await User.findByIdAndUpdate(
      receiverDoc._id,
      { $inc: { exp: coin } },
      { new: true }
    ) || receiverDoc;

    const { calculateLevel, calculateVipLevel } = require("../../util/levelConfig");
    const newReceiverLvl = calculateLevel(receiverId.exp || 0);

    const userGift = new UserGift();
    userGift.postId = post._id;
    userGift.userId = user._id;
    userGift.giftId = gift._id;

    // Update VIP Level atomically (10 gifts = 1 exp -> count / 10). Assuming 1 gift sent here.
    const newVipLevel = calculateVipLevel(user.vipExp);
    const saveTasks = [userGift.save()];
    if (newReceiverLvl > (receiverId.level || 1)) {
      saveTasks.push(
        User.findOneAndUpdate(
          { _id: receiverId._id, level: { $lt: newReceiverLvl } },
          { $set: { level: newReceiverLvl } }
        )
      );
    }
    if (newVipLevel > (user.vipLevel || 0)) {
      user.vipLevel = newVipLevel;
      saveTasks.push(User.findByIdAndUpdate(user._id, { $set: { vipLevel: newVipLevel } }));
    }

    const userSpend = new History();
    userSpend.userId = user._id;
    userSpend.coin = coin;
    userSpend.type = 0;
    userSpend.isIncome = false;
    userSpend.receiverId = receiverId._id;
    userSpend.giftId = gift._id;
    userSpend.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    const userEarn = new History();
    userEarn.receiverId = receiverId._id;
    userEarn.diamond = 0; // EXP only, no spendable diamonds added
    userEarn.type = 0;
    userEarn.isIncome = true;
    userEarn.userId = user._id;
    userEarn.giftId = gift._id;
    userEarn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    saveTasks.push(userSpend.save(), userEarn.save());
    await Promise.all(saveTasks);

    const { awardGiftIntimacy } = require("../gift/giftEconomy.helper");
    await awardGiftIntimacy(user._id, receiverId._id, coin);

    const notifMsg = `🎁 ${user.name} sent you a ${gift.name || "Gift"} on your post!`;
    try {
      await Notification.create({
        receiverId: receiverId._id,
        userId: user._id,
        type: 2,
        giftImage: gift.image || "",
        title: "You received a Gift!",
        message: notifMsg,
        image: user.profileImage || "",
      });
    } catch (_) {}

    if (global.io) {
      global.io.to(receiverId._id.toString()).emit("giftNotification", {
        senderId: user._id.toString(),
        senderName: user.name || "User",
        senderImage: user.profileImage || "",
        recipientId: receiverId._id.toString(),
        giftName: gift.name || "Gift",
        giftImage: gift.image || "",
        count: 1,
        coin,
        message: notifMsg,
      });
    }

    res.status(200).json({
      status: true,
      message: "Success",
      userGift,
    });

    if (receiverId.fcm_token) {
      const adminPromise = await admin;

      const payload = {
        token: receiverId.fcm_token,
        notification: {
          body: notifMsg,
          title: `${user.name} sent you a Gift!`,
          image: user ? user.profileImage : "",
        },
        data: {
          type: "GIFT",
          senderName: user.name ? user.name.toString() : "",
          senderId: user._id.toString(),
        },
      };

      adminPromise
        .messaging()
        .send(payload)
        .then((response) => {
          console.log("Successfully sent with response: ", response);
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
