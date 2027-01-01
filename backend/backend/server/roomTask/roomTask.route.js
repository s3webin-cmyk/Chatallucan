const express = require("express");
const route = express.Router();
const RoomTaskController = require("./roomTask.controller");
const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

route.get("/daily", checkAccessWithSecretKey(), RoomTaskController.getDailyTasks);
route.post("/update", verifyUserOrSecretKey, RoomTaskController.updateTaskProgress);
route.get("/admin/all", AdminMiddleware, RoomTaskController.adminGetAllTasks);

module.exports = route;
