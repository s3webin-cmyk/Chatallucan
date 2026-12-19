const express = require("express");
const route = express.Router();
const RoomPremiumController = require("./roomPremium.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.post("/subscribe", checkAccessWithSecretKey(), RoomPremiumController.subscribeRoomPremium);

module.exports = route;
