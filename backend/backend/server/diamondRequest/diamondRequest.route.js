const express = require("express");
const route = express.Router();
const controller = require("./diamondRequest.controller");
const { verifyUserOrSecretKey, verifyAdminOrSecretKey } = require("../../middleware/auth");

// User endpoints
route.post("/create", verifyUserOrSecretKey, controller.createRequest);
route.post("/add", verifyUserOrSecretKey, controller.createRequest);
route.get("/userRequests", verifyUserOrSecretKey, controller.getUserRequests);
route.get("/my", verifyUserOrSecretKey, controller.getUserRequests);

// Admin endpoints (Super Admin JWT or Full-Access App Admin via secretKey + adminId)
route.get("/adminRequests", verifyAdminOrSecretKey, controller.getAdminRequests);
route.get("/list", verifyAdminOrSecretKey, controller.getAdminRequests);
route.post("/list", verifyAdminOrSecretKey, controller.getAdminRequests);
route.post("/approve", verifyAdminOrSecretKey, controller.approveRequest);
route.patch("/approve", verifyAdminOrSecretKey, controller.approveRequest);
route.post("/reject", verifyAdminOrSecretKey, controller.rejectRequest);
route.patch("/reject", verifyAdminOrSecretKey, controller.rejectRequest);

module.exports = route;
