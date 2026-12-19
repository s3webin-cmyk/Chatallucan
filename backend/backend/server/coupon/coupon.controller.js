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
    const { code } = req.body;
    if (!code) {
      return res.status(200).json({ status: false, message: "Please provide a coupon code" });
    }

    const coupon = await Coupon.findOne({ code: code.toUpperCase() });
    if (!coupon) {
      return res.status(200).json({ status: false, message: "Invalid coupon code" });
    }

    if (!coupon.isActive) {
      return res.status(200).json({ status: false, message: "Coupon is no longer active" });
    }

    if (coupon.expiryDate && dayjs().isAfter(dayjs(coupon.expiryDate))) {
      return res.status(200).json({ status: false, message: "Coupon has expired" });
    }

    if (coupon.usedCount >= coupon.maxUsage) {
      return res.status(200).json({ status: false, message: "Coupon usage limit reached" });
    }

    const user = await User.findById(req.user._id);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    if (coupon.usedBy.includes(user._id)) {
      return res.status(200).json({ status: false, message: "You have already used this coupon" });
    }

    // Apply reward
    user.coin += coupon.coinReward;
    await user.save();

    coupon.usedCount += 1;
    coupon.usedBy.push(user._id);
    await coupon.save();

    return res.status(200).json({ status: true, message: `Coupon applied successfully! You received ${coupon.coinReward} coins.` });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
