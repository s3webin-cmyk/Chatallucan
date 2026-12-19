const mongoose = require("mongoose");

const adminSchema = new mongoose.Schema(
  {
    name: String,
    email: String,
    password: String,
    image: String,
    role: { type: Number, default: 1 }, // 0: SuperAdmin, 1: Admin, 2: Agent
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin", default: null },
    uniqueId: { type: String, default: null },
    wallet: { type: Number, default: 0 },
    purchaseCode: { type: String, default: null },
    mobileNumber: { type: String, default: null },
    whatsappLink: { type: String, default: null },
    availableStock: { type: Number, default: 0 }, // For Agents to sell to users
    isActive: { type: Boolean, default: true },
    isBlock: { type: Boolean, default: false },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("Admin", adminSchema);
