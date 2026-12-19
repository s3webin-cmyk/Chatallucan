const express = require("express");
const route = express.Router();
const RoomTaskController = require("./roomTask.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

route.get("/daily", checkAccessWithSecretKey(), RoomTaskController.getDailyTasks);
route.post("/update", checkAccessWithSecretKey(), RoomTaskController.updateTaskProgress);
route.get("/admin/all", checkAccessWithSecretKey(), RoomTaskController.adminGetAllTasks);

module.exports = route;
