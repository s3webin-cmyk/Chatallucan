const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const History = require("../history/history.model");
const CoinPlan = require("../coinPlan/coinPlan.model");
const WithdrawRequest = require("../withDrawRequest/withDrawRequest.model");
const mongoose = require("mongoose");
const moment = require("moment");

const { VIP_ECONOMY, effectiveVipLevel } = require("../liveUser/roomLevelRules");

// [App] Get Wallet Stats (Coins, Diamonds, Stars, VIP Coins, and active plans)
exports.getStats = async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(200).json({ status: false, message: "Valid User ID is required!" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot view another user's wallet." });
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

    const vipLv = effectiveVipLevel(user);

    return res.status(200).json({
      status: true,
      message: "Wallet stats fetched successfully!",
      data: {
        stars: user.coin,
        diamonds: user.diamond,
        starBalance: user.starBalance || 0,
        vipCoinBalance: user.vipCoinBalance || 0,
        vipLevel: vipLv,
        hideDiamondsForVip1: vipLv === 1,
        conversionRates: {
          vipCoinToDiamond: VIP_ECONOMY.VIP_COIN_TO_DIAMOND, // 1 VIP Coin = 10 Diamonds
          starToDiamond: VIP_ECONOMY.STAR_TO_DIAMOND, // 1 VIP Star = 100 Diamonds
        },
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

// [App] Convert between Diamonds, Stars (1 Star = 100 Diamonds), and VIP Coins (1 VIP Coin = 10 Diamonds)
exports.convertVipCurrency = async (req, res) => {
  try {
    const { userId, direction, amount } = req.body;
    const qty = Number(amount);
    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || !direction || !Number.isInteger(qty) || qty <= 0) {
      return res.status(200).json({ status: false, message: "Valid userId, direction, and positive integer amount are required." });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot convert currency for another user." });
    }

    const user = await User.findById(userId);
    if (!user) return res.status(200).json({ status: false, message: "User not found!" });

    const D_PER_STAR = VIP_ECONOMY.STAR_TO_DIAMOND; // 100
    const D_PER_VCOIN = VIP_ECONOMY.VIP_COIN_TO_DIAMOND; // 10
    let msg = "";

    if (direction === "diamondToStar") {
      const diamondCost = qty * D_PER_STAR;
      if ((user.diamond || 0) < diamondCost) {
        return res.status(200).json({ status: false, message: `Need ${diamondCost} Diamonds for ${qty} Stars.` });
      }
      user.diamond -= diamondCost;
      user.starBalance = (user.starBalance || 0) + qty;
      msg = `Converted ${diamondCost} Diamonds into ${qty} Stars!`;
    } else if (direction === "starToDiamond") {
      if ((user.starBalance || 0) < qty) {
        return res.status(200).json({ status: false, message: `Insufficient Stars (${user.starBalance || 0} available).` });
      }
      const gain = qty * D_PER_STAR;
      user.starBalance -= qty;
      user.diamond = (user.diamond || 0) + gain;
      msg = `Converted ${qty} Stars into ${gain} Diamonds!`;
    } else if (direction === "diamondToVipCoin") {
      const diamondCost = qty * D_PER_VCOIN;
      if ((user.diamond || 0) < diamondCost) {
        return res.status(200).json({ status: false, message: `Need ${diamondCost} Diamonds for ${qty} VIP Coins.` });
      }
      user.diamond -= diamondCost;
      user.vipCoinBalance = (user.vipCoinBalance || 0) + qty;
      msg = `Converted ${diamondCost} Diamonds into ${qty} VIP Coins!`;
    } else if (direction === "vipCoinToDiamond") {
      if ((user.vipCoinBalance || 0) < qty) {
        return res.status(200).json({ status: false, message: `Insufficient VIP Coins (${user.vipCoinBalance || 0} available).` });
      }
      const gain = qty * D_PER_VCOIN;
      user.vipCoinBalance -= qty;
      user.diamond = (user.diamond || 0) + gain;
      msg = `Converted ${qty} VIP Coins into ${gain} Diamonds!`;
    } else {
      return res.status(200).json({ status: false, message: "Unsupported conversion direction." });
    }

    await user.save();
    return res.status(200).json({
      status: true,
      message: msg,
      data: {
        diamonds: user.diamond,
        starBalance: user.starBalance || 0,
        vipCoinBalance: user.vipCoinBalance || 0,
        coins: user.coin,
      },
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Conversion failed" });
  }
};

// [App] Play Lucky Spin Mini-Game using VIP Stars (1 Star = 20 Diamonds value)
exports.playStarGame = async (req, res) => {
  try {
    const { userId, starBet = 1 } = req.body;
    const bet = Number(starBet);
    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || !Number.isInteger(bet) || bet < 1) {
      return res.status(200).json({ status: false, message: "Valid userId and positive integer starBet are required!" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot play for another user." });
    }
    const user = await User.findOneAndUpdate(
      { _id: userId, starBalance: { $gte: bet } },
      { $inc: { starBalance: -bet } },
      { new: true }
    );
    if (!user) {
      const exists = await User.findById(userId);
      if (!exists) return res.status(200).json({ status: false, message: "User not found!" });
      return res.status(200).json({ status: false, message: `Need ${bet} Star(s) to play!` });
    }
    // Balanced arcade multipliers: 0x, 1x, 2x, 3x, 5x Stars or bonus Coins
    const roll = Math.random();
    let wonStars = 0;
    let wonCoins = 0;
    let prizeLabel = "Better luck next spin!";
    if (roll > 0.94) {
      wonStars = bet * 5;
      prizeLabel = `JACKPOT! Won ${wonStars} Stars!`;
    } else if (roll > 0.78) {
      wonStars = bet * 2;
      prizeLabel = `Big Win! Won ${wonStars} Stars!`;
    } else if (roll > 0.48) {
      wonStars = bet;
      wonCoins = 50 * bet;
      prizeLabel = `Won ${wonStars} Star + ${wonCoins} Coins!`;
    } else if (roll > 0.25) {
      wonCoins = 40 * bet;
      prizeLabel = `Bonus ${wonCoins} Coins!`;
    }

    user.starBalance += wonStars;
    user.coin = (user.coin || 0) + wonCoins;
    await user.save();

    return res.status(200).json({
      status: true,
      message: prizeLabel,
      wonStars,
      wonCoins,
      data: {
        starBalance: user.starBalance,
        vipCoinBalance: user.vipCoinBalance || 0,
        diamonds: user.diamond,
        coins: user.coin,
      },
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Game error" });
  }
};

// [App] Exchange Diamonds to Stars
exports.exchange = async (req, res) => {
  try {
    const { userId, diamond } = req.body;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || diamond === undefined || diamond === null || diamond === "") {
      return res.status(200).json({ status: false, message: "Invalid Details!!" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot exchange for another user." });
    }

    const diamondToExchange = Number(diamond);
    if (!Number.isInteger(diamondToExchange) || diamondToExchange < 3) {
      return res.status(200).json({ status: false, message: "Minimum 3 integer diamonds required for exchange." });
    }

    const starGain = Math.floor(diamondToExchange / 3);
    const diamondSpent = starGain * 3;

    const user = await User.findOneAndUpdate(
      { _id: userId, diamond: { $gte: diamondSpent } },
      { $inc: { diamond: -diamondSpent, coin: starGain } },
      { new: true }
    );
    if (!user) {
      const exists = await User.findById(userId);
      if (!exists) return res.status(200).json({ status: false, message: "User does not exist!" });
      return res.status(200).json({ status: false, message: "Not enough diamonds for exchange." });
    }

    const history = new History();
    history.userId = user._id;
    history.diamond = diamondSpent;
    history.coin = starGain;
    history.type = 5; // exchange
    history.isIncome = true;
    history.date = moment().format("YYYY-MM-DD HH:mm:ss");

    await history.save();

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
    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || diamond === undefined || diamond === null || diamond === "" || !details) {
      return res.status(200).json({ status: false, message: "Required fields missing!" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot withdraw for another user." });
    }

    const diamondToWithdraw = Number(diamond);
    if (!Number.isInteger(diamondToWithdraw) || diamondToWithdraw <= 0) {
      return res.status(200).json({ status: false, message: "Valid positive integer diamond amount is required!" });
    }

    const user = await User.findOneAndUpdate(
      { _id: userId, diamond: { $gte: diamondToWithdraw } },
      { $inc: { diamond: -diamondToWithdraw } },
      { new: true }
    );
    if (!user) {
      const exists = await User.findById(userId);
      if (!exists) return res.status(200).json({ status: false, message: "User not found!" });
      return res.status(200).json({ status: false, message: "Insufficient diamonds!" });
    }

    const withdrawRequest = new WithdrawRequest();
    withdrawRequest.userId = user._id;
    withdrawRequest.diamond = diamondToWithdraw;
    withdrawRequest.details = details; // Bank details (Account Number, Bank Name, IFSC)
    withdrawRequest.paymentGateway = paymentGateway || "Bank Transfer";
    withdrawRequest.deductedOnSubmit = true;
    withdrawRequest.date = moment().format("YYYY-MM-DD HH:mm:ss");

    const history = new History();
    history.userId = user._id;
    history.diamond = diamondToWithdraw;
    history.type = 4; // withdrawal
    history.isIncome = false;
    history.date = withdrawRequest.date;

    await Promise.all([withdrawRequest.save(), history.save()]);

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
