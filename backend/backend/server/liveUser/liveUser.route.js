const express = require("express");
const router = express.Router();

const LiveUserController = require("./liveUser.controller");

const checkAccessWithSecretKey = require("../../checkAccess");

const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

//live the host
router.post(
  "/",
  checkAccessWithSecretKey(),
  upload.single("coverImage"),
  LiveUserController.userIsLive
);

//get live host list
router.get(
  "/liveHostList",
  checkAccessWithSecretKey(),
  LiveUserController.getLiveUserList
);

//get after live history
router.get(
  "/afterLiveHistory",
  checkAccessWithSecretKey(),
  LiveUserController.afterLiveHistory
);

// get Live Monitoring for Admin
router.get(
  "/admin/live",
  checkAccessWithSecretKey(),
  LiveUserController.getLiveMonitoring
);

// Close Live Session
router.route("/closeLive")
  .get(checkAccessWithSecretKey(), LiveUserController.closeLive)
  .post(checkAccessWithSecretKey(), LiveUserController.closeLive);

// Admin Room Management
router.post("/adminUpdateRoom", checkAccessWithSecretKey(), LiveUserController.adminUpdateRoomDetails);
router.post("/adminCloseRoom", checkAccessWithSecretKey(), LiveUserController.adminCloseRoom);

// Claim 1-hour Streaming Reward
router.get("/claimReward", checkAccessWithSecretKey(), LiveUserController.claimReward);

// Update Room Settings (Lock, Announcement, Theme, Skin)
router.post("/updateRoomSettings", checkAccessWithSecretKey(), LiveUserController.updateRoomSettings);

// Submit Feedback (Placeholder for room feedback)
router.post("/feedback", checkAccessWithSecretKey(), LiveUserController.submitFeedback);

// Upload Video for Video Room
router.post(
  "/uploadVideo",
  checkAccessWithSecretKey(),
  upload.single("videoFile"),
  LiveUserController.uploadVideo
);

// Upload Room Skin
router.post(
  "/uploadSkin",
  checkAccessWithSecretKey(),
  upload.single("skinImage"),
  LiveUserController.uploadSkin
);

// Delete Room Skin
router.post(
  "/deleteSkin",
  checkAccessWithSecretKey(),
  LiveUserController.deleteSkin
);

// Get Live Room Status / Data
router.get("/getLiveRoom", checkAccessWithSecretKey(), LiveUserController.getLiveRoom);

// Get Room Profile
router.get("/roomProfile", checkAccessWithSecretKey(), LiveUserController.getRoomProfile);

// Check Room Entry Permission & Paid Room Entry & Owner-Only Unkick
router.get("/checkRoomEntry", checkAccessWithSecretKey(), LiveUserController.checkRoomEntry);
router.post("/payRoomEntry", checkAccessWithSecretKey(), LiveUserController.payRoomEntry);
router.post("/removeKickedUser", checkAccessWithSecretKey(), LiveUserController.removeKickedUser);

// Find active live room where a user is host, on stage, or visiting
router.get("/findUserRoom", checkAccessWithSecretKey(), LiveUserController.findUserRoom);

// Assign or Remove Room Admin & List Admin Rooms
router.post("/assignRoomAdmin", checkAccessWithSecretKey(), LiveUserController.assignRoomAdmin);
router.get("/getRoomAdmins", checkAccessWithSecretKey(), LiveUserController.getRoomAdmins);
router.get("/myAdminRooms", checkAccessWithSecretKey(), LiveUserController.getMyAdminRooms);

// Gift PK Battle Routes
router.post("/startGiftPK", checkAccessWithSecretKey(), LiveUserController.startGiftPK);
router.post("/supportGiftPK", checkAccessWithSecretKey(), LiveUserController.supportGiftPK);
router.post("/endGiftPK", checkAccessWithSecretKey(), LiveUserController.endGiftPK);

// Room Fan Exp & Tasks
router.post("/addRoomExp", checkAccessWithSecretKey(), LiveUserController.addRoomExp);
router.get("/getRoomTasks", checkAccessWithSecretKey(), LiveUserController.getRoomTasks);

module.exports = router;
