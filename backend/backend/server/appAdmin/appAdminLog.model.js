const mongoose = require("mongoose");

const appAdminLogSchema = new mongoose.Schema(
  {
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    action: { type: String, required: true }, // e.g., "BLOCK_USER", "DELETE_USER", "UPDATE_USER"
    targetUserId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    details: { type: String, default: "" },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("AppAdminLog", appAdminLogSchema);
