//Express
const express = require("express");
const route = express.Router();

//multer ( For Images )
const multer = require("multer");

// Create Storage Folder And Create Multer.js file and follow code..
const storage = require("../../util/multer");
const upload = multer({ storage });

const commentController = require("./comment.controller");
const checkAccessWithSecretKey = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//Create Post API
route.post("/", verifyUserOrSecretKey, commentController.comment);

//Get Post API
route.get("/", checkAccessWithSecretKey(), commentController.showComment);

module.exports = route;
