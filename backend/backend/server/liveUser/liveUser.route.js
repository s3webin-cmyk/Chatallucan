const express = require("express");
const router = express.Router();

const LiveUserController = require("./liveUser.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

//live the host
router.post(
  "/",
  verifyUserOrSecretKey,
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
  AdminMiddleware,
  LiveUserController.getLiveMonitoring
);

// Close Live Session
router.route("/closeLive")
  .get(verifyUserOrSecretKey, LiveUserController.closeLive)
  .post(verifyUserOrSecretKey, LiveUserController.closeLive);

// Admin Room Management
router.post("/adminUpdateRoom", AdminMiddleware, LiveUserController.adminUpdateRoomDetails);
router.post("/adminCloseRoom", AdminMiddleware, LiveUserController.adminCloseRoom);

// Claim 1-hour Streaming Reward
router.get("/claimReward", verifyUserOrSecretKey, LiveUserController.claimReward);

// Update Room Settings (Lock, Announcement, Theme, Skin)
router.post("/updateRoomSettings", verifyUserOrSecretKey, LiveUserController.updateRoomSettings);

// Submit Feedback (Placeholder for room feedback)
router.post("/feedback", verifyUserOrSecretKey, LiveUserController.submitFeedback);

// Upload Video for Video Room
router.post(
  "/uploadVideo",
  verifyUserOrSecretKey,
  upload.single("videoFile"),
  LiveUserController.uploadVideo
);

// Upload Room Skin
router.post(
  "/uploadSkin",
  verifyUserOrSecretKey,
  upload.single("skinImage"),
  LiveUserController.uploadSkin
);

// Delete Room Skin
router.post(
  "/deleteSkin",
  verifyUserOrSecretKey,
  LiveUserController.deleteSkin
);

// Get Live Room Status / Data
router.get("/getLiveRoom", verifyUserOrSecretKey, LiveUserController.getLiveRoom);

// Get Room Profile
router.get("/roomProfile", verifyUserOrSecretKey, LiveUserController.getRoomProfile);

// Check Room Entry Permission & Paid Room Entry & Owner-Only Unkick
router.get("/checkRoomEntry", verifyUserOrSecretKey, LiveUserController.checkRoomEntry);
router.post("/payRoomEntry", verifyUserOrSecretKey, LiveUserController.payRoomEntry);
router.post("/removeKickedUser", verifyUserOrSecretKey, LiveUserController.removeKickedUser);

// Find active live room where a user is host, on stage, or visiting
router.get("/findUserRoom", verifyUserOrSecretKey, LiveUserController.findUserRoom);

// Assign or Remove Room Admin & List Admin Rooms
router.post("/assignRoomAdmin", verifyUserOrSecretKey, LiveUserController.assignRoomAdmin);
router.get("/getRoomAdmins", verifyUserOrSecretKey, LiveUserController.getRoomAdmins);
router.get("/myAdminRooms", verifyUserOrSecretKey, LiveUserController.getMyAdminRooms);

// Gift PK Battle Routes
router.post("/startGiftPK", verifyUserOrSecretKey, LiveUserController.startGiftPK);
router.post("/supportGiftPK", verifyUserOrSecretKey, LiveUserController.supportGiftPK);
router.post("/endGiftPK", verifyUserOrSecretKey, LiveUserController.endGiftPK);

// Room Fan Exp & Tasks
router.post("/addRoomExp", verifyUserOrSecretKey, LiveUserController.addRoomExp);
router.get("/getRoomTasks", checkAccessWithSecretKey(), LiveUserController.getRoomTasks);

module.exports = router;
