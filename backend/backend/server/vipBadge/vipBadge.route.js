const express = require("express");
const route = express.length ? express.Router() : express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const vipBadgeController = require("./vipBadge.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.get("/", checkAccessWithSecretKey(), vipBadgeController.index);
route.post("/create", checkAccessWithSecretKey(), upload.single("image"), vipBadgeController.store);
route.delete("/delete", checkAccessWithSecretKey(), vipBadgeController.destroy);

module.exports = route;
