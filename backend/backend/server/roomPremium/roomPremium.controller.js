const RoomPremium = require("./roomPremium.model");
const User = require("../user/user.model");
const WalletHistory = require("../history/history.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");

exports.subscribeRoomPremium = async (req, res) => {
  try {
    const { userId, liveStreamingId } = req.body;
    
    if (!userId || !liveStreamingId) {
      return res.status(200).json({ status: false, message: "Missing details" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    if (user.diamond < 1000) {
      return res.status(200).json({ status: false, message: "Insufficient Diamonds!" });
    }

    // Deduct diamonds
    user.diamond -= 1000;
    await user.save();

    // Create wallet history
    const walletHistory = new WalletHistory({
      user: userId,
      type: 0,
      diamond: 1000,
      isIncome: false,
    });
    await walletHistory.save();

    // Create premium record
    let premium = await RoomPremium.findOne({ userId, liveStreamingId });
    if (premium) {
      // Extend end date by 30 days
      premium.endDate = new Date(premium.endDate.getTime() + 30 * 24 * 60 * 60 * 1000);
      premium.isActive = true;
      await premium.save();
    } else {
      premium = new RoomPremium({
        userId,
        liveStreamingId,
        isActive: true,
        endDate: new Date(Date.now() + 30 * 24 * 60 * 60 * 1000),
      });
      await premium.save();
    }

    return res.status(200).json({ status: true, message: "Subscribed successfully!", premium });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
