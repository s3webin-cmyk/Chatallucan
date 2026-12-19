const express = require("express");
const route = express.Router();
const RoomBackpackController = require("./roomBackpack.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.get("/inventory", checkAccessWithSecretKey(), RoomBackpackController.getInventory);

module.exports = route;
