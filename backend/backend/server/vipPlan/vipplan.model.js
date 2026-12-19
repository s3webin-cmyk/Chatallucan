const mongoose = require("mongoose");

const vipPlanSchema = new mongoose.Schema(
  {
    name: String,
    coin: Number,
    validity: Number, // days
    isActive: { type: Boolean, default: true },
    description: String,
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("VIPPlan", vipPlanSchema);
