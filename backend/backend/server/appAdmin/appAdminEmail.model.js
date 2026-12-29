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
    label: { type: String, default: "App Admin" },
    addedBy: { type: String, default: "system" },
    revokedByPrimaryOwner: { type: Boolean, default: false },
    revokedAt: { type: Date, default: null },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("AppAdminEmail", appAdminEmailSchema);
