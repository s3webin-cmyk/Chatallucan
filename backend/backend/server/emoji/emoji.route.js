const express = require("express");
const fs = require("fs");
const path = require("path");
const multer = require("multer");
const checkAccessWithSecretKey = require("../../checkAccess");
const EmojiController = require("./emoji.controller");

const route = express.Router();

const emojiStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    const targetDir = path.join("storage", "app-assets", "emojis");
    if (!fs.existsSync(targetDir)) {
      fs.mkdirSync(targetDir, { recursive: true });
    }
    cb(null, targetDir);
  },
  filename: (req, file, cb) => {
    const safeName = String(file.originalname || "emoji").replace(/[^a-zA-Z0-9._-]/g, "_");
    cb(null, `${Date.now()}_${safeName}`);
  },
});

const upload = multer({
  storage: emojiStorage,
  limits: { fileSize: 20 * 1024 * 1024 },
});

route.get("/", checkAccessWithSecretKey(), EmojiController.index);
route.get("/search", checkAccessWithSecretKey(), EmojiController.index);
route.post("/seed", checkAccessWithSecretKey(), EmojiController.seedDefaults);
route.get("/seed", checkAccessWithSecretKey(), EmojiController.seedDefaults);
route.post("/", checkAccessWithSecretKey(), upload.single("image"), EmojiController.store);
route.patch("/status", checkAccessWithSecretKey(), EmojiController.updateStatus);
route.patch("/:id/status", checkAccessWithSecretKey(), EmojiController.updateStatus);
route.patch("/", checkAccessWithSecretKey(), upload.single("image"), EmojiController.update);
route.patch("/:id", checkAccessWithSecretKey(), upload.single("image"), EmojiController.update);
route.delete("/", checkAccessWithSecretKey(), EmojiController.destroy);
route.delete("/:id", checkAccessWithSecretKey(), EmojiController.destroy);

module.exports = route;
