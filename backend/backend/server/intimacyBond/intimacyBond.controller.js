const IntimacyBond = require("./intimacyBond.model");
const dayjs = require("dayjs");

exports.createBond = async (req, res) => {
  try {
    const { userId, liveStreamingId, durationMinutes } = req.body;
    if (!userId || !liveStreamingId) {
      return res.status(200).json({ status: false, message: "userId and liveStreamingId are required" });
    }

    const endTime = dayjs().add(durationMinutes || 5, 'minute').toDate();

    const bond = new IntimacyBond({
      userId,
      liveStreamingId,
      durationMinutes: durationMinutes || 5,
      endTime
    });

    await bond.save();

    return res.status(200).json({
      status: true,
      message: "Intimacy Bond created successfully",
      bond
    });
  } catch (error) {
    console.error("createBond Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getActiveBonds = async (req, res) => {
  try {
    const { liveStreamingId } = req.query;
    if (!liveStreamingId) {
      return res.status(200).json({ status: false, message: "liveStreamingId is required" });
    }

    const bonds = await IntimacyBond.find({
      liveStreamingId,
      isActive: true,
      endTime: { $gt: new Date() }
    });

    return res.status(200).json({ status: true, message: "Success", bonds });
  } catch (error) {
    console.error("getActiveBonds Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};
