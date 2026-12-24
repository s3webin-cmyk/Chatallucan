const express = require("express");
const route = express.Router();
const RoomPremiumController = require("./roomPremium.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.get("/status", checkAccessWithSecretKey(), RoomPremiumController.getRoomPremiumStatus);
route.post("/subscribe", checkAccessWithSecretKey(), RoomPremiumController.subscribeRoomPremium);

module.exports = route;
