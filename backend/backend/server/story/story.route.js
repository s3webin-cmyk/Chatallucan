const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });

const StoryController = require("./story.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

// Create Story
route.post("/", checkAccessWithSecretKey(), upload.fields([{ name: "image", maxCount: 1 }, { name: "video", maxCount: 1 }, { name: "audio", maxCount: 1 }]), StoryController.createStory);

// Get Stories
route.get("/", checkAccessWithSecretKey(), StoryController.getStories);

// View Story
route.post("/view", checkAccessWithSecretKey(), StoryController.viewStory);

// Delete Story
route.delete("/", checkAccessWithSecretKey(), StoryController.deleteStory);

module.exports = route;
