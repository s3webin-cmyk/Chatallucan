const mongoose = require("mongoose");

const payuOrderSchema = new mongoose.Schema(
  {
    txnid: { type: String, unique: true, index: true },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    coinPlanId: { type: mongoose.Schema.Types.ObjectId, ref: "CoinPlan", default: null },
    amount: String, // INR, 2 decimals, exactly as sent to PayU
    productinfo: String,
    // pending -> processing -> success | failed
    status: { type: String, default: "pending", index: true },
    mihpayid: { type: String, default: "" },
    payuStatus: { type: String, default: "" },
    credited: { type: Boolean, default: false },
    currentCoin: { type: Number, default: 0 },
    message: { type: String, default: "" },
  },
  { timestamps: true, versionKey: false }
);

module.exports = mongoose.model("PayuOrder", payuOrderSchema);
