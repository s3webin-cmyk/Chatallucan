const mongoose = require("mongoose");

const liveUserSchema = new mongoose.Schema(
  {
    name: String,
    country: String,
    profileImage: String,
    coverImage: String,
    dob: String,
    token: String,
    channel: String,
    coin: Number,
    diamond: { type: Number, default: 0 },
    agoraUID: { type: Number, default: 0 },
    view: { type: Array, default: [] },
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory" },
    seats: {
      type: Array,
      default: [
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
        { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: false },
      ],
    },
    isMultiLive: { type: Boolean, default: false },
    isAudioLive: { type: Boolean, default: false },
    isVideoRoom: { type: Boolean, default: false },
    isPrivateLive: { type: Boolean, default: false },
    isLocked: { type: Boolean, default: false },
    lockPassword: { type: String, default: "" },
    lockDiamondFee: { type: Number, default: 0 },
    entryDiamondFee: { type: Number, default: 0 },
    announcement: { type: String, default: "" },
    roomPresentation: { type: String, default: "" },
    blockedUsers: { type: [String], default: [] },
    roomSkin: { type: String, default: "default" },
    roomTopic: { type: String, default: "Friend" },
    roomTitle: { type: String, default: "hey!come and lets chat" },
    theme: { type: String, default: "default" },
    roomEnterPermission: { type: String, default: "Everyone" },
    micCount: { type: Number, default: 4 },
    micPermission: { type: String, default: "Everyone" },
    mode: { type: String, default: "chat" },
    totalViews: { type: Number, default: 0 },
    isRewardClaimed: { type: Boolean, default: false },
    type: { type: Number, default: 0 }, // 0: Normal, 1: Multi, 2: Audio
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "User", default: null },
    adminName: { type: String, default: "" },
    adminImage: { type: String, default: "" },
    admins: { type: Array, default: [] },
    isHostOffline: { type: Boolean, default: false },
    isPermanentAdminRoom: { type: Boolean, default: false },
    permanentRoomIndex: { type: Number, default: null },
    isFamilyRoom: { type: Boolean, default: false },
    familyId: { type: mongoose.Schema.Types.ObjectId, ref: "Family", default: null },
    familyRoomAccess: { type: String, enum: ["Family Only", "Any Users"], default: "Family Only" },
    roomName: { type: String, default: "" },
    roomImage: { type: String, default: "" },
    roomFrame: { type: String, default: "" },
    roomNumber: { type: Number, default: null },
    roomExp: { type: Number, default: 150 },
    roomTargetExp: { type: Number, default: 5250 },
    roomLevel: { type: Number, default: 1 },
    pkState: {
      type: Object,
      default: {
        isActive: false,
        user1: null,
        user2: null,
        score1: 0,
        score2: 0,
        duration: 60,
        remainingTime: 60,
        startTime: null,
        isMinimized: false,
        winner: null,
      },
    },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

liveUserSchema.index({ userId: 1 });
liveUserSchema.index({ liveStreamingId: 1 });
liveUserSchema.index({ isPermanentAdminRoom: 1, permanentRoomIndex: 1 });
liveUserSchema.index({ familyId: 1 });

module.exports = mongoose.model("LiveUser", liveUserSchema);
