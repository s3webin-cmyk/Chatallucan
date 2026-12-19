const mongoose = require("mongoose");

const intimacyBondSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory", required: true },
    giftName: { type: String, default: "intimacy" },
    durationMinutes: { type: Number, enum: [5, 10], default: 5 },
    isActive: { type: Boolean, default: true },
    endTime: { type: Date }
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("IntimacyBond", intimacyBondSchema);
