const express = require("express");
const route = express.Router();

const { verifyUserOrSecretKey } = require("../../middleware/auth");

const ChatTopicController = require("./chatTopic.controller");

//create chat topic
route.post("/createRoom", verifyUserOrSecretKey, ChatTopicController.store);

//get Thumb List of chat
route.get("/chatList", verifyUserOrSecretKey, ChatTopicController.getChatThumbList);

module.exports = route;
