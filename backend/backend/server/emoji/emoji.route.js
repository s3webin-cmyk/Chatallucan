const express = require("express");
const fs = require("fs");
const path = require("path");
const multer = require("multer");
const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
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
route.post("/seed", AdminMiddleware, EmojiController.seedDefaults);
route.get("/seed", AdminMiddleware, EmojiController.seedDefaults);
route.post("/", AdminMiddleware, upload.single("image"), EmojiController.store);
route.patch("/status", AdminMiddleware, EmojiController.updateStatus);
route.patch("/:id/status", AdminMiddleware, EmojiController.updateStatus);
route.patch("/", AdminMiddleware, upload.single("image"), EmojiController.update);
route.patch("/:id", AdminMiddleware, upload.single("image"), EmojiController.update);
route.delete("/", AdminMiddleware, EmojiController.destroy);
route.delete("/:id", AdminMiddleware, EmojiController.destroy);

module.exports = route;
