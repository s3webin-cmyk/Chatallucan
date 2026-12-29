const fs = require("fs");
const path = require("path");
const Emoji = require("./emoji.model");
const { deleteFile } = require("../../util/deleteFile");

const GAME_EMOJIS = [
  { char: "🎲", name: "Dice Roll" },
  { char: "✌️", name: "Peace Sign" },
  { char: "⏰", name: "Alarm Timer" },
  { char: "🔢", name: "Numbers" },
  { char: "🎯", name: "Bullseye" },
  { char: "🎰", name: "Lucky Spin" },
  { char: "🕹️", name: "Arcade" },
  { char: "🎱", name: "8-Ball" },
  { char: "🪙", name: "Lucky Coin" },
  { char: "🎳", name: "Bowling" },
];

const EXPRESSION_EMOJIS = [
  { char: "😘", name: "Blow Kiss" },
  { char: "😚", name: "Kiss Smile" },
  { char: "😍", name: "Heart Eyes" },
  { char: "😎", name: "Cool Shades" },
  { char: "🤩", name: "Star Struck" },
  { char: "😲", name: "Astonished" },
  { char: "👳", name: "Turban Smile" },
  { char: "😤", name: "Triumph" },
  { char: "😱", name: "Shocked" },
  { char: "😂", name: "Tears of Joy" },
  { char: "🥳", name: "Party Face" },
  { char: "😉", name: "Wink" },
  { char: "😈", name: "Playful Devil" },
  { char: "🔥", name: "Fire" },
  { char: "💯", name: "100 Percent" },
  { char: "🌹", name: "Rose" },
  { char: "💖", name: "Sparkle Heart" },
  { char: "🥺", name: "Pleading Eyes" },
  { char: "🤘", name: "Rock On" },
  { char: "🤮", name: "Green Sick" },
  { char: "😴", name: "Sleepy" },
  { char: "🤔", name: "Thinking" },
  { char: "😵", name: "Dizzy" },
  { char: "😇", name: "Angel Halo" },
];

const VIP_EMOJIS = [
  { char: "👑", name: "Royal Crown" },
  { char: "👏", name: "Applause" },
  { char: "🙌", name: "Celebrate" },
  { char: "🤝", name: "Handshake" },
  { char: "🙏", name: "Namaste" },
  { char: "👋", name: "Wave" },
  { char: "💪", name: "Flex Power" },
  { char: "💎", name: "Diamond" },
  { char: "🏆", name: "Trophy" },
  { char: "✨", name: "Sparkles" },
  { char: "🌟", name: "Glowing Star" },
  { char: "🥂", name: "Cheers" },
  { char: "🍾", name: "Champagne" },
  { char: "🦁", name: "Lion" },
  { char: "🐯", name: "Tiger" },
  { char: "🦅", name: "Eagle" },
  { char: "🚀", name: "Rocket" },
  { char: "🏎️", name: "Supercar" },
  { char: "🏰", name: "Castle" },
  { char: "🏵️", name: "Rosette" },
];

function buildDefaultEmojis() {
  const docs = [];
  GAME_EMOJIS.forEach((e, idx) => {
    docs.push({
      key: `game_${idx + 1}_${e.name.toLowerCase().replace(/[^a-z0-9]+/g, "_")}`,
      character: e.char,
      name: e.name,
      category: "game",
      image: "",
      animationType: "none",
      isFree: true,
      coin: 0,
      unlockLevel: 1,
      minVipLevel: 0,
      sortOrder: idx + 1,
      isActive: true,
    });
  });

  EXPRESSION_EMOJIS.forEach((e, idx) => {
    docs.push({
      key: `expr_${idx + 1}_${e.name.toLowerCase().replace(/[^a-z0-9]+/g, "_")}`,
      character: e.char,
      name: e.name,
      category: "expression",
      image: "",
      animationType: "none",
      isFree: true,
      coin: 0,
      unlockLevel: 1,
      minVipLevel: 0,
      sortOrder: 100 + idx + 1,
      isActive: true,
    });
  });

  VIP_EMOJIS.forEach((e, idx) => {
    docs.push({
      key: `vip_${idx + 1}_${e.name.toLowerCase().replace(/[^a-z0-9]+/g, "_")}`,
      character: e.char,
      name: e.name,
      category: "vip",
      image: "",
      animationType: "none",
      isFree: true,
      coin: 0,
      unlockLevel: 1,
      minVipLevel: 5,
      sortOrder: 200 + idx + 1,
      isActive: true,
    });
  });

  return docs;
}

function detectAnimationType(file) {
  if (!file) return "none";
  const lower = `${file.originalname || ""} ${file.mimetype || ""}`.toLowerCase();
  if (lower.includes(".json") || lower.includes("application/json")) return "lottie";
  if (lower.includes(".gif") || lower.includes("image/gif")) return "gif";
  return "image";
}

function safeUnlinkEmoji(filePath) {
  if (!filePath) return;
  const normalized = path.normalize(String(filePath).replace(/^\/+/, ""));
  if (!normalized.startsWith(path.normalize("storage/app-assets/emojis"))) return;
  try {
    const abs = path.resolve(process.cwd(), normalized);
    if (fs.existsSync(abs) && fs.statSync(abs).isFile()) {
      fs.unlinkSync(abs);
    }
  } catch (_) {}
}

async function ensureEmojisSeeded() {
  const count = await Emoji.estimatedDocumentCount();
  if (count > 0) return 0;
  const docs = buildDefaultEmojis();
  const ops = docs.map((d) => ({
    updateOne: {
      filter: { key: d.key },
      update: { $setOnInsert: d },
      upsert: true,
    },
  }));
  const res = await Emoji.bulkWrite(ops, { ordered: false });
  return res.upsertedCount || 0;
}

function escapeEmojiRegex(str) {
  return String(str || "").replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

exports.index = async (req, res) => {
  try {
    await ensureEmojisSeeded();
    const includeInactive = String(req.query.includeInactive || "").toLowerCase() === "true";
    const statusParam = String(req.query.status || "").trim().toLowerCase();
    const isActiveParam = req.query.isActive;
    const category = String(req.query.category || "").trim().toLowerCase();
    const searchRaw = String(req.query.search ?? req.query.q ?? "").trim();

    const andConditions = [];
    if (statusParam === "inactive" || String(isActiveParam).toLowerCase() === "false") {
      andConditions.push({ isActive: false });
    } else if (statusParam === "active" || String(isActiveParam).toLowerCase() === "true") {
      andConditions.push({ isActive: { $ne: false } });
    } else if (statusParam !== "all" && !includeInactive) {
      andConditions.push({ isActive: { $ne: false } });
    }

    if (category && category !== "all") {
      andConditions.push({ category });
    }

    if (searchRaw) {
      const rx = new RegExp(escapeEmojiRegex(searchRaw), "i");
      andConditions.push({
        $or: [{ name: rx }, { key: rx }, { character: rx }, { category: rx }, { animationType: rx }],
      });
    }

    const filter = andConditions.length === 0 ? {} : andConditions.length === 1 ? andConditions[0] : { $and: andConditions };
    const [emojis, activeCount, inactiveCount] = await Promise.all([
      Emoji.find(filter).sort({ sortOrder: 1, createdAt: 1 }),
      Emoji.countDocuments({ isActive: { $ne: false } }),
      Emoji.countDocuments({ isActive: false }),
    ]);

    return res.status(200).json({
      status: true,
      message: "Emojis retrieved",
      total: (emojis || []).length,
      counts: {
        total: activeCount + inactiveCount,
        active: activeCount,
        inactive: inactiveCount,
      },
      emojis: emojis || [],
    });
  } catch (error) {
    console.error("emoji.index error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.store = async (req, res) => {
  try {
    const character = String(req.body.character || "").trim();
    const name = String(req.body.name || "").trim();
    const allowedCategories = ["game", "expression", "vip", "party"];
    const category = allowedCategories.includes(req.body.category) ? req.body.category : "expression";

    if (!character && !req.file) {
      return res.status(200).json({ status: false, message: "Provide an Emoji character or upload an image/GIF/Lottie" });
    }

    const imagePath = req.file ? String(req.file.path).replace(/\\/g, "/").replace(/^\/+/, "") : "";
    const animationType = req.file ? detectAnimationType(req.file) : "none";
    const isFree = req.body.isFree === undefined ? true : String(req.body.isFree) !== "false";
    const coin = isFree ? 0 : Math.max(0, parseInt(req.body.coin, 10) || 0);
    const unlockLevel = Math.max(1, parseInt(req.body.unlockLevel, 10) || 1);
    const minVipLevel = Math.max(0, parseInt(req.body.minVipLevel, 10) || (category === "vip" ? 5 : 0));
    const slug = (name || "emoji").toLowerCase().replace(/[^a-z0-9]+/g, "_");
    const key = `${category}_${slug}_${Date.now().toString(36)}`;

    const emoji = await Emoji.create({
      key,
      character,
      name: name || character || "Custom Emoji",
      category,
      image: imagePath,
      animationType,
      isFree,
      coin,
      unlockLevel,
      minVipLevel,
      sortOrder: parseInt(req.body.sortOrder, 10) || 0,
      isActive: req.body.isActive === undefined ? true : String(req.body.isActive) !== "false",
    });

    return res.status(200).json({
      status: true,
      message: "Emoji created successfully!",
      emoji,
    });
  } catch (error) {
    console.error("emoji.store error:", error);
    if (req.file) deleteFile(req.file);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.update = async (req, res) => {
  try {
    const id = req.params.id || req.query.emojiId || req.body?.emojiId;
    const emoji = await Emoji.findById(id);
    if (!emoji) {
      if (req.file) deleteFile(req.file);
      return res.status(200).json({ status: false, message: "Emoji not found" });
    }

    if (req.file) {
      safeUnlinkEmoji(emoji.image);
      emoji.image = String(req.file.path).replace(/\\/g, "/").replace(/^\/+/, "");
      emoji.animationType = detectAnimationType(req.file);
    } else if (String(req.body.clearImage || "") === "true") {
      safeUnlinkEmoji(emoji.image);
      emoji.image = "";
      emoji.animationType = "none";
    }

    if (req.body.character !== undefined) emoji.character = String(req.body.character).trim();
    if (req.body.name !== undefined) emoji.name = String(req.body.name).trim() || emoji.name;
    if (req.body.category !== undefined) {
      const allowedCategories = ["game", "expression", "vip", "party"];
      if (allowedCategories.includes(req.body.category)) emoji.category = req.body.category;
    }
    if (req.body.isFree !== undefined) {
      emoji.isFree = String(req.body.isFree) !== "false";
    }
    if (emoji.isFree) {
      emoji.coin = 0;
    } else if (req.body.coin !== undefined && req.body.coin !== "") {
      emoji.coin = Math.max(0, parseInt(req.body.coin, 10) || 0);
    }
    if (req.body.unlockLevel !== undefined && req.body.unlockLevel !== "") {
      emoji.unlockLevel = Math.max(1, parseInt(req.body.unlockLevel, 10) || 1);
    }
    if (req.body.minVipLevel !== undefined && req.body.minVipLevel !== "") {
      emoji.minVipLevel = Math.max(0, parseInt(req.body.minVipLevel, 10) || 0);
    }
    if (req.body.sortOrder !== undefined && req.body.sortOrder !== "") {
      emoji.sortOrder = parseInt(req.body.sortOrder, 10) || 0;
    }
    if (req.body.status !== undefined) {
      const s = String(req.body.status).trim().toLowerCase();
      if (s === "active") emoji.isActive = true;
      else if (s === "inactive") emoji.isActive = false;
    }
    if (req.body.isActive !== undefined) {
      emoji.isActive = String(req.body.isActive) !== "false";
    }

    await emoji.save();
    return res.status(200).json({ status: true, message: "Emoji updated successfully!", emoji });
  } catch (error) {
    console.error("emoji.update error:", error);
    if (req.file) deleteFile(req.file);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.updateStatus = async (req, res) => {
  try {
    const id = req.params.id || req.query.emojiId || req.body?.emojiId;
    const emoji = await Emoji.findById(id);
    if (!emoji) {
      return res.status(200).json({ status: false, message: "Emoji not found" });
    }
    const rawStatus = req.body?.status !== undefined ? String(req.body.status).trim().toLowerCase() : "";
    if (rawStatus === "active") emoji.isActive = true;
    else if (rawStatus === "inactive") emoji.isActive = false;
    else if (req.body?.isActive !== undefined) {
      emoji.isActive = req.body.isActive === true || String(req.body.isActive).toLowerCase() === "true";
    } else {
      emoji.isActive = !(emoji.isActive !== false);
    }
    await emoji.save();
    return res.status(200).json({
      status: true,
      message: emoji.isActive ? "Emoji activated!" : "Emoji set to inactive!",
      emoji,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.destroy = async (req, res) => {
  try {
    const id = req.params.id || req.query.emojiId;
    const emoji = await Emoji.findById(id);
    if (!emoji) {
      return res.status(200).json({ status: false, message: "Emoji not found" });
    }
    safeUnlinkEmoji(emoji.image);
    await emoji.deleteOne();
    return res.status(200).json({ status: true, message: "Emoji deleted successfully!" });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.seedDefaults = async (req, res) => {
  try {
    const docs = buildDefaultEmojis();
    const ops = docs.map((d) => ({
      updateOne: {
        filter: { key: d.key },
        update: { $setOnInsert: d },
        upsert: true,
      },
    }));
    const result = await Emoji.bulkWrite(ops, { ordered: false });
    const emojis = await Emoji.find().sort({ sortOrder: 1, createdAt: 1 });
    return res.status(200).json({
      status: true,
      message: "App emojis synced!",
      inserted: result.upsertedCount || 0,
      emojis,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
