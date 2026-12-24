const RoomPremium = require("./roomPremium.model");
const User = require("../user/user.model");
const WalletHistory = require("../history/history.model");
const LiveUser = require("../liveUser/liveUser.model");
const { ROOM_PREMIUM_PLANS, VIP_ECONOMY, effectiveVipLevel } = require("../liveUser/roomLevelRules");

exports.getRoomPremiumStatus = async (req, res) => {
  try {
    const userId = (req.query.userId || "").toString().trim();
    const now = new Date();
    let activeSub = null;
    if (userId) {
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
    const { userId, liveStreamingId, planKey = "month", payWith = "diamond" } = req.body;

    if (!userId) {
      return res.status(200).json({ status: false, message: "User ID is required" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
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

    const plan = ROOM_PREMIUM_PLANS[planKey] || ROOM_PREMIUM_PLANS.month;
    const costDiamonds = plan.diamonds; // 50 / day, 300 / week, 700 / month
    let usedCurrency = "diamond";

    if (payWith === "star") {
      const starsNeeded = Math.ceil(costDiamonds / VIP_ECONOMY.STAR_TO_DIAMOND);
      if ((user.starBalance || 0) < starsNeeded) {
        return res.status(200).json({
          status: false,
          message: `Insufficient Stars! Need ${starsNeeded} Stars (${costDiamonds} Diamonds value).`,
        });
      }
      user.starBalance -= starsNeeded;
      usedCurrency = "star";
    } else {
      if ((user.diamond || 0) < costDiamonds) {
        return res.status(200).json({
          status: false,
          message: `Insufficient Diamonds! ${plan.label} costs ${costDiamonds} Diamonds.`,
        });
      }
      user.diamond -= costDiamonds;
    }

    await user.save();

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
      await LiveUser.updateMany({ userId }, { $set: { roomLevel: Math.max(4, 1) } }).catch(() => {});
    }

    return res.status(200).json({
      status: true,
      message: `${plan.label} activated! 15 & 25 seats unlocked.`,
      hasActivePremium: true,
      premium,
      diamond: user.diamond,
      starBalance: user.starBalance,
    });
  } catch (error) {
    console.error("subscribeRoomPremium error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
