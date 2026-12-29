const express = require("express");
const fs = require("fs");
const path = require("path");
const multer = require("multer");
const checkAccessWithSecretKey = require("../../checkAccess");
const AppAssetController = require("./appAsset.controller");

const route = express.Router();

const CATEGORY_DIR_MAP = {
  frame: "frames",
  vip_badge: "badges",
  vip_preview: "vip",
  dressup: "dressups",
  skin: "skins",
  pk_chest: "pk",
  pk_reward: "pk",
  entrance: "entrances",
  quick_avatar: "avatars",
  icon3d: "icons3d",
  ui_graphic: "ui",
  lottie: "lottie",
  banner: "banners",
  video: "videos",
  gift: "gifts",
};

const assetStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    const rawCat = String((req.body && req.body.category) || "misc").trim().toLowerCase();
    const subDir = CATEGORY_DIR_MAP[rawCat] || "misc";
    const targetDir = path.join("storage", "app-assets", subDir);
    if (!fs.existsSync(targetDir)) {
      fs.mkdirSync(targetDir, { recursive: true });
    }
    cb(null, targetDir);
  },
  filename: (req, file, cb) => {
    const safeName = String(file.originalname || "asset").replace(/[^a-zA-Z0-9._-]/g, "_");
    cb(null, `${Date.now()}_${safeName}`);
  },
});

const upload = multer({
  storage: assetStorage,
  limits: { fileSize: 50 * 1024 * 1024 },
});

// App manifest (cached remote catalog + legacy key resolution)
route.get("/manifest", checkAccessWithSecretKey(), AppAssetController.getManifest);

// Admin CRUD & seeding
route.get("/", checkAccessWithSecretKey(), AppAssetController.index);
route.get("/search", checkAccessWithSecretKey(), AppAssetController.index);
route.post("/", checkAccessWithSecretKey(), upload.single("file"), AppAssetController.store);
route.post("/seed", checkAccessWithSecretKey(), AppAssetController.seedDefaults);
route.patch("/:id/status", checkAccessWithSecretKey(), AppAssetController.updateStatus);
route.patch("/:id", checkAccessWithSecretKey(), upload.single("file"), AppAssetController.update);
route.delete("/:id", checkAccessWithSecretKey(), AppAssetController.destroy);

module.exports = route;
