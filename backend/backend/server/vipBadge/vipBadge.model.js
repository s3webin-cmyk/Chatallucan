const mongoose = require("mongoose");

const vipBadgeSchema = new mongoose.Schema(
  {
    level: { type: Number, required: true, unique: true },
    image: { type: String, required: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("VipBadge", vipBadgeSchema);
