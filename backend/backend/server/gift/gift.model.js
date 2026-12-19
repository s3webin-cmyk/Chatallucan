const mongoose = require("mongoose");

const giftSchema = new mongoose.Schema(
  {
    image: { type: String, default: "" },
    coin: Number,
    type: { type: Number, enum: [0, 1], default: 0 }, //0 : image , 1 : gif
    platFormType: { type: Number, enum: [0, 1, 2], default: 0 }, //0 : android , 1 : IOS, 2 : both
    isEmoji: { type: Boolean, default: false },
    emojiCharacter: { type: String, default: "" },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("Gift", giftSchema);
