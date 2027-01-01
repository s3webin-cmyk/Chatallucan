//Express
const express = require("express");

const route = express.Router();

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { requireAdminRole } = require("../../middleware/auth");

const SettingController = require("./setting.controller");

//store setting
//route.post("/", checkAccessWithSecretKey(), SettingController.store);

//get setting
route.get("/", checkAccessWithSecretKey(), SettingController.index);

//update setting
route.patch("/", AdminMiddleware, requireAdminRole(0), SettingController.update);

//handle setting switch
route.put("/", AdminMiddleware, requireAdminRole(0), SettingController.handleSwitch);

module.exports = route;
