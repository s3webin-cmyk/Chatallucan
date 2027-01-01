const mongoose = require("mongoose");

const giftSchema = new mongoose.Schema(
  {
    key: { type: String, default: "" },
    name: { type: String, default: "Gift" },
    badge: { type: String, default: "" },
    category: {
      type: String,
      enum: ["gift", "activity", "intimacy", "playful"],
      default: "gift",
    },
    image: { type: String, default: "" },
    animation: { type: String, default: "" },
    animationType: {
      type: String,
      enum: ["none", "gif", "lottie", "video", "image", "svga"],
      default: "none",
    },
    animationStyle: {
      type: String,
      enum: [
        "pulse_aura",
        "confetti_burst",
        "fireworks",
        "heart_shower",
        "rocket_launch",
        "golden_glow",
      ],
      default: "pulse_aura",
    },
    coin: Number,
    isFree: { type: Boolean, default: false },
    unlockLevel: { type: Number, default: 1 },
    type: { type: Number, enum: [0, 1], default: 0 }, // 0 : image , 1 : gif
    platFormType: { type: Number, enum: [0, 1, 2], default: 2 }, // 0 : android , 1 : IOS, 2 : both
    isEmoji: { type: Boolean, default: false },
    emojiCharacter: { type: String, default: "" },
    sortOrder: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("Gift", giftSchema);
