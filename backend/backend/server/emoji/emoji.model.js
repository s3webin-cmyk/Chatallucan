const mongoose = require("mongoose");

const emojiSchema = new mongoose.Schema(
  {
    key: { type: String, required: true, unique: true, trim: true },
    character: { type: String, default: "", trim: true },
    name: { type: String, default: "Emoji", trim: true },
    category: {
      type: String,
      enum: ["game", "expression", "vip", "party"],
      default: "expression",
      index: true,
    },
    image: { type: String, default: "" },
    animationType: {
      type: String,
      enum: ["none", "image", "gif", "lottie"],
      default: "none",
    },
    isFree: { type: Boolean, default: true },
    coin: { type: Number, default: 0 },
    unlockLevel: { type: Number, default: 1 },
    minVipLevel: { type: Number, default: 0 },
    sortOrder: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

emojiSchema.index({ category: 1, isActive: 1, sortOrder: 1 });

module.exports = mongoose.model("Emoji", emojiSchema);
