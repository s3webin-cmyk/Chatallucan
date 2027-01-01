const IntimacyBond = require("./intimacyBond.model");
const mongoose = require("mongoose");
const dayjs = require("dayjs");

exports.createBond = async (req, res) => {
  try {
    const { userId, liveStreamingId, durationMinutes } = req.body;
    if (!userId || !liveStreamingId) {
      return res.status(400).json({ status: false, message: "userId and liveStreamingId are required" });
    }
    if (!mongoose.Types.ObjectId.isValid(userId) || !mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      return res.status(400).json({ status: false, message: "Invalid userId or liveStreamingId" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot create bond for another user" });
    }
    const mins = durationMinutes !== undefined ? Number(durationMinutes) : 5;
    if (!Number.isFinite(mins) || mins <= 0) {
      return res.status(400).json({ status: false, message: "durationMinutes must be positive" });
    }

    const endTime = dayjs().add(mins, 'minute').toDate();

    const bond = new IntimacyBond({
      userId,
      liveStreamingId,
      durationMinutes: mins,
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
      return res.status(400).json({ status: false, message: "liveStreamingId is required" });
    }
    if (!mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      return res.status(400).json({ status: false, message: "Invalid liveStreamingId" });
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
