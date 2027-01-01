const mongoose = require("mongoose");
const RoomPremium = require("./roomPremium.model");
const User = require("../user/user.model");
const WalletHistory = require("../history/history.model");
const LiveUser = require("../liveUser/liveUser.model");
const { ROOM_PREMIUM_PLANS, VIP_ECONOMY, effectiveVipLevel } = require("../liveUser/roomLevelRules");

exports.getRoomPremiumStatus = async (req, res) => {
  try {
    const userId = (req.user ? String(req.user._id) : (req.query.userId || "")).toString().trim();
    const now = new Date();
    let activeSub = null;
    if (userId && mongoose.Types.ObjectId.isValid(userId)) {
      activeSub = await RoomPremium.findOne({
        userId,
        isActive: true,
        endDate: { $gt: now },
      }).sort({ endDate: -1 });
    }
    return res.status(200).json({
      status: true,
      hasActivePremium: Boolean(activeSub),
      subscription: activeSub,
      plans: Object.values(ROOM_PREMIUM_PLANS),
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.subscribeRoomPremium = async (req, res) => {
  try {
    const { liveStreamingId, planKey = "month", payWith = "diamond" } = req.body || {};
    const userId = req.user ? String(req.user._id) : String((req.body && req.body.userId) || "").trim();

    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid User ID is required" });
    }
    if (req.user && req.body && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot purchase Room Premium for another user." });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ status: false, message: "User not found" });
    }

    const vipLv = effectiveVipLevel(user);
    if (vipLv >= 16) {
      return res.status(200).json({
        status: true,
        message: "VIP 16 enjoys all 15/25/Unlimited mics free without subscription!",
        hasActivePremium: true,
        user,
      });
    }

    const safePlanKey = Object.prototype.hasOwnProperty.call(ROOM_PREMIUM_PLANS, planKey) ? planKey : "month";
    const plan = ROOM_PREMIUM_PLANS[safePlanKey];
    const costDiamonds = plan.diamonds; // 50 / day, 300 / week, 700 / month
    let usedCurrency = "diamond";
    let balanceField = "diamond";
    let debitAmount = costDiamonds;

    if (payWith === "star") {
      // Prevent 2x overcharge on plans < 100 Diamonds (1 Star = 100 Diamonds)
      if (costDiamonds < VIP_ECONOMY.STAR_TO_DIAMOND || costDiamonds % VIP_ECONOMY.STAR_TO_DIAMOND !== 0) {
        return res.status(400).json({
          status: false,
          message: `${plan.label} (${costDiamonds} Diamonds) cannot be paid in whole Stars (1 Star = ${VIP_ECONOMY.STAR_TO_DIAMOND} Diamonds). Please pay with Diamonds instead.`,
        });
      }
      debitAmount = costDiamonds / VIP_ECONOMY.STAR_TO_DIAMOND;
      balanceField = "starBalance";
      usedCurrency = "star";
    }

    // Atomic conditional debit prevents race-condition double-spend
    const updatedUser = await User.findOneAndUpdate(
      { _id: userId, [balanceField]: { $gte: debitAmount } },
      { $inc: { [balanceField]: -debitAmount } },
      { new: true }
    );
    if (!updatedUser) {
      return res.status(200).json({
        status: false,
        message:
          usedCurrency === "star"
            ? `Insufficient Stars! Need ${debitAmount} Stars (${costDiamonds} Diamonds value).`
            : `Insufficient Diamonds! ${plan.label} costs ${costDiamonds} Diamonds.`,
      });
    }

    await WalletHistory.create({
      userId,
      type: 0,
      diamond: usedCurrency === "diamond" ? costDiamonds : 0,
      coin: 0,
      isIncome: false,
      date: new Date().toISOString().slice(0, 19).replace("T", " "),
    });

    const addMs = plan.days * 24 * 60 * 60 * 1000;
    const now = Date.now();
    let premium = await RoomPremium.findOne({ userId, isActive: true }).sort({ endDate: -1 });
    if (premium && premium.endDate && premium.endDate.getTime() > now) {
      premium.endDate = new Date(premium.endDate.getTime() + addMs);
      premium.planKey = plan.key;
      premium.priceDiamonds = costDiamonds;
      premium.paidWith = usedCurrency;
      premium.maxMicsUnlocked = plan.maxMics;
      if (liveStreamingId) premium.liveStreamingId = liveStreamingId;
      await premium.save();
    } else {
      premium = await RoomPremium.create({
        userId,
        liveStreamingId: liveStreamingId || null,
        planKey: plan.key,
        maxMicsUnlocked: plan.maxMics,
        priceDiamonds: costDiamonds,
        paidWith: usedCurrency,
        isActive: true,
        startDate: new Date(now),
        endDate: new Date(now + addMs),
      });
    }

    if (liveStreamingId) {
      // Use $max so higher-level rooms (e.g. Lv.10) are never downgraded to Lv.4
      await LiveUser.updateMany({ userId }, { $max: { roomLevel: 4 } }).catch(() => {});
    }

    return res.status(200).json({
      status: true,
      message: `${plan.label} activated! 15 & 25 seats unlocked.`,
      hasActivePremium: true,
      premium,
      diamond: updatedUser.diamond,
      starBalance: updatedUser.starBalance,
    });
  } catch (error) {
    console.error("subscribeRoomPremium error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
