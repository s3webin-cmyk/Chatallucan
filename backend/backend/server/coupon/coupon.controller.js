const Coupon = require("./coupon.model");
const User = require("../user/user.model");
const dayjs = require("dayjs");

// Admin: Create Coupon
exports.createCoupon = async (req, res) => {
  try {
    const coupon = new Coupon(req.body);
    await coupon.save();
    return res.status(200).json({ status: true, message: "Coupon created", data: coupon });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Admin: Get all Coupons
exports.getCoupons = async (req, res) => {
  try {
    const coupons = await Coupon.find().sort({ createdAt: -1 });
    return res.status(200).json({ status: true, message: "Success", data: coupons });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// App: Apply Coupon
exports.applyCoupon = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { code } = req.body || {};
    if (!code || typeof code !== "string" || !code.trim()) {
      return res.status(400).json({ status: false, message: "Please provide a coupon code" });
    }

    const normCode = code.trim().toUpperCase();
    const now = new Date();

    // Atomically claim the coupon so concurrent requests cannot bypass maxUsage or reuse
    const coupon = await Coupon.findOneAndUpdate(
      {
        code: normCode,
        isActive: true,
        $or: [
          { expiryDate: null },
          { expiryDate: { $exists: false } },
          { expiryDate: { $gt: now } },
        ],
        $expr: { $lt: ["$usedCount", "$maxUsage"] },
        usedBy: { $ne: req.user._id },
      },
      {
        $inc: { usedCount: 1 },
        $addToSet: { usedBy: req.user._id },
      },
      { new: true }
    );

    if (!coupon) {
      const existing = await Coupon.findOne({ code: normCode });
      if (!existing) {
        return res.status(200).json({ status: false, message: "Invalid coupon code" });
      }
      if (!existing.isActive) {
        return res.status(200).json({ status: false, message: "Coupon is no longer active" });
      }
      if (existing.expiryDate && dayjs().isAfter(dayjs(existing.expiryDate))) {
        return res.status(200).json({ status: false, message: "Coupon has expired" });
      }
      if (Array.isArray(existing.usedBy) && existing.usedBy.some((id) => String(id) === String(req.user._id))) {
        return res.status(200).json({ status: false, message: "You have already used this coupon" });
      }
      return res.status(200).json({ status: false, message: "Coupon usage limit reached" });
    }

    const reward = Math.max(0, Number(coupon.coinReward) || 0);
    const updatedUser = await User.findByIdAndUpdate(
      req.user._id,
      { $inc: { coin: reward } },
      { new: true }
    );
    if (!updatedUser) {
      await Coupon.findByIdAndUpdate(coupon._id, {
        $inc: { usedCount: -1 },
        $pull: { usedBy: req.user._id },
      }).catch(() => {});
      return res.status(404).json({ status: false, message: "User not found" });
    }

    return res.status(200).json({
      status: true,
      message: `Coupon applied successfully! You received ${reward} coins.`,
      coin: updatedUser.coin,
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
