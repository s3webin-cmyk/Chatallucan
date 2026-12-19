const mongoose = require("mongoose");

const roomPremiumSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory", required: true },
    isActive: { type: Boolean, default: true },
    startDate: { type: Date, default: Date.now },
    endDate: { type: Date }, // 30 days from start
  },
  {
    timestamps: true,
  }
);

module.exports = mongoose.model("RoomPremium", roomPremiumSchema);
