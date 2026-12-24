const mongoose = require("mongoose");

const roomPremiumSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory", default: null },
    planKey: { type: String, enum: ["day", "week", "month"], default: "month" },
    maxMicsUnlocked: { type: Number, default: 25 },
    priceDiamonds: { type: Number, default: 700 },
    paidWith: { type: String, enum: ["diamond", "star", "free"], default: "diamond" },
    isActive: { type: Boolean, default: true },
    startDate: { type: Date, default: Date.now },
    endDate: { type: Date, required: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

roomPremiumSchema.index({ userId: 1, endDate: -1 });

module.exports = mongoose.model("RoomPremium", roomPremiumSchema);
