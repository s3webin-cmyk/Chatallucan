const express = require("express");
const route = express.Router();
const IntimacyBondController = require("./intimacyBond.controller");

route.post("/create", IntimacyBondController.createBond);
route.get("/active", IntimacyBondController.getActiveBonds);

module.exports = route;
