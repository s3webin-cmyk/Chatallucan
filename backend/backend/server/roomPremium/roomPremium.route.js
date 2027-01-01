const express = require("express");
const route = express.Router();
const RoomPremiumController = require("./roomPremium.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

route.get("/status", verifyUserOrSecretKey, RoomPremiumController.getRoomPremiumStatus);
route.post("/subscribe", verifyUserOrSecretKey, RoomPremiumController.subscribeRoomPremium);

module.exports = route;
