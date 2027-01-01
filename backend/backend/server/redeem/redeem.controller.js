const Redeem = require("./redeem.model");
const User = require("../user/user.model");
const History = require("../history/history.model");

//day.js
const dayjs = require("dayjs");

//mongoose
const mongoose = require("mongoose");

const admin = require("../../util/privateKey");

// get redeem list [frontend]
exports.index = async (req, res) => {
  try {
    if (!req.query.type) {
      return res.status(200).json({ status: false, message: "Type is Required!" });
    }

    let redeem;
    if (req.query.type.trim() === "pending") {
      redeem = await Redeem.find({ status: 0 }).populate("userId", "name profileImage country").sort({ createdAt: -1 });
    }
    if (req.query.type.trim() === "solved") {
      redeem = await Redeem.find({ status: 1 }).populate("userId", "name profileImage country").sort({ createdAt: -1 });
    }
    if (req.query.type.trim() === "decline") {
      redeem = await Redeem.find({ status: 2 }).populate("userId", "name profileImage country").sort({ createdAt: -1 });
    }

    if (!redeem) {
      return res.status(200).json({ status: false, message: "No data Found!" });
    }

    return res.status(200).json({ status: true, message: "Success!!", redeem });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// get user redeem list
exports.userRedeem = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.query.userId;
    if (!rawUserId || !mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required!" });
    }
    if (req.user && req.query.userId && String(req.user._id) !== String(req.query.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot view another user's redeem history." });
    }
    const userId = new mongoose.Types.ObjectId(rawUserId);

    const [user, redeem] = await Promise.all([
      User.findById(userId),

      Redeem.aggregate([
        {
          $match: { userId: { $eq: userId } },
        },
        {
          $project: {
            _id: 1,
            status: {
              $switch: {
                branches: [
                  { case: { $eq: ["$status", 1] }, then: "Accepted" },
                  { case: { $eq: ["$status", 2] }, then: "Declined" },
                ],
                default: "Pending",
              },
            },
            userId: 1,
            description: 1,
            diamond: 1,
            paymentGateway: 1,
            date: 1,
            createdAt: 1,
            updatedAt: 1,
          },
        },
        {
          $sort: { createdAt: -1 },
        },
      ]),
    ]);

    if (!user) {
      return res.status(200).json({ status: false, message: "user does not Exist!" });
    }

    if (!redeem) {
      return res.status(200).json({ status: false, message: "Data not Found!" });
    }

    let now = dayjs();
    const redeemList = redeem.map((data) => ({
      ...data,
      time:
        now.diff(data.date, "minute") <= 60 && now.diff(data.date, "minute") >= 0
          ? now.diff(data.date, "minute") + " minutes ago"
          : now.diff(data.date, "hour") >= 24
          ? dayjs(data.date).format("DD MMM, YYYY")
          : now.diff(data.date, "hour") + " hour ago",
    }));

    return res.status(200).json({
      status: redeemList.length > 0 ? true : false,
      message: redeemList.length > 0 ? "Success!" : "No Data Found",
      redeem: redeemList.length > 0 ? redeemList : [],
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// create redeem request
exports.store = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.body.userId;
    if (!rawUserId || !req.body.paymentGateway || !req.body.description || req.body.diamond === undefined || req.body.diamond === null || req.body.diamond === "") {
      return res.status(400).json({ status: false, message: "Invalid Details!!" });
    }
    if (!mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Invalid userId!!" });
    }
    if (req.user && req.body.userId && String(req.user._id) !== String(req.body.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot create redeem request for another user." });
    }

    const diamondAmount = Number(req.body.diamond);
    if (!Number.isInteger(diamondAmount) || diamondAmount <= 0) {
      return res.status(400).json({ status: false, message: "Valid positive integer diamond amount is required." });
    }

    const withdrawLimit = (global.settingJSON ? Number(global.settingJSON.withdrawLimit) : 100000) || 100000;
    if (diamondAmount < withdrawLimit) {
      return res.status(200).json({ status: false, message: `Minimum withdrawal limit is ${withdrawLimit} diamonds.` });
    }

    const user = await User.findOneAndUpdate(
      { _id: rawUserId, diamond: { $gte: diamondAmount } },
      { $inc: { diamond: -diamondAmount, withdrawalDiamond: diamondAmount } },
      { new: true }
    );
    if (!user) {
      const exists = await User.findById(rawUserId);
      if (!exists) {
        return res.status(200).json({ status: false, message: "user does not Exist!" });
      }
      return res.status(200).json({ status: false, message: "Not Enough Diamond for CaseOut." });
    }

    const redeem = new Redeem();
    redeem.userId = user._id;
    redeem.description = String(req.body.description).trim();
    redeem.diamond = diamondAmount;
    redeem.paymentGateway = req.body.paymentGateway;
    redeem.date = new Date().toLocaleString();

    try {
      await redeem.save();
    } catch (saveErr) {
      await User.findByIdAndUpdate(user._id, { $inc: { diamond: diamondAmount, withdrawalDiamond: -diamondAmount } }).catch(() => {});
      throw saveErr;
    }

    res.status(200).json({ status: true, message: "Success" });

    if (user && !user.isBlock && user.fcm_token !== null) {
      const adminPromise = await admin;

      const payload = {
        token: user?.fcm_token,
        notification: {
          title: "Redeem Request Submitted Successfully",
          body: `Dear ${user?.name}, we are pleased to inform you that your redeem request has been successfully processed.`,
        },
      };

      adminPromise
        .messaging()
        .send(payload)
        .then(async (response) => {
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

// accept or decline the redeem request
exports.update = async (req, res) => {
  try {
    if (!req.params.redeemId || !mongoose.Types.ObjectId.isValid(req.params.redeemId)) {
      return res.status(400).json({ status: false, message: "Invalid redeemId." });
    }

    const isAccept = req.query.type === "accept";
    const newStatus = isAccept ? 1 : 2;

    // Atomically transition from pending (status: 0) to prevent double-accept/double-refund races
    const redeem = await Redeem.findOneAndUpdate(
      { _id: req.params.redeemId, status: 0 },
      { $set: { status: newStatus } },
      { new: true }
    );
    if (!redeem) {
      const existing = await Redeem.findById(req.params.redeemId);
      if (!existing) {
        return res.status(404).json({ status: false, message: "Redeem request not found." });
      }
      if (existing.status == 1) {
        return res.status(200).json({ status: false, message: "Withdrawal request already accepted by the admin." });
      }
      return res.status(200).json({ status: false, message: "Withdrawal request already declined by the admin." });
    }

    const amount = parseInt(redeem.diamond, 10);
    let user;
    let payload;

    if (isAccept) {
      user = await User.findByIdAndUpdate(
        redeem.userId,
        { $inc: { withdrawalDiamond: -amount } },
        { new: true }
      );
      if (!user) {
        return res.status(200).json({ status: false, message: "user does not found." });
      }

      const outgoing = new History();
      outgoing.userId = user._id;
      outgoing.diamond = amount;
      outgoing.type = 4;
      outgoing.isIncome = false;
      outgoing.date = new Date().toLocaleString();
      await outgoing.save();

      if (user.fcm_token !== null) {
        payload = {
          token: user.fcm_token,
          notification: {
            title: "Your redeem request has been accepted!",
          },
        };
      }
    } else {
      user = await User.findByIdAndUpdate(
        redeem.userId,
        { $inc: { withdrawalDiamond: -amount, diamond: amount } },
        { new: true }
      );
      if (!user) {
        return res.status(200).json({ status: false, message: "user does not found." });
      }

      if (user.fcm_token !== null) {
        payload = {
          token: user.fcm_token,
          notification: {
            title: "Your redeem request is declined!",
          },
        };
      }
    }

    if (user && !user.isBlock && user.fcm_token !== null && payload) {
      const adminPromise = await admin;

      adminPromise
        .messaging()
        .send(payload)
        .then(async (response) => {
          console.log("Successfully sent with response: ", response);
        })
        .catch((error) => {
          console.log("Error sending message:      ", error);
        });
    }

    return res.status(200).json({ status: true, message: "success", redeem });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// exchange diamonds to coins
exports.exchange = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.body.userId;
    if (!rawUserId || req.body.diamond === undefined || req.body.diamond === null || req.body.diamond === "") {
      return res.status(400).json({ status: false, message: "Invalid Details!!" });
    }
    if (!mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Invalid userId!!" });
    }
    if (req.user && req.body.userId && String(req.user._id) !== String(req.body.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot exchange diamonds for another user." });
    }

    const diamondToExchange = Number(req.body.diamond);
    if (!Number.isInteger(diamondToExchange) || diamondToExchange < 3) {
      return res.status(400).json({ status: false, message: "Minimum 3 integer diamonds required for exchange." });
    }

    const coinGain = Math.floor(diamondToExchange / 3);
    const diamondSpent = coinGain * 3; // Ensure we only spend in multiples of 3

    const user = await User.findOneAndUpdate(
      { _id: rawUserId, diamond: { $gte: diamondSpent } },
      { $inc: { diamond: -diamondSpent, coin: coinGain } },
      { new: true }
    );
    if (!user) {
      const exists = await User.findById(rawUserId);
      if (!exists) {
        return res.status(200).json({ status: false, message: "User does not exist!" });
      }
      return res.status(200).json({ status: false, message: "Not enough diamonds for exchange." });
    }

    const history = new History();
    history.userId = user._id;
    history.diamond = diamondSpent;
    history.coin = coinGain;
    history.type = 5; // exchange
    history.isIncome = true;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await history.save();

    return res.status(200).json({
      status: true,
      message: "Exchange Successful!",
      user: {
        coin: user.coin,
        diamond: user.diamond
      }
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
