const mongoose = require("mongoose");

const pkBattleSchema = new mongoose.Schema(
    {
        hostA: {
            userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
            name: { type: String, default: "" },
            profileImage: { type: String, default: "" },
            liveUserId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveUser" },
            liveRoomId: { type: String, default: "" },
            channel: { type: String, default: "" },
            score: { type: Number, default: 0 },
            diamonds: { type: Number, default: 0 },
        },
        hostB: {
            userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
            name: { type: String, default: "" },
            profileImage: { type: String, default: "" },
            liveUserId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveUser" },
            liveRoomId: { type: String, default: "" },
            channel: { type: String, default: "" },
            score: { type: Number, default: 0 },
            diamonds: { type: Number, default: 0 },
        },
        status: {
            type: String,
            enum: ["pending", "active", "forfeit", "ended", "cancelled"],
            default: "pending",
        },
        winnerId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
        durationSeconds: { type: Number, default: 180 }, // 3 or 5 minutes
        forfeitSeconds: { type: Number, default: 60 },
        punishmentDare: { type: String, default: "" },
        rewardDiamonds: { type: Number, default: 0 },
        startedAt: { type: Date, default: null },
        endedAt: { type: Date, default: null },
    },
    {
        timestamps: true,
        versionKey: false,
    }
);

module.exports = mongoose.model("PKBattle", pkBattleSchema);
