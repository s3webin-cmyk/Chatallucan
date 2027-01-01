const express = require("express");
const router = express.Router();
const YouTubeController = require("./youtube.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

const RATE_WINDOW_MS = 60 * 1000;
const RATE_MAX_REQUESTS = 20;
const youtubeRateBuckets = new Map();

function youtubeRateLimit(req, res, next) {
  const clientId = String(req.ip || (req.headers && req.headers["x-forwarded-for"]) || "global").split(",")[0].trim();
  const now = Date.now();
  let bucket = youtubeRateBuckets.get(clientId);
  if (!bucket || now - bucket.windowStart >= RATE_WINDOW_MS) {
    bucket = { windowStart: now, count: 0 };
  }
  bucket.count += 1;
  youtubeRateBuckets.set(clientId, bucket);
  if (youtubeRateBuckets.size > 5000) {
    for (const [k, v] of youtubeRateBuckets.entries()) {
      if (now - v.windowStart >= RATE_WINDOW_MS) youtubeRateBuckets.delete(k);
    }
  }
  if (bucket.count > RATE_MAX_REQUESTS) {
    return res.status(429).json({
      status: false,
      message: "Too many YouTube search requests. Please try again later.",
    });
  }
  next();
}

router.get("/search", checkAccessWithSecretKey(), youtubeRateLimit, YouTubeController.searchYouTube);

module.exports = router;
