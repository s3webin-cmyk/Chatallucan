const fs = require("fs");
const path = require("path");
const crypto = require("crypto");
const AppAsset = require("./appAsset.model");
const config = require("../../config");
const { buildDefaultSeedDocs } = require("./appAsset.defaults");

function getBaseUrl() {
  const b = (config.baseURL || "https://api.chatallucan.com/").trim();
  return b.endsWith("/") ? b : `${b}/`;
}

function resolveAssetUrl(docOrPath) {
  if (!docOrPath) return "";
  if (typeof docOrPath === "string") {
    const raw = docOrPath.trim().replace(/\\/g, "/");
    if (!raw) return "";
    if (raw.startsWith("http://") || raw.startsWith("https://")) return raw;
    return getBaseUrl() + raw.replace(/^\/+/, "");
  }
  const explicit = (docOrPath.url || "").trim();
  if (explicit) {
    if (explicit.startsWith("http://") || explicit.startsWith("https://")) return explicit;
    return getBaseUrl() + explicit.replace(/^\/+/, "");
  }
  const fp = (docOrPath.filePath || "").trim().replace(/\\/g, "/");
  if (!fp) return "";
  if (fp.startsWith("http://") || fp.startsWith("https://")) return fp;
  return getBaseUrl() + fp.replace(/^\/+/, "");
}

function parseMeta(rawMeta) {
  if (!rawMeta) return {};
  if (typeof rawMeta === "object") return rawMeta;
  if (typeof rawMeta === "string") {
    try {
      const parsed = JSON.parse(rawMeta);
      return parsed && typeof parsed === "object" ? parsed : {};
    } catch (_) {
      return {};
    }
  }
  return {};
}

function parseLegacyPaths(raw) {
  if (!raw) return [];
  if (Array.isArray(raw)) return raw.map((s) => String(s).trim()).filter(Boolean);
  if (typeof raw === "string") {
    const t = raw.trim();
    if (!t) return [];
    if (t.startsWith("[")) {
      try {
        const arr = JSON.parse(t);
        if (Array.isArray(arr)) return arr.map((s) => String(s).trim()).filter(Boolean);
      } catch (_) {}
    }
    return t
      .split(",")
      .map((s) => s.trim())
      .filter(Boolean);
  }
  return [];
}

function safeUnlinkAppAsset(filePath) {
  if (!filePath) return;
  const normalized = path.normalize(String(filePath).replace(/^\/+/, ""));
  const allowedPrefix = path.normalize("storage/app-assets");
  if (!normalized.startsWith(allowedPrefix)) return;
  const abs = path.resolve(process.cwd(), normalized);
  try {
    if (fs.existsSync(abs) && fs.statSync(abs).isFile()) {
      fs.unlinkSync(abs);
    }
  } catch (err) {
    console.warn("safeUnlinkAppAsset failed:", err.message);
  }
}

function serializeAsset(doc) {
  const obj = doc.toObject ? doc.toObject() : { ...doc };
  const resolvedUrl = resolveAssetUrl(obj);
  const meta = obj.meta && typeof obj.meta === "object" ? { ...obj.meta } : {};
  if (meta.femaleFilePath && !meta.femaleUrl) {
    meta.femaleUrl = resolveAssetUrl(meta.femaleFilePath);
  }
  return {
    _id: obj._id,
    key: obj.key,
    legacyPaths: obj.legacyPaths || [],
    category: obj.category,
    name: obj.name,
    description: obj.description || "",
    filePath: obj.filePath || "",
    url: resolvedUrl,
    previewUrl: obj.previewUrl ? resolveAssetUrl(obj.previewUrl) : resolvedUrl,
    meta,
    sortOrder: obj.sortOrder || 0,
    isActive: obj.isActive !== false,
    updatedAt: obj.updatedAt,
  };
}

async function ensureSeeded() {
  const count = await AppAsset.estimatedDocumentCount();
  const docs = buildDefaultSeedDocs();
  if (docs.length === 0) return 0;

  if (count > 0) {
    const hasChatBubbles = await AppAsset.exists({ category: "chat_bubble" });
    if (hasChatBubbles) return 0;
    const bubbleDocs = docs.filter((d) => d.category === "chat_bubble");
    if (bubbleDocs.length === 0) return 0;
    const bubbleOps = bubbleDocs.map((d) => ({
      updateOne: { filter: { key: d.key }, update: { $setOnInsert: d }, upsert: true },
    }));
    const r = await AppAsset.bulkWrite(bubbleOps, { ordered: false });
    return r.upsertedCount || 0;
  }

  const ops = docs.map((d) => ({
    updateOne: {
      filter: { key: d.key },
      update: { $setOnInsert: d },
      upsert: true,
    },
  }));
  const result = await AppAsset.bulkWrite(ops, { ordered: false });
  return result.upsertedCount || 0;
}

exports.getManifest = async (req, res) => {
  try {
    await ensureSeeded();
    const docs = await AppAsset.find({ isActive: true }).sort({ category: 1, sortOrder: 1, createdAt: 1 });
    const items = docs.map(serializeAsset);

    const byKey = {};
    const frames = [];
    const vipLevels = [];
    const dressups = [];
    const skins = [];
    const pkChests = [];
    const pkRewards = [];
    const quickAvatars = [];
    const entrances = [];
    const icons3d = [];
    const uiGraphics = [];
    const lotties = [];
    const chatBubbles = [];

    let maxUpdatedMs = 0;
    for (const item of items) {
      if (item.updatedAt) {
        const ms = new Date(item.updatedAt).getTime();
        if (ms > maxUpdatedMs) maxUpdatedMs = ms;
      }
      if (item.url) {
        byKey[item.key] = item.url;
        for (const lp of item.legacyPaths || []) {
          if (lp) byKey[lp] = item.url;
        }
      }

      switch (item.category) {
        case "frame":
          frames.push(item);
          break;
        case "vip_badge":
          vipLevels.push(item);
          break;
        case "dressup":
          dressups.push(item);
          break;
        case "skin":
          skins.push(item);
          break;
        case "pk_chest":
          pkChests.push(item);
          break;
        case "pk_reward":
          pkRewards.push(item);
          break;
        case "quick_avatar":
          quickAvatars.push(item);
          break;
        case "entrance":
          entrances.push(item);
          break;
        case "icon3d":
          icons3d.push(item);
          break;
        case "ui_graphic":
          uiGraphics.push(item);
          break;
        case "lottie":
          lotties.push(item);
          break;
        case "chat_bubble":
          chatBubbles.push(item);
          break;
        default:
          break;
      }
    }

    const version = crypto
      .createHash("sha1")
      .update(`${items.length}:${maxUpdatedMs}`)
      .digest("hex")
      .slice(0, 12);

    return res.status(200).json({
      status: true,
      message: "Manifest retrieved",
      version,
      baseUrl: getBaseUrl(),
      total: items.length,
      byKey,
      frames,
      vipLevels,
      dressups,
      skins,
      pkChests,
      pkRewards,
      quickAvatars,
      entrances,
      icons3d,
      uiGraphics,
      lotties,
      chatBubbles,
    });
  } catch (error) {
    console.error("appAsset.getManifest error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

function escapeAssetRegex(str) {
  return String(str || "").replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

exports.index = async (req, res) => {
  try {
    await ensureSeeded();
    const { category, includeInactive } = req.query;
    const statusParam = String(req.query.status || "").trim().toLowerCase();
    const isActiveParam = req.query.isActive;
    const searchRaw = String(req.query.search ?? req.query.q ?? "").trim();
    const animatedOnly = String(req.query.animatedOnly || req.query.hasAnimation || "").toLowerCase() === "true";

    const andConditions = [];
    if (category && category !== "all") {
      andConditions.push({ category });
    }

    if (statusParam === "inactive" || String(isActiveParam).toLowerCase() === "false") {
      andConditions.push({ isActive: false });
    } else if (statusParam === "active" || String(isActiveParam).toLowerCase() === "true") {
      andConditions.push({ isActive: { $ne: false } });
    } else if (statusParam !== "all" && String(includeInactive || "").toLowerCase() !== "true") {
      andConditions.push({ isActive: { $ne: false } });
    }

    if (animatedOnly) {
      andConditions.push({
        $or: [
          { category: { $in: ["entrance", "lottie", "video"] } },
          { filePath: /\.(webp|gif|json|mp4|webm|mov)$/i },
          { url: /\.(webp|gif|json|mp4|webm|mov)(\?|$)/i },
        ],
      });
    }

    if (searchRaw) {
      const rx = new RegExp(escapeAssetRegex(searchRaw), "i");
      const orConds = [
        { name: rx },
        { key: rx },
        { description: rx },
        { category: rx },
        { filePath: rx },
        { "meta.subCategory": rx },
        { "meta.unlockType": rx },
      ];
      if (!Number.isNaN(Number(searchRaw))) {
        orConds.push({ "meta.price": Number(searchRaw) });
      }
      andConditions.push({ $or: orConds });
    }

    const filter = andConditions.length === 0 ? {} : andConditions.length === 1 ? andConditions[0] : { $and: andConditions };
    const [docs, activeCount, inactiveCount] = await Promise.all([
      AppAsset.find(filter).sort({ category: 1, sortOrder: 1, createdAt: -1 }),
      AppAsset.countDocuments({ isActive: { $ne: false } }),
      AppAsset.countDocuments({ isActive: false }),
    ]);

    const assets = docs.map(serializeAsset);
    return res.status(200).json({
      status: true,
      message: "Assets retrieved",
      total: assets.length,
      counts: {
        total: activeCount + inactiveCount,
        active: activeCount,
        inactive: inactiveCount,
      },
      assets,
    });
  } catch (error) {
    console.error("appAsset.index error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.store = async (req, res) => {
  try {
    const { category, name, description, sortOrder, isActive } = req.body;
    if (!category || !name) {
      if (req.file) safeUnlinkAppAsset(req.file.path);
      return res.status(200).json({ status: false, message: "Category and name are required" });
    }
    if (!req.file && !req.body.url) {
      return res.status(200).json({ status: false, message: "Asset file or URL is required" });
    }

    const rawKey = (req.body.key || `${category}_${name.toLowerCase().replace(/[^a-z0-9]+/g, "_")}_${Date.now().toString(36)}`).trim();
    const existing = await AppAsset.findOne({ key: rawKey });
    if (existing) {
      if (req.file) safeUnlinkAppAsset(req.file.path);
      return res.status(200).json({ status: false, message: `Asset with key '${rawKey}' already exists` });
    }

    const filePath = req.file ? req.file.path.replace(/\\/g, "/") : "";
    const meta = parseMeta(req.body.meta);
    if (req.body.isFree !== undefined) meta.isFree = req.body.isFree === true || String(req.body.isFree) === "true";
    if (req.body.unlockType !== undefined && req.body.unlockType !== "") meta.unlockType = String(req.body.unlockType).trim();
    if (req.body.currency !== undefined && req.body.currency !== "") meta.currency = String(req.body.currency).trim();
    if (meta.isFree === true) {
      meta.price = 0;
    } else if (req.body.price !== undefined && req.body.price !== "") {
      meta.price = Math.max(0, Number(req.body.price) || 0);
    }
    if (req.body.minLevel !== undefined && req.body.minLevel !== "") {
      meta.minLevel = Math.max(1, Number(req.body.minLevel) || 1);
      meta.unlockLevel = meta.minLevel;
    }
    if (req.body.vipRequirement !== undefined && req.body.vipRequirement !== "") {
      meta.vipRequirement = Math.max(0, Number(req.body.vipRequirement) || 0);
    }
    if (req.body.inBackpack !== undefined) {
      meta.inBackpack = req.body.inBackpack === true || String(req.body.inBackpack) !== "false";
    }
    if (req.body.subCategory) meta.subCategory = String(req.body.subCategory).trim();
    if (req.body.primaryColor) meta.primaryColor = String(req.body.primaryColor).trim();
    if (req.body.secondaryColor) meta.secondaryColor = String(req.body.secondaryColor).trim();
    if (req.body.unlockHint !== undefined) meta.unlockHint = String(req.body.unlockHint).trim();

    const asset = await AppAsset.create({
      key: rawKey,
      legacyPaths: parseLegacyPaths(req.body.legacyPaths),
      category,
      name: name.trim(),
      description: (description || "").trim(),
      filePath,
      url: (req.body.url || "").trim(),
      meta,
      sortOrder: Number(sortOrder) || 0,
      isActive: isActive === undefined ? true : isActive === true || isActive === "true",
    });

    return res.status(200).json({
      status: true,
      message: "Asset created successfully",
      asset: serializeAsset(asset),
    });
  } catch (error) {
    console.error("appAsset.store error:", error);
    if (req.file) safeUnlinkAppAsset(req.file.path);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.update = async (req, res) => {
  try {
    const { id } = req.params;
    const asset = await AppAsset.findById(id);
    if (!asset) {
      if (req.file) safeUnlinkAppAsset(req.file.path);
      return res.status(200).json({ status: false, message: "Asset not found" });
    }

    if (req.body.name !== undefined) asset.name = String(req.body.name).trim();
    if (req.body.description !== undefined) asset.description = String(req.body.description).trim();
    if (req.body.category !== undefined) asset.category = String(req.body.category).trim();
    if (req.body.sortOrder !== undefined) asset.sortOrder = Number(req.body.sortOrder) || 0;
    if (req.body.status !== undefined) {
      const s = String(req.body.status).trim().toLowerCase();
      if (s === "active") asset.isActive = true;
      else if (s === "inactive") asset.isActive = false;
    }
    if (req.body.isActive !== undefined) {
      asset.isActive = req.body.isActive === true || req.body.isActive === "true";
    }
    if (req.body.legacyPaths !== undefined) {
      asset.legacyPaths = parseLegacyPaths(req.body.legacyPaths);
    }

    const nextMeta = { ...(asset.meta || {}), ...parseMeta(req.body.meta) };
    if (req.body.isFree !== undefined) nextMeta.isFree = req.body.isFree === true || String(req.body.isFree) === "true";
    if (req.body.unlockType !== undefined && req.body.unlockType !== "") nextMeta.unlockType = String(req.body.unlockType).trim();
    if (req.body.currency !== undefined && req.body.currency !== "") nextMeta.currency = String(req.body.currency).trim();
    if (nextMeta.isFree === true) {
      nextMeta.price = 0;
    } else if (req.body.price !== undefined && req.body.price !== "") {
      nextMeta.price = Math.max(0, Number(req.body.price) || 0);
    }
    if (req.body.minLevel !== undefined && req.body.minLevel !== "") {
      nextMeta.minLevel = Math.max(1, Number(req.body.minLevel) || 1);
      nextMeta.unlockLevel = nextMeta.minLevel;
    }
    if (req.body.vipRequirement !== undefined && req.body.vipRequirement !== "") {
      nextMeta.vipRequirement = Math.max(0, Number(req.body.vipRequirement) || 0);
    }
    if (req.body.inBackpack !== undefined) {
      nextMeta.inBackpack = req.body.inBackpack === true || String(req.body.inBackpack) !== "false";
    }
    if (req.body.subCategory !== undefined) nextMeta.subCategory = String(req.body.subCategory).trim();
    if (req.body.primaryColor !== undefined) nextMeta.primaryColor = String(req.body.primaryColor).trim();
    if (req.body.secondaryColor !== undefined) nextMeta.secondaryColor = String(req.body.secondaryColor).trim();
    if (req.body.unlockHint !== undefined) nextMeta.unlockHint = String(req.body.unlockHint).trim();
    asset.meta = nextMeta;
    asset.markModified("meta");

    if (req.file) {
      const oldPath = asset.filePath;
      asset.filePath = req.file.path.replace(/\\/g, "/");
      asset.url = "";
      if (oldPath && oldPath !== asset.filePath) {
        safeUnlinkAppAsset(oldPath);
      }
    } else if (req.body.url !== undefined) {
      asset.url = String(req.body.url).trim();
    }

    await asset.save();
    return res.status(200).json({
      status: true,
      message: "Asset updated successfully",
      asset: serializeAsset(asset),
    });
  } catch (error) {
    console.error("appAsset.update error:", error);
    if (req.file) safeUnlinkAppAsset(req.file.path);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.updateStatus = async (req, res) => {
  try {
    const id = req.params.id || req.query.id || req.body?.id;
    const asset = await AppAsset.findById(id);
    if (!asset) {
      return res.status(200).json({ status: false, message: "Asset not found" });
    }
    const rawStatus = req.body?.status !== undefined ? String(req.body.status).trim().toLowerCase() : "";
    if (rawStatus === "active") asset.isActive = true;
    else if (rawStatus === "inactive") asset.isActive = false;
    else if (req.body?.isActive !== undefined) {
      asset.isActive = req.body.isActive === true || String(req.body.isActive).toLowerCase() === "true";
    } else {
      asset.isActive = !(asset.isActive !== false);
    }
    await asset.save();
    return res.status(200).json({
      status: true,
      message: asset.isActive ? "Asset activated" : "Asset deactivated",
      asset: serializeAsset(asset),
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.destroy = async (req, res) => {
  try {
    const { id } = req.params;
    const asset = await AppAsset.findById(id);
    if (!asset) {
      return res.status(200).json({ status: false, message: "Asset not found" });
    }
    if (asset.filePath) {
      safeUnlinkAppAsset(asset.filePath);
    }
    await asset.deleteOne();
    return res.status(200).json({
      status: true,
      message: "Asset deleted successfully",
    });
  } catch (error) {
    console.error("appAsset.destroy error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.seedDefaults = async (req, res) => {
  try {
    const docs = buildDefaultSeedDocs();
    const force = req.query.force === "true" || req.body?.force === true;
    const ops = docs.map((d) => ({
      updateOne: {
        filter: { key: d.key },
        update: force ? { $set: d } : { $setOnInsert: d },
        upsert: true,
      },
    }));
    const result = await AppAsset.bulkWrite(ops, { ordered: false });
    return res.status(200).json({
      status: true,
      message: "Default assets seeded",
      totalDefined: docs.length,
      inserted: result.upsertedCount || 0,
      modified: result.modifiedCount || 0,
    });
  } catch (error) {
    console.error("appAsset.seedDefaults error:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.ensureSeeded = ensureSeeded;
exports.serializeAsset = serializeAsset;
exports.resolveAssetUrl = resolveAssetUrl;
