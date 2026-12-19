const mongoose = require("mongoose");

const roomTaskSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory" },
    date: { type: String, required: true }, // Format: YYYY-MM-DD
    
    // Today's Task Progress
    micTimeMins: { type: Number, default: 0 },
    sharedRoomCount: { type: Number, default: 0 },
    sentDiamondGift: { type: Number, default: 0 },
    receivedDiamondGift: { type: Number, default: 0 },
    
    // Room tasks
    newTagUsersFollowing: { type: Number, default: 0 },
    newTagUserMicMins: { type: Number, default: 0 },
    stayInRoomMins: { type: Number, default: 0 },
    roomSharedCount: { type: Number, default: 0 },

    intimacyPoints: { type: Number, default: 0 }
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

roomTaskSchema.index({ userId: 1, date: 1 });
roomTaskSchema.index({ liveStreamingId: 1 });

module.exports = mongoose.model("RoomTask", roomTaskSchema);
