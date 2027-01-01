//Express
const express = require("express");
const route = express.Router(); // call route using express.route

//multer ( For Images )
const multer = require("multer");

// Create Storage Folder And Create Multer.js file and follow code..
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const { verifyUserOrSecretKey } = require("../../middleware/auth");

// Post Controller Path
const blockController = require("./block.controller");

//Create Post API
route.post("/", verifyUserOrSecretKey, blockController.blockUser);

//Get Post API
route.get("/", verifyUserOrSecretKey, blockController.showBlockUser);

module.exports = route;
