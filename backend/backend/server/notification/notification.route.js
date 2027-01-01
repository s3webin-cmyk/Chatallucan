const express = require("express");
const route = express.Router();

const notificationGiftController = require("./notification.controller");

const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

route.patch("/updateFCM", verifyUserOrSecretKey, notificationGiftController.updateFCM);

route.patch("/markRead", verifyUserOrSecretKey, notificationGiftController.markRead);

route.get("/", verifyUserOrSecretKey, notificationGiftController.viewUserNotification);

route.delete("/", verifyUserOrSecretKey, notificationGiftController.clearAll);

route.post("/", AdminMiddleware, upload.single("image"), notificationGiftController.sendNotification);

module.exports = route;
