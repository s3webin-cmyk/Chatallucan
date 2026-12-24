const mongoose = require("mongoose");

const appAssetSchema = new mongoose.Schema(
  {
    key: { type: String, required: true, unique: true, trim: true },
    legacyPaths: [{ type: String, trim: true }],
    category: {
      type: String,
      required: true,
      index: true,
      enum: [
        "frame",
        "vip_badge",
        "vip_preview",
        "chat_bubble",
        "dressup",
        "skin",
        "pk_chest",
        "pk_reward",
        "entrance",
        "quick_avatar",
        "icon3d",
        "ui_graphic",
        "lottie",
        "banner",
        "video",
      ],
    },
    name: { type: String, required: true, trim: true },
    description: { type: String, default: "" },
    filePath: { type: String, default: "" }, // e.g. "storage/app-assets/frames/vip_frame_1.png"
    url: { type: String, default: "" }, // optional explicit external/CDN URL
    previewUrl: { type: String, default: "" },
    meta: { type: mongoose.Schema.Types.Mixed, default: {} },
    sortOrder: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

appAssetSchema.index({ category: 1, isActive: 1, sortOrder: 1 });

module.exports = mongoose.model("AppAsset", appAssetSchema);
