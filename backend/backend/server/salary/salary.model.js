const mongoose = require("mongoose");

const salarySchema = new mongoose.Schema(
  {
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin" },
    amount: { type: Number, default: 0 },
    month: { type: String }, // Format: "MM-YYYY"
    status: { type: Number, enum: [0, 1], default: 0 }, // 0: Pending, 1: Paid
    date: { type: String },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("Salary", salarySchema);
