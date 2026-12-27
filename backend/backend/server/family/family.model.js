const mongoose = require("mongoose");

const familySchema = new mongoose.Schema(
  {
    name: { type: String, required: true },
    image: { type: String, default: null },
    bio: { type: String, default: "" },
    announcement: { type: String, default: "" },
    country: { type: String, default: "India" },
    ownerId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    members: [
      {
        userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
        role: { type: String, enum: ["owner", "admin", "member"], default: "member" },
        joinedAt: { type: Date, default: Date.now }
      }
    ],
    maxMembers: { type: Number, default: 50 },
    totalStars: { type: Number, default: 0 },
    level: { type: Number, default: 1 },
    diamondsSpent: { type: Number, default: 30 },
    liveUserId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveUser", default: null },
    roomNumber: { type: Number, default: null },
    roomAccessMode: { type: String, enum: ["Family Only", "Any Users"], default: "Family Only" }
  },
  {
    timestamps: true,
    versionKey: false
  }
);

familySchema.index({ ownerId: 1 });
familySchema.index({ "members.userId": 1 });
familySchema.index({ country: 1 });

module.exports = mongoose.model("Family", familySchema);
