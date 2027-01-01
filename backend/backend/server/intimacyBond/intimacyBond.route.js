const express = require("express");
const route = express.Router();
const IntimacyBondController = require("./intimacyBond.controller");
const checkAccessWithSecretKey = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

route.post("/create", verifyUserOrSecretKey, IntimacyBondController.createBond);
route.get("/active", checkAccessWithSecretKey(), IntimacyBondController.getActiveBonds);

module.exports = route;
