const express = require("express");
const router = express.Router();
const YouTubeController = require("./youtube.controller");

router.get("/search", YouTubeController.searchYouTube);

module.exports = router;
