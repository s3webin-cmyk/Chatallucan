const mongoose = require("mongoose");

const messageRequestSchema = new mongoose.Schema(
    {
        sender: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
        receiver: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
        status: {
            type: String,
            enum: ["pending", "accepted", "declined"],
            default: "pending",
        },
        message: { type: String, default: "" }, // optional intro message
    },
    {
        timestamps: true,
        versionKey: false,
    }
);

// Prevent duplicate requests between same users
messageRequestSchema.index({ sender: 1, receiver: 1 }, { unique: true });

module.exports = mongoose.model("MessageRequest", messageRequestSchema);
