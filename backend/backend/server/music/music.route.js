const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });
const MusicController = require("./music.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.post("/upload", checkAccessWithSecretKey(), upload.fields([{ name: "audioFile", maxCount: 1 }]), MusicController.uploadMusic);
route.get("/list", checkAccessWithSecretKey(), MusicController.getMyMusic);
route.delete("/", checkAccessWithSecretKey(), MusicController.deleteMusic);

module.exports = route;
