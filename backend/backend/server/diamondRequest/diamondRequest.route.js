const express = require("express");
const route = express.Router();
const controller = require("./diamondRequest.controller");

// User endpoints
route.post("/create", controller.createRequest);
route.post("/add", controller.createRequest);
route.get("/userRequests", controller.getUserRequests);
route.get("/my", controller.getUserRequests);

// Admin endpoints
route.get("/adminRequests", controller.getAdminRequests);
route.get("/list", controller.getAdminRequests);
route.post("/list", controller.getAdminRequests);
route.post("/approve", controller.approveRequest);
route.patch("/approve", controller.approveRequest);
route.post("/reject", controller.rejectRequest);
route.patch("/reject", controller.rejectRequest);

module.exports = route;
