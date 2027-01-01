const User = require("../user/user.model");
const Family = require("../family/family.model");

// Get Rankings
exports.getRankings = async (req, res) => {
  try {
    const { type } = req.query; // 'gifter', 'receiver', or 'family'

    if (!type) {
      return res.status(200).json({ status: false, message: "Type is required! (gifter, receiver, family)" });
    }

    let list = [];

    if (type === "gifter") {
      list = await User.find({ isFake: false, isDeleted: { $ne: true }, isBlock: { $ne: true } })
        .sort({ spentCoin: -1 })
        .limit(50)
        .select("name profileImage spentCoin uniqueId level isVip bio")
        .lean();
    } else if (type === "receiver") {
      const rawReceivers = await User.find({ isFake: false, isDeleted: { $ne: true }, isBlock: { $ne: true } })
        .sort({ receivedGiftDiamonds: -1, totalGiftEarnings: -1 })
        .limit(50)
        .select("name profileImage receivedGiftDiamonds totalGiftEarnings uniqueId level isVip bio")
        .lean();
      list = rawReceivers.map((u) => ({
        ...u,
        diamond: u.receivedGiftDiamonds || u.totalGiftEarnings || 0,
      }));
    } else if (type === "family") {
      list = await Family.find()
        .sort({ totalStars: -1 })
        .limit(50)
        .populate("ownerId", "name profileImage uniqueId level isVip")
        .select("name image totalStars ownerId level");
    } else {
      return res.status(200).json({ status: false, message: "Invalid ranking type!" });
    }

    return res.status(200).json({
      status: true,
      message: "Success!",
      list
    });

  } catch (error) {
    console.error(error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};
