const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });
const MusicController = require("./music.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

route.post("/upload", verifyUserOrSecretKey, upload.fields([{ name: "audioFile", maxCount: 1 }]), MusicController.uploadMusic);
route.get("/list", verifyUserOrSecretKey, MusicController.getMyMusic);
route.delete("/", verifyUserOrSecretKey, MusicController.deleteMusic);

module.exports = route;
