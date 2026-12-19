const mongoose = require("mongoose");
const monthlyCardSchema = new mongoose.Schema({
  name: { type: String, default: "Standard Plan" },
  price: { type: Number, default: 9.99 },
  validity: { type: Number, default: 30 }, // Days
  dailyCoin: { type: Number, default: 100 },
  dailyDiamond: { type: Number, default: 0 },
  badge: { type: String, default: "" },
}, { timestamps: true });
module.exports = mongoose.model("MonthlyCard", monthlyCardSchema);
