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
    const coin_req = req.query.coin || req.body.coin;

    if (!postId_req || !userId_req || !giftId_req || !coin_req) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const userId = new mongoose.Types.ObjectId(userId_req);
    const postId = new mongoose.Types.ObjectId(postId_req);
    const giftId = new mongoose.Types.ObjectId(giftId_req);
    const coin = Math.abs(parseInt(coin_req));

    const [user, post, gift] = await Promise.all([User.findById(userId), Post.findById(postId), Gift.findById(giftId)]);

    if (!user) {
      return res.status(200).json({ status: false, message: "user does not found!!" });
    }

    if (!post) {
      return res.status(200).json({ status: false, message: "post does not found!!" });
    }

    if (!gift) {
      return res.status(200).json({ status: false, message: "gift does not found!!" });
    }

    if (user.coin < coin) {
      return res.status(200).json({ status: false, message: "user does not have sufficient coin!!!" });
    }

    const receiverId = await User.findById(post.userId);
    if (!receiverId) {
      return res.status(200).json({ status: false, message: "recevier user does not found!!" });
    }

    // Calculate Diamond Conversion (1 coin = 1 diamond per user requirement)
    user.coin -= coin;
    user.spentCoin = (user.spentCoin || 0) + coin; // Increment spentCoin for ranking
    // Gifts only count as EXP to level up; coins and diamonds are NOT added to receiver
    receiverId.exp = (receiverId.exp || 0) + coin;
    const { calculateLevel, calculateVipLevel } = require("../../util/levelConfig");
    const newReceiverLvl = calculateLevel(receiverId.exp);
    if (newReceiverLvl > (receiverId.level || 1)) {
      receiverId.level = newReceiverLvl;
    }

    const userGift = new UserGift();
    userGift.postId = post._id;
    userGift.userId = user._id;
    userGift.giftId = gift._id;

    // Update VIP Exp and VIP Level (10 gifts = 1 exp -> count / 10). Assuming 1 gift sent here.
    user.vipExp = (user.vipExp || 0) + 0.1;
    const newVipLevel = calculateVipLevel(user.vipExp);
    if (newVipLevel > (user.vipLevel || 0)) {
       user.vipLevel = newVipLevel;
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

    await Promise.all([user.save(), receiverId.save(), userGift.save(), userSpend.save(), userEarn.save()]);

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
