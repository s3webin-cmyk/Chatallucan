const mongoose = require("mongoose");

const appAdminEmailSchema = new mongoose.Schema(
  {
    email: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
    },
    label: { type: String, default: "Limited Admin" },
    addedBy: { type: String, default: "system" },
    permissions: {
      canManageCoins: { type: Boolean, default: false },
      canManageUsers: { type: Boolean, default: true },
      canManageAgencies: { type: Boolean, default: false },
      canManageRooms: { type: Boolean, default: true },
      canManageAdmins: { type: Boolean, default: false },
      canBanUsers: { type: Boolean, default: true },
    },
    limits: {
      // -1 means unlimited; >= 0 is the numeric cap
      maxCoinMintPerDay: { type: Number, default: 0 },
      maxCoinTransfer: { type: Number, default: -1 },
      maxDiamondTransfer: { type: Number, default: -1 },
    },
    dailyCoinMintUsed: { type: Number, default: 0 },
    dailyCoinMintDate: { type: String, default: "" },
    revokedByPrimaryOwner: { type: Boolean, default: false },
    revokedAt: { type: Date, default: null },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("AppAdminEmail", appAdminEmailSchema);
