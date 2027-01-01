const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const LikeController = require("./like.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//create Like
route.post("/", verifyUserOrSecretKey, LikeController.likePost);

//get gift [Backend]
route.get("/", checkAccessWithSecretKey(), LikeController.showPostLike);

module.exports = route;
