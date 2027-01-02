const Gift = require("./gift.model");
const fs = require("fs");
const path = require("path");

const { deleteFiles, deleteFile } = require("../../util/deleteFile");

const { clampGiftDiamondPrice, GIFT_LIMITS } = require("./giftEconomy.helper");

const APP_DEFAULT_GIFTS = [
  // Category: gift
  {
    key: "emerald_chest",
    name: "Emerald Box",
    badge: "HOT",
    category: "gift",
    coin: 100,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_emerald_box.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "confetti_burst",
    sortOrder: 1,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "gem_treasure",
    name: "Gem Treasure",
    badge: "VIP",
    category: "gift",
    coin: 500,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_chest_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "golden_glow",
    sortOrder: 2,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "lunar_fox_sleigh",
    name: "Lunar Fox Sleigh",
    badge: "ANIM",
    category: "gift",
    coin: 1000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/gifts/lunar_fox_sleigh_icon.png",
    animation: "storage/app-assets/gifts/lunar_fox_sleigh.webp",
    animationType: "gif",
    animationStyle: "golden_glow",
    sortOrder: 3,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "phoenix_sky_chariot",
    name: "Phoenix Sky Chariot",
    badge: "MYTHIC",
    category: "gift",
    coin: 2000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/gifts/phoenix_sky_chariot_icon.png",
    animation: "storage/app-assets/gifts/phoenix_sky_chariot.webp",
    animationType: "gif",
    animationStyle: "fireworks",
    sortOrder: 4,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "golden_cup",
    name: "Golden Cup",
    badge: "MAX",
    category: "gift",
    coin: 3000,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_golden_cup.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "fireworks",
    sortOrder: 5,
    isActive: true,
    isEmoji: false,
  },

  // Category: activity
  {
    key: "lucky_coin_charm",
    name: "Lucky Charm",
    badge: "EVENT",
    category: "activity",
    coin: 10,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_ranking_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "pulse_aura",
    sortOrder: 6,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "recharge_deal",
    name: "Super Deal",
    badge: "DEAL",
    category: "activity",
    coin: 200,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_recharge_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "rocket_launch",
    sortOrder: 7,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "cyber_neon_hoverbike",
    name: "Cyber Superbike",
    badge: "CYBER",
    category: "activity",
    coin: 1200,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/gifts/cyber_neon_hoverbike_icon.png",
    animation: "storage/app-assets/gifts/cyber_neon_hoverbike.webp",
    animationType: "gif",
    animationStyle: "rocket_launch",
    sortOrder: 8,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "luxury_affair",
    name: "Luxury Affair",
    badge: "EPIC",
    category: "activity",
    coin: 2500,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_golden_cup.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "fireworks",
    sortOrder: 9,
    isActive: true,
    isEmoji: false,
  },

  // Category: intimacy
  {
    key: "intimacy_spark",
    name: "Warm Heart",
    badge: "+1 INT",
    category: "intimacy",
    coin: 10,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_romance.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "heart_shower",
    sortOrder: 10,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "gala_romance",
    name: "Gala Romance",
    badge: "LOVE",
    category: "intimacy",
    coin: 500,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_romance.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "heart_shower",
    sortOrder: 11,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "gilded_luxury",
    name: "Gilded Bond",
    badge: "RARE",
    category: "intimacy",
    coin: 1000,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_bond_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "heart_shower",
    sortOrder: 12,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "imperial_lotus_palace",
    name: "Imperial Lotus",
    badge: "ROYAL",
    category: "intimacy",
    coin: 3000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/gifts/imperial_lotus_palace_icon.png",
    animation: "storage/app-assets/gifts/imperial_lotus_palace.webp",
    animationType: "gif",
    animationStyle: "confetti_burst",
    sortOrder: 13,
    isActive: true,
    isEmoji: false,
  },

  // Category: playful
  {
    key: "rotten_tomato",
    name: "Rotten Tomato",
    badge: "FUN",
    category: "playful",
    coin: 10,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_tomato.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "pulse_aura",
    sortOrder: 14,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "cheeky_surprise",
    name: "Surprise Box",
    badge: "LOL",
    category: "playful",
    coin: 50,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_gift_emerald_box.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "confetti_burst",
    sortOrder: 15,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "party_blast",
    name: "Party Blast",
    badge: "PARTY",
    category: "playful",
    coin: 300,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_chest_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "confetti_burst",
    sortOrder: 16,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "mega_prank_rocket",
    name: "Mega Rocket",
    badge: "BOOM",
    category: "playful",
    coin: 1500,
    platFormType: 2,
    type: 0,
    image: "storage/app-assets/icons3d/icon_recharge_3d.jpg",
    animation: "",
    animationType: "none",
    animationStyle: "rocket_launch",
    sortOrder: 17,
    isActive: true,
    isEmoji: false,
  },

  // Video gifts (YouTube MP4 animations)
  {
    key: "yt_video_gift_1",
    name: "Immortal Battle",
    badge: "VIDEO",
    category: "gift",
    coin: 1000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_gift_golden_cup.jpg",
    animation: "storage/gifts/gift_yt_1.mp4",
    animationType: "video",
    animationStyle: "fireworks",
    sortOrder: 28,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_2",
    name: "SSS Awakening",
    badge: "VIDEO",
    category: "gift",
    coin: 1500,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_chest_3d.jpg",
    animation: "storage/gifts/gift_yt_2.mp4",
    animationType: "video",
    animationStyle: "golden_glow",
    sortOrder: 29,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_3",
    name: "Ghost Shelter",
    badge: "VIDEO",
    category: "activity",
    coin: 1800,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_ranking_3d.jpg",
    animation: "storage/gifts/gift_yt_3.mp4",
    animationType: "video",
    animationStyle: "confetti_burst",
    sortOrder: 30,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_4",
    name: "Rocky Thunder",
    badge: "VIDEO",
    category: "activity",
    coin: 2000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_recharge_3d.jpg",
    animation: "storage/gifts/gift_yt_4.mp4",
    animationType: "video",
    animationStyle: "rocket_launch",
    sortOrder: 31,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_5",
    name: "Salaar Storm",
    badge: "VIDEO",
    category: "intimacy",
    coin: 2200,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_bond_3d.jpg",
    animation: "storage/gifts/gift_yt_5.mp4",
    animationType: "video",
    animationStyle: "fireworks",
    sortOrder: 32,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_6",
    name: "Golden Salvo",
    badge: "VIDEO",
    category: "intimacy",
    coin: 2500,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_gift_romance.jpg",
    animation: "storage/gifts/gift_yt_6.mp4",
    animationType: "video",
    animationStyle: "golden_glow",
    sortOrder: 33,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_7",
    name: "Phantom Ship",
    badge: "VIDEO",
    category: "playful",
    coin: 2800,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_gift_emerald_box.jpg",
    animation: "storage/gifts/gift_yt_7.mp4",
    animationType: "video",
    animationStyle: "confetti_burst",
    sortOrder: 34,
    isActive: true,
    isEmoji: false,
  },
  {
    key: "yt_video_gift_8",
    name: "Titan Roar",
    badge: "VIDEO",
    category: "playful",
    coin: 3000,
    platFormType: 2,
    type: 1,
    image: "storage/app-assets/icons3d/icon_gift_golden_cup.jpg",
    animation: "storage/gifts/gift_yt_8.mp4",
    animationType: "video",
    animationStyle: "rocket_launch",
    sortOrder: 35,
    isActive: true,
    isEmoji: false,
  },
];

function detectAnimationType(fileOrPath) {
  if (!fileOrPath) return "none";
  const str = typeof fileOrPath === "string"
    ? fileOrPath
    : `${fileOrPath.originalname || ""} ${fileOrPath.path || ""} ${fileOrPath.mimetype || ""}`;
  const lower = str.toLowerCase();
  if (lower.includes(".json") || lower.includes("application/json")) return "lottie";
  if (lower.includes(".mp4") || lower.includes(".webm") || lower.includes(".mov") || lower.includes("video/")) return "video";
  if (lower.includes(".gif") || lower.includes("image/gif")) return "gif";
  if (lower.includes(".webp") || lower.includes(".png") || lower.includes(".jpg") || lower.includes(".jpeg") || lower.includes("image/")) return "image";
  return "image";
}

function normalizeRelPath(p) {
  return String(p || "").replace(/\\/g, "/").replace(/^\/+/, "");
}

function safeUnlinkGiftFile(filePath) {
  if (!filePath) return;
  const normalized = path.normalize(String(filePath).replace(/^\/+/, ""));
  // Only delete uploaded files inside storage/storage/app-assets/gifts, not shared icons3d defaults
  if (
    !normalized.startsWith(path.normalize("storage/app-assets/gifts")) &&
    !normalized.startsWith(path.normalize("storage" + path.sep))
  ) {
    return;
  }
  if (normalized.startsWith(path.normalize("storage/app-assets/icons3d"))) {
    return;
  }
  try {
    const abs = path.resolve(process.cwd(), normalized);
    if (fs.existsSync(abs) && fs.statSync(abs).isFile()) {
      fs.unlinkSync(abs);
    }
  } catch (err) {
    console.warn("safeUnlinkGiftFile:", err.message);
  }
}

function cleanupUploadedFiles(req) {
  try {
    if (req.file) deleteFile(req.file);
    if (Array.isArray(req.files)) deleteFiles(req.files);
    if (req.files && !Array.isArray(req.files)) {
      Object.values(req.files).forEach((arr) => {
        if (Array.isArray(arr)) deleteFiles(arr);
      });
    }
  } catch (_) {}
}

async function ensureGiftsSeeded() {
  const ops = APP_DEFAULT_GIFTS.map((g) => ({
    updateOne: {
      filter: { key: g.key },
      update: { $setOnInsert: g },
      upsert: true,
    },
  }));
  const res = await Gift.bulkWrite(ops, { ordered: false });
  // Enforce Min 10 / Max 3000 Diamond pricing on paid non-emoji gifts
  await Gift.updateMany(
    { isEmoji: { $ne: true }, isFree: { $ne: true }, coin: { $gt: GIFT_LIMITS.MAX_DIAMOND } },
    { $set: { coin: GIFT_LIMITS.MAX_DIAMOND } }
  );
  await Gift.updateMany(
    { isEmoji: { $ne: true }, isFree: { $ne: true }, coin: { $lt: GIFT_LIMITS.MIN_DIAMOND } },
    { $set: { coin: GIFT_LIMITS.MIN_DIAMOND } }
  );
  return res.upsertedCount || 0;
}

// Create Gift
exports.store = async (req, res) => {
  try {
    const imageFiles = Array.isArray(req.files)
      ? req.files
      : (req.files && Array.isArray(req.files.image) ? req.files.image : []);
    const animFiles =
      req.files && !Array.isArray(req.files) && Array.isArray(req.files.animation)
        ? req.files.animation
        : [];

    const isFree = String(req.body.isFree || "") === "true";
    const parsedCoin = isFree ? 0 : parseInt(req.body.coin, 10);
    const unlockLevel = Math.max(1, parseInt(req.body.unlockLevel, 10) || 1);
    const platFormType =
      req.body.platFormType !== undefined && req.body.platFormType !== ""
        ? parseInt(req.body.platFormType, 10)
        : 2;

    if ((!isFree && (!parsedCoin || parsedCoin < 0 || Number.isNaN(parsedCoin))) || imageFiles.length === 0) {
      cleanupUploadedFiles(req);
      return res.status(200).json({ status: false, message: "Coin (or Free) and at least one Gift Image are required!" });
    }
    const coin = isFree ? 0 : clampGiftDiamondPrice(parsedCoin, false);

    const animFile = animFiles[0] || null;
    const animPath = animFile ? normalizeRelPath(animFile.path) : "";
    const animType = animFile ? detectAnimationType(animFile) : "none";
    const allowedCategories = ["gift", "activity", "intimacy", "playful"];
    const category = allowedCategories.includes(req.body.category) ? req.body.category : "gift";
    const allowedStyles = ["pulse_aura", "confetti_burst", "fireworks", "heart_shower", "rocket_launch", "golden_glow"];
    const animationStyle = allowedStyles.includes(req.body.animationStyle) ? req.body.animationStyle : "pulse_aura";

    const docs = imageFiles.map((file, idx) => {
      const imgPath = normalizeRelPath(file.path);
      const isGif = file.mimetype === "image/gif" || imgPath.toLowerCase().endsWith(".gif");
      const rawName = (req.body.name || "").trim();
      const baseSlug = (rawName || `gift_${coin}_${Date.now()}`)
        .toLowerCase()
        .replace(/[^a-z0-9]+/g, "_")
        .replace(/^_+|_+$/g, "");
      const key = idx === 0 ? `${baseSlug}_${Date.now().toString(36)}` : `${baseSlug}_${idx}_${Date.now().toString(36)}`;
      return {
        key,
        name: rawName || `Gift ${coin}`,
        badge: (req.body.badge || "").trim().toUpperCase(),
        category,
        image: imgPath,
        animation: animPath || (isGif ? imgPath : ""),
        animationType: animPath ? animType : (isGif ? "gif" : "none"),
        animationStyle,
        coin,
        isFree,
        unlockLevel,
        platFormType: Number.isNaN(platFormType) ? 2 : platFormType,
        type: isGif ? 1 : 0,
        sortOrder: parseInt(req.body.sortOrder, 10) || 0,
        isActive: req.body.isActive === undefined ? true : String(req.body.isActive) !== "false",
      };
    });

    const created = await Gift.insertMany(docs);

    return res.status(200).json({
      status: true,
      message: "Gift created successfully!",
      gift: created,
    });
  } catch (error) {
    console.log(error);
    cleanupUploadedFiles(req);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

function escapeSearchRegex(str) {
  return String(str || "").replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function parseBoolParam(val) {
  if (val === undefined || val === null || val === "") return null;
  if (val === true || String(val).toLowerCase() === "true" || String(val) === "1") return true;
  if (val === false || String(val).toLowerCase() === "false" || String(val) === "0") return false;
  return null;
}

// Get all gifts (auto-seeds canonical app gifts if collection is empty; supports active/inactive & search filters)
exports.index = async (req, res) => {
  try {
    await ensureGiftsSeeded();
    const includeInactive = String(req.query.includeInactive || "").toLowerCase() === "true";
    const statusParam = String(req.query.status || "").trim().toLowerCase();
    const isActiveParam = parseBoolParam(req.query.isActive);
    const category = (req.query.category || "").trim().toLowerCase();
    const searchRaw = String(req.query.search ?? req.query.q ?? "").trim();
    const hasAnimationParam = parseBoolParam(req.query.hasAnimation);
    const animationType = String(req.query.animationType || "").trim().toLowerCase();
    const animationStyle = String(req.query.animationStyle || "").trim();
    const isFreeParam = parseBoolParam(req.query.isFree);
    const minCoin = req.query.minCoin !== undefined && req.query.minCoin !== "" ? Number(req.query.minCoin) : null;
    const maxCoin = req.query.maxCoin !== undefined && req.query.maxCoin !== "" ? Number(req.query.maxCoin) : null;

    const andConditions = [];

    // Active / Inactive filter
    if (statusParam === "inactive" || isActiveParam === false) {
      andConditions.push({ isActive: false });
    } else if (statusParam === "active" || isActiveParam === true) {
      andConditions.push({ isActive: { $ne: false } });
    } else if (statusParam !== "all" && !includeInactive) {
      andConditions.push({ isActive: { $ne: false } });
    }

    if (category && category !== "all") {
      andConditions.push({ category });
    }

    if (hasAnimationParam === true) {
      andConditions.push({ animation: { $nin: ["", null] } });
    } else if (hasAnimationParam === false) {
      andConditions.push({ $or: [{ animation: "" }, { animation: null }, { animation: { $exists: false } }] });
    }

    if (animationType && animationType !== "all") {
      andConditions.push({ animationType });
    }

    if (animationStyle && animationStyle !== "all") {
      andConditions.push({ animationStyle });
    }

    if (isFreeParam !== null) {
      if (isFreeParam) {
        andConditions.push({ $or: [{ isFree: true }, { coin: 0 }] });
      } else {
        andConditions.push({ isFree: { $ne: true }, coin: { $gt: 0 } });
      }
    }

    if ((minCoin !== null && !Number.isNaN(minCoin)) || (maxCoin !== null && !Number.isNaN(maxCoin))) {
      const coinRange = {};
      if (minCoin !== null && !Number.isNaN(minCoin)) coinRange.$gte = minCoin;
      if (maxCoin !== null && !Number.isNaN(maxCoin)) coinRange.$lte = maxCoin;
      andConditions.push({ coin: coinRange });
    }

    if (searchRaw) {
      const rx = new RegExp(escapeSearchRegex(searchRaw), "i");
      const orConds = [
        { name: rx },
        { key: rx },
        { badge: rx },
        { category: rx },
        { animationStyle: rx },
        { animationType: rx },
        { animation: rx },
      ];
      if (!Number.isNaN(Number(searchRaw))) {
        orConds.push({ coin: Number(searchRaw) });
      }
      andConditions.push({ $or: orConds });
    }

    const filter = andConditions.length === 0 ? {} : andConditions.length === 1 ? andConditions[0] : { $and: andConditions };

    const [gift, activeCount, inactiveCount] = await Promise.all([
      Gift.find(filter).sort({ sortOrder: 1, createdAt: 1 }),
      Gift.countDocuments({ isActive: { $ne: false } }),
      Gift.countDocuments({ isActive: false }),
    ]);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      total: (gift || []).length,
      counts: {
        total: activeCount + inactiveCount,
        active: activeCount,
        inactive: inactiveCount,
      },
      gift: gift || [],
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

// Update Gift
exports.update = async (req, res) => {
  try {
    const giftId = req.params.giftId || req.query.giftId || req.body?.giftId;
    const gift = await Gift.findById(giftId);
    if (!gift) {
      cleanupUploadedFiles(req);
      return res.status(200).json({ status: false, message: "Gift does not Exist!" });
    }

    const imageFile = req.file || (req.files && Array.isArray(req.files.image) ? req.files.image[0] : null);
    const animFile = req.files && Array.isArray(req.files.animation) ? req.files.animation[0] : null;

    if (imageFile) {
      safeUnlinkGiftFile(gift.image);
      const imgPath = normalizeRelPath(imageFile.path);
      gift.type = imageFile.mimetype === "image/gif" || imgPath.toLowerCase().endsWith(".gif") ? 1 : 0;
      gift.image = imgPath;
    }

    if (animFile) {
      safeUnlinkGiftFile(gift.animation);
      gift.animation = normalizeRelPath(animFile.path);
      gift.animationType = detectAnimationType(animFile);
    } else if (String(req.body.clearAnimation || "") === "true") {
      safeUnlinkGiftFile(gift.animation);
      gift.animation = "";
      gift.animationType = "none";
    }

    if (req.body.name !== undefined) gift.name = String(req.body.name).trim() || gift.name;
    if (req.body.badge !== undefined) gift.badge = String(req.body.badge).trim().toUpperCase();
    if (req.body.category !== undefined) {
      const allowedCategories = ["gift", "activity", "intimacy", "playful"];
      if (allowedCategories.includes(req.body.category)) gift.category = req.body.category;
    }
    if (req.body.animationStyle !== undefined) {
      const allowedStyles = ["pulse_aura", "confetti_burst", "fireworks", "heart_shower", "rocket_launch", "golden_glow"];
      if (allowedStyles.includes(req.body.animationStyle)) gift.animationStyle = req.body.animationStyle;
    }
    if (req.body.isFree !== undefined) {
      gift.isFree = String(req.body.isFree) === "true";
    }
    if (gift.isFree) {
      gift.coin = 0;
    } else if (req.body.coin !== undefined && req.body.coin !== "") {
      const parsedCoin = parseInt(req.body.coin, 10);
      if (!Number.isNaN(parsedCoin) && parsedCoin >= 0) {
        gift.coin = clampGiftDiamondPrice(parsedCoin, false);
      }
    }
    if (req.body.unlockLevel !== undefined && req.body.unlockLevel !== "") {
      gift.unlockLevel = Math.max(1, parseInt(req.body.unlockLevel, 10) || 1);
    }
    if (req.body.platFormType !== undefined && req.body.platFormType !== "") {
      const parsedPlat = parseInt(req.body.platFormType, 10);
      if (!Number.isNaN(parsedPlat)) gift.platFormType = parsedPlat;
    }
    if (req.body.sortOrder !== undefined && req.body.sortOrder !== "") {
      gift.sortOrder = parseInt(req.body.sortOrder, 10) || 0;
    }
    if (req.body.status !== undefined) {
      const s = String(req.body.status).trim().toLowerCase();
      if (s === "active") gift.isActive = true;
      else if (s === "inactive") gift.isActive = false;
    }
    if (req.body.isActive !== undefined) {
      gift.isActive = String(req.body.isActive) !== "false";
    }

    await gift.save();

    return res.status(200).json({ status: true, message: "Gift updated successfully!", gift });
  } catch (error) {
    console.log(error);
    cleanupUploadedFiles(req);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Toggle or set Gift Active / Inactive status cleanly via JSON
exports.updateStatus = async (req, res) => {
  try {
    const giftId = req.params.giftId || req.query.giftId || req.body?.giftId;
    const gift = await Gift.findById(giftId);
    if (!gift) {
      return res.status(200).json({ status: false, message: "Gift does not Exist!" });
    }

    const rawStatus = req.body?.status !== undefined ? String(req.body.status).trim().toLowerCase() : "";
    const parsedActive = parseBoolParam(req.body?.isActive);

    if (rawStatus === "active") {
      gift.isActive = true;
    } else if (rawStatus === "inactive") {
      gift.isActive = false;
    } else if (parsedActive !== null) {
      gift.isActive = parsedActive;
    } else {
      gift.isActive = !(gift.isActive !== false);
    }

    await gift.save();
    return res.status(200).json({
      status: true,
      message: gift.isActive ? "Gift activated!" : "Gift set to inactive!",
      gift,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Delete Gift
exports.destroy = async (req, res) => {
  try {
    const giftId = req.params.giftId || req.query.giftId;
    const gift = await Gift.findById(giftId);
    if (!gift) {
      return res.status(200).json({ status: false, message: "Gift does not exist!!" });
    }

    safeUnlinkGiftFile(gift.image);
    safeUnlinkGiftFile(gift.animation);

    await gift.deleteOne();

    return res.status(200).json({ status: true, message: "Gift deleted successfully!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

// Seed / sync default built-in app gifts without overwriting customized records
exports.seedGifts = async (req, res) => {
  try {
    const ops = APP_DEFAULT_GIFTS.map((g) => ({
      updateOne: {
        filter: { key: g.key },
        update: { $setOnInsert: g },
        upsert: true,
      },
    }));
    const result = await Gift.bulkWrite(ops, { ordered: false });
    const gifts = await Gift.find().sort({ sortOrder: 1, createdAt: 1 });
    return res.status(200).json({
      status: true,
      message: "App gifts synced successfully!",
      inserted: result.upsertedCount || 0,
      gift: gifts,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};
