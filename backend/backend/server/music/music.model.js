const mongoose = require("mongoose");

const musicSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    title: { type: String, required: true },
    artist: { type: String, default: "Chat All U Can Original" },
    audioFile: { type: String, required: true },
    duration: { type: Number, default: 0 },
    isDefault: { type: Boolean, default: false },
  },
  {
    timestamps: true,
  }
);

module.exports = mongoose.model("Music", musicSchema);
