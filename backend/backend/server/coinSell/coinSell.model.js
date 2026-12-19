const mongoose = require("mongoose");

const coinSellSchema = new mongoose.Schema(
  {
    agentId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin" },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    coin: { type: Number, default: 0 },
    amount: { type: Number, default: 0 }, // Optional: price in $
    status: { type: Number, enum: [0, 1, 2], default: 0 }, // 0: Pending, 1: Approved, 2: Declined
    date: { type: String },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("CoinSell", coinSellSchema);
