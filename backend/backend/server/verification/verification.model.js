const mongoose = require("mongoose");

const verificationRequestSchema = new mongoose.Schema(
    {
        userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
        name: { type: String, default: "" },
        documentImage: { type: String, default: "" }, // Identity proof image
        selfieImage: { type: String, default: "" },   // Selfie for verification
        status: { type: Number, enum: [0, 1, 2], default: 0 }, // 0: Pending, 1: Approved, 2: Rejected
        rejectionReason: { type: String, default: "" },
    },
    {
        timestamps: true,
        versionKey: false,
    }
);

module.exports = mongoose.model("VerificationRequest", verificationRequestSchema);
