const mongoose = require("mongoose");

const settingSchema = new mongoose.Schema(
  {
    agoraKey: { type: String, default: "AGORA KEY" },
    agoraCertificate: { type: String, default: "AGORA CERTIFICATE" },
    privacyPolicyLink: { type: String, default: "PRIVACY POLICY LINK" },
    privacyPolicyText: { type: String, default: "PRIVACY POLICY TEXT" },
    termAndCondition: { type: String, default: "Term And Condition" },
    googlePlayEmail: { type: String, default: "GOOGLE PLAY EMAIL" },
    googlePlayKey: { type: String, default: "GOOGLE PLAY KEY" },
    googlePlaySwitch: { type: Boolean, default: false },
    stripeSwitch: { type: Boolean, default: false },
    stripePublishableKey: { type: String, default: "STRIPE PUBLISHABLE KEY" },
    stripeSecretKey: { type: String, default: "STRIPE SECRET KEY" },
    isAppActive: { type: Boolean, default: true },
    isFake: { type: Boolean, default: false },
    welcomeMessage: { type: String, default: "Welcome to Chat All U Can" }, // minimum diamond for withdraw [redeem]
    redirectAppUrl: { type: String, default: "Here Redirect App URL" },
    redirectMessage: { type: String, default: "Here Redirect Message" },
    razorSecretKey: { type: String, default: "RAZOR_SECRET_KEY" },
    razorPayId: { type: String, default: "RAZOR_PAY_ID" },
    razorPay: { type: Boolean, default: true },
    chargeForMessage: { type: Number, default: 0 },
    videoCallCharge: { type: Number, default: 0 },
    contactSupport: { type: String, default: "CONTACT_SUPPORT" },
    howToWithdraw: { type: String, default: "CONTACT_SUPPORT" },
    diamond: { type: Number, default: 0 },
    withdrawLimit: { type: Number, default: 0 },
    privateKey: { type: Object, default: {} }, //firebase.json handle notification
    adminCommission: { type: Number, default: 0 }, //in %
    // ======= Feature Flags =======
    isStory: { type: Boolean, default: true },
    isQRCode: { type: Boolean, default: true },
    isVerification: { type: Boolean, default: true },
    isHashtags: { type: Boolean, default: true },
    isVideoCall: { type: Boolean, default: true },
    isLiveStreaming: { type: Boolean, default: true },
    isMessageRequest: { type: Boolean, default: true },
    isPKBattle: { type: Boolean, default: false },
    isAICaption: { type: Boolean, default: false },
    isWatermark: { type: Boolean, default: false },
    isAdActive: { type: Boolean, default: false },
    isContentFiltering: { type: Boolean, default: false },
    admobBannerId: { type: String, default: "" },
    admobInterstitialId: { type: String, default: "" },
    isMultiLive: { type: Boolean, default: false },
    isAudioBoard: { type: Boolean, default: false },
    pkGiftUnlockPoints: { type: [Number], default: [6000, 8000, 10000, 12000] },
  },
  {
    timestamps: false,
    versionKey: false,
  }
);

module.exports = mongoose.model("Setting", settingSchema);
