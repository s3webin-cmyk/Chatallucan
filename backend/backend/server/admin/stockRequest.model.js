const mongoose = require("mongoose");

const stockRequestSchema = new mongoose.Schema(
  {
    agentId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin" },
    coin: { type: Number, default: 0 },
    status: { type: Number, enum: [0, 1, 2], default: 0 }, // 0: Pending, 1: Approved, 2: Declined
    date: { type: String },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("StockRequest", stockRequestSchema);
