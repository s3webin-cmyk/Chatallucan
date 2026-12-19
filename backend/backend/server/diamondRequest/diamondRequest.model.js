const mongoose = require("mongoose");

const DiamondRequestSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    userName: { type: String, default: "" },
    userImage: { type: String, default: "" },
    type: { type: String, enum: ["diamond", "coin"], default: "diamond" },
    amount: { type: Number, default: 0 },
    diamond: { type: Number, default: 0 },
    coin: { type: Number, default: 0 },
    reason: { type: String, default: "Balance Request" },
    status: { type: Number, default: 0 }, // 0: pending, 1: approved, 2: rejected
    adminNote: { type: String, default: "" },
    date: { type: String, default: "" },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

DiamondRequestSchema.index({ userId: 1 });
DiamondRequestSchema.index({ status: 1 });
DiamondRequestSchema.index({ type: 1 });

module.exports = mongoose.model("DiamondRequest", DiamondRequestSchema);
