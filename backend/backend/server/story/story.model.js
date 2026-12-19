const mongoose = require("mongoose");

const storySchema = new mongoose.Schema(
    {
        userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
        image: { type: String, default: null },
        video: { type: String, default: null },
        musicTitle: { type: String, default: "" },
        musicUrl: { type: String, default: "" },
        viewers: [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
        createdAt: { type: Date, default: Date.now },
    },
    {
        versionKey: false,
    }
);

// TTL index to automatically delete stories after 24 hours (86400 seconds)
storySchema.index({ createdAt: 1 }, { expireAfterSeconds: 86400 });
storySchema.index({ userId: 1 });

module.exports = mongoose.model("Story", storySchema);
