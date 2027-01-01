const express = require("express");
const route = express.length ? express.Router() : express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const vipBadgeController = require("./vipBadge.controller");
const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");

route.get("/", checkAccessWithSecretKey(), vipBadgeController.index);
route.post("/create", AdminMiddleware, upload.single("image"), vipBadgeController.store);
route.delete("/delete", AdminMiddleware, vipBadgeController.destroy);

module.exports = route;
