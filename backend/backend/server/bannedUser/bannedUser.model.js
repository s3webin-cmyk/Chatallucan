const mongoose = require("mongoose");

const bannedUserSchema = new mongoose.Schema(
  {
    identity: { type: String, default: null, index: true },
    email: { type: String, default: null, index: true },
    uniqueId: { type: Number, default: null, index: true },
    name: { type: String, default: null },
    reason: { type: String, default: "Permanently banned by admin" },
    bannedAt: { type: Date, default: Date.now },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("BannedUser", bannedUserSchema);
