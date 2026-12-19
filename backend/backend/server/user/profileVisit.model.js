const mongoose = require("mongoose");

const profileVisitSchema = new mongoose.Schema(
  {
    visitorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
    },
    visitedUserId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
    },
    timestamp: {
      type: Date,
      default: Date.now,
    },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

// We update the timestamp if the visitor visits again, so unique index on both.
profileVisitSchema.index({ visitedUserId: 1, visitorId: 1 }, { unique: true });

module.exports = mongoose.model("ProfileVisit", profileVisitSchema);
