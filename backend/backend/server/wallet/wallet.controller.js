const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const History = require("../history/history.model");
const CoinPlan = require("../coinPlan/coinPlan.model");
const WithdrawRequest = require("../withDrawRequest/withDrawRequest.model");
const mongoose = require("mongoose");
const moment = require("moment");

// [App] Get Wallet Stats (Coins, Diamonds, and active plans)
exports.getStats = async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId) {
      return res.status(200).json({ status: false, message: "User ID is required!" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!" });
    }

    // Fetch active Direct plans (planType 0) and Agent packages (planType 1)
    const [directPlans, agentPackages] = await Promise.all([
      CoinPlan.find({ isActive: true, planType: 0 }).sort({ coin: 1 }),
      CoinPlan.find({ isActive: true, planType: 1 }).sort({ coin: 1 })
    ]);

    return res.status(200).json({
      status: true,
      message: "Wallet stats fetched successfully!",
      data: {
        stars: user.coin,
        diamonds: user.diamond,
        purchasedCoin: user.purchasedCoin,
        level: user.level || 1,
        directPlans,
        agentPackages
      }
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// [App] Exchange Diamonds to Stars
exports.exchange = async (req, res) => {
  try {
    const { userId, diamond } = req.body;
    if (!userId || !diamond) {
      return res.status(200).json({ status: false, message: "Invalid Details!!" });
    }

    const diamondToExchange = parseInt(diamond);
    if (diamondToExchange < 3) {
      return res.status(200).json({ status: false, message: "Minimum 3 diamonds required for exchange." });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not exist!" });
    }

    if (user.diamond < diamondToExchange) {
      return res.status(200).json({ status: false, message: "Not enough diamonds for exchange." });
    }

    const starGain = Math.floor(diamondToExchange / 3);
    const diamondSpent = starGain * 3;

    user.diamond -= diamondSpent;
    user.coin += starGain;

    const history = new History();
    history.userId = user._id;
    history.diamond = diamondSpent;
    history.coin = starGain;
    history.type = 5; // exchange
    history.isIncome = true;
    history.date = moment().format("YYYY-MM-DD HH:mm:ss");

    await Promise.all([user.save(), history.save()]);

    return res.status(200).json({
      status: true,
      message: "Exchange Successful!",
      data: {
        stars: user.coin,
        diamonds: user.diamond
      }
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// [App] Withdrawal Request
exports.withdraw = async (req, res) => {
  try {
    const { userId, diamond, details, paymentGateway } = req.body;
    if (!userId || !diamond || !details) {
      return res.status(200).json({ status: false, message: "Required fields missing!" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found!" });
    }

    const diamondToWithdraw = parseInt(diamond);
    if (user.diamond < diamondToWithdraw) {
      return res.status(200).json({ status: false, message: "Insufficient diamonds!" });
    }

    // Deduct diamonds and create request
    user.diamond -= diamondToWithdraw;

    const withdrawRequest = new WithdrawRequest();
    withdrawRequest.userId = user._id;
    withdrawRequest.diamond = diamondToWithdraw;
    withdrawRequest.details = details; // Bank details (Account Number, Bank Name, IFSC)
    withdrawRequest.paymentGateway = paymentGateway || "Bank Transfer";
    withdrawRequest.date = moment().format("YYYY-MM-DD HH:mm:ss");

    const history = new History();
    history.userId = user._id;
    history.diamond = diamondToWithdraw;
    history.type = 4; // withdrawal
    history.isIncome = false;
    history.date = withdrawRequest.date;

    await Promise.all([user.save(), withdrawRequest.save(), history.save()]);

    return res.status(200).json({
      status: true,
      message: "Withdrawal request submitted successfully!",
      data: {
        stars: user.coin,
        diamonds: user.diamond
      }
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};
