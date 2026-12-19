const mongoose = require("mongoose");

const postSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    postImage: { type: String, default: null }, // This can also act as the video thumbnail
    video: { type: String, default: null }, // Added for short video feed
    description: { type: String, default: null },
    date: String,
    isFake: { type: Boolean, default: false },
    aiCaption: { type: String, default: null }, // AI-generated caption from speech-to-text
    watermarkApplied: { type: Boolean, default: false }, // Whether watermark was applied
    isFlagged: { type: Boolean, default: false }, // Content moderation flag
    moderationScore: { type: Number, default: 0 }, // highest risk score (0-1)
    moderationReasons: { type: [String], default: [] }, // e.g. ['nudity (81%)']
    views: { type: Number, default: 0 }, // Video view count
    isCollection: { type: Boolean, default: false }, // Use for 'Collections' tab
    audio: { type: String, default: null }, // Background audio/music URL
    musicUrl: { type: String, default: null }, // Background music URL
    songTitle: { type: String, default: "Original Sound - Chat All U Can Music" },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

postSchema.index({ userId: 1 });

module.exports = mongoose.model("Post", postSchema);
