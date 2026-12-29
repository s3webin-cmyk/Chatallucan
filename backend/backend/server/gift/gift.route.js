const express = require("express");
const fs = require("fs");
const path = require("path");
const multer = require("multer");

const GiftController = require("./gift.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

const route = express.Router();

const giftStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    const targetDir = path.join("storage", "app-assets", "gifts");
    if (!fs.existsSync(targetDir)) {
      fs.mkdirSync(targetDir, { recursive: true });
    }
    cb(null, targetDir);
  },
  filename: (req, file, cb) => {
    const safeName = String(file.originalname || "gift").replace(/[^a-zA-Z0-9._-]/g, "_");
    cb(null, `${Date.now()}_${safeName}`);
  },
});

const upload = multer({
  storage: giftStorage,
  limits: { fileSize: 50 * 1024 * 1024 },
});

const uploadGiftFiles = upload.fields([
  { name: "image", maxCount: 10 },
  { name: "animation", maxCount: 1 },
]);

// Create gift
route.post("/", checkAccessWithSecretKey(), uploadGiftFiles, GiftController.store);

// Get all gifts (auto-seeds canonical app gifts when empty) & search
route.get("/", checkAccessWithSecretKey(), GiftController.index);
route.get("/search", checkAccessWithSecretKey(), GiftController.index);

// Seed / sync default app gifts explicitly
route.post("/seed", checkAccessWithSecretKey(), GiftController.seedGifts);
route.get("/seedGifts", checkAccessWithSecretKey(), GiftController.seedGifts);

// Toggle or set gift active/inactive status
route.patch("/status", checkAccessWithSecretKey(), GiftController.updateStatus);
route.patch("/:giftId/status", checkAccessWithSecretKey(), GiftController.updateStatus);

// Update gift
route.patch("/", checkAccessWithSecretKey(), uploadGiftFiles, GiftController.update);
route.patch("/:giftId", checkAccessWithSecretKey(), uploadGiftFiles, GiftController.update);

// Delete gift
route.delete("/", checkAccessWithSecretKey(), GiftController.destroy);
route.delete("/:giftId", checkAccessWithSecretKey(), GiftController.destroy);

module.exports = route;
