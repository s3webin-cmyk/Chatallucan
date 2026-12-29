const mongoose = require("mongoose"); // required mongoose

// As you Choice  Field
const userSchema = new mongoose.Schema(
  {
    name: { type: String, default: "" },
    idName: { type: String, default: "" },
    bio: { type: String, default: "I am a Chat All U Can User ☺" },
    identity: String,
    fcm_token: { type: String, default: null },
    loginType: { type: Number, enum: [0, 1] }, // 0.quick 1.google
    platformType: { type: Number, enum: [0, 1], default: 0 }, //0.android  1.ios
    email: { type: String, default: "" },
    //password: { type: String, default: null },
    token: { type: String, default: null },
    channel: { type: String, default: null },
    liveStreamingId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "LiveStreamingHistory",
      default: null,
    },
    agoraUID: { type: Number, default: 0 },
    withdrawalDiamond: { type: Number, default: 0 },
    gender: String,
    date: String,
    uniqueId: Number,
    mobileNumber: { type: String, default: null },
    profileImage: { type: String, default: null },
    video: { type: String, default: null },
    coverImage: { type: String, default: null },
    age: Number,
    dob: { type: String, default: "01/01/2000" },
    diamond: { type: Number, default: 0 },
    coin: { type: Number, default: 0 },
    starBalance: { type: Number, default: 0 }, // 1 VIP Star = 100 Diamonds
    vipCoinBalance: { type: Number, default: 0 }, // 1 VIP Coin = 10 Diamonds
    intimacyScore: { type: Number, default: 0 }, // 10 Diamonds gifted = 1 Intimacy point
    exp: { type: Number, default: 0 },
    country: { type: String, default: "" },
    isOnline: { type: Boolean, default: false },
    isBusy: { type: Boolean, default: false },
    isLive: { type: Boolean, default: false },
    isBlock: { type: Boolean, default: false },
    isAppAdmin: { type: Boolean, default: false },
    isAgent: { type: Boolean, default: false },
    isDeleted: { type: Boolean, default: false },
    isFake: { type: Boolean, default: false },
    isCoinPlan: { type: Boolean, default: false },
    purchasedCoin: { type: Number, default: 0 },
    followers: { type: Number, default: 0 },
    following: { type: Number, default: 0 },
    closeFriends: [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
    closeFriendRequests: [{ type: mongoose.Schema.Types.ObjectId, ref: "User" }],
    honorPoints: { type: Number, default: 0 },
    honorMonthValue: { type: Number, default: 54000 },
    honorLevel: { type: Number, default: 1 },
    unlockedCloseFriendSeats: { type: Number, default: 3 },
    isVerified: { type: Boolean, default: false },
    plan: {
      planStartDate: String,
      coinPlanId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: "CoinPlan",
        default: null,
      },
    },
    agentId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin", default: null },
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin", default: null },
    isApproved: { type: Boolean, default: true },
    totalViews: { type: Number, default: 0 }, // Combined view count across all videos
    totalReelViews: { type: Number, default: 0 }, // views only for reel
    verificationTier: {
      type: String,
      enum: ["none", "ash", "blue", "gold"],
      default: "none",
    },
    isVip: { type: Boolean, default: false },
    isAdmin: { type: Boolean, default: false },
    vipExpiry: { type: Date, default: null },
    vipLevel: { type: Number, default: 0 },
    vipExp: { type: Number, default: 0 },
    currentPendant: { type: String, default: "" }, // For SVIP frames
    spentCoin: { type: Number, default: 0 },
    lastCheckIn: { type: Date, default: null },
    consecutiveCheckIns: { type: Number, default: 0 },
    monthlyCardExpiry: { type: Date, default: null },
    monthlyCardPlan: { type: mongoose.Schema.Types.ObjectId, ref: "MonthlyCard", default: null },
    level: { type: Number, default: 1 },
    purchasedFrames: { type: [String], default: [] }, // Array of Frame IDs
    currentFrame: { type: String, default: "" }, // Active Frame ID
    purchasedAnimations: { type: [String], default: [] }, // Array of Entrance Animation IDs
    equippedEntryAnimation: { type: String, default: "" }, // Active Entrance Animation ID
    purchasedChatBubbles: { type: [String], default: [] }, // Array of Chat Bubble IDs
    chatBubble: { type: String, default: "" }, // Active Chat Bubble ID
    coupleCard: { type: String, default: "" }, // Active VIP Couple Card ID
    location: {
      type: { type: String, enum: ['Point'], default: 'Point' },
      coordinates: { type: [Number], default: [0, 0] } // [longitude, latitude]
    },
    tags: { type: [String], default: [] },
    wealthLevel: { type: Number, default: 1 },
    guardianLevel: { type: Number, default: 0 },
    charmLevel: { type: Number, default: 1 },
    isOfficial: { type: Boolean, default: false },
    officialBadgeTitle: { type: String, default: "Official" },
    officialBadgeType: { type: String, default: "official" },
    unlockedOfficialBadges: { type: [String], default: ["official"] },
    squadName: { type: String, default: "Chat All U Can Squad !" },
    squadLevel: { type: Number, default: 30 },
    squadImage: { type: String, default: "" },
    dressups: { type: [String], default: ["casual_tank"] },
    currentDressup: { type: String, default: "casual_tank" },
    avatarModel: { type: String, default: "avatar_male_1" },
    pkLevel: { type: Number, default: 1 },
    pkExp: { type: Number, default: 0 },
    pkWins: { type: Number, default: 0 },
    pkBattles: { type: Number, default: 0 },
    pkChestsClaimed: { type: [String], default: [] },
    profileImageChangesUsed: { type: Number, default: 0 },
    profileVideoChangesUsed: { type: Number, default: 0 },
    idDeleteRecoverCount: { type: Number, default: 0 },
    deletedAt: { type: Date, default: null },
    adminRevokedByOwner: { type: Boolean, default: false },
    roomSkinsGallery: { type: [String], default: [] },
    roomFreeLockExpiry: { type: Date, default: null },
    // Persistent Room Identity & Level Perks
    roomNumber: { type: Number, default: null },
    roomName: { type: String, default: "" },
    roomImage: { type: String, default: "" },
    roomFrame: { type: String, default: "" },
    roomAnnouncement: { type: String, default: "Welcome everyone! Let's chat and have fun together!" },
    roomPresentation: { type: String, default: "" },
    roomTopic: { type: String, default: "Chat" },
    roomSkin: { type: String, default: "Nature" },
    roomLevel: { type: Number, default: 1 },
    roomExp: { type: Number, default: 150 },
    roomTargetExp: { type: Number, default: 5250 },
    roomMicCount: { type: Number, default: 10 },
    roomEnterPermission: { type: String, default: "Everyone" },
    micPermission: { type: String, default: "Everyone" },
    // Gift Earnings Tracking
    receivedGiftCount: { type: Number, default: 0 },
    receivedGiftCoins: { type: Number, default: 0 },
    receivedGiftDiamonds: { type: Number, default: 0 },
    totalGiftEarnings: { type: Number, default: 0 },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

userSchema.index({ location: "2dsphere" });

module.exports = mongoose.model("User", userSchema);
