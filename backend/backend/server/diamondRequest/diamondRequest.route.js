const express = require("express");
const route = express.Router();
const controller = require("./diamondRequest.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// User endpoints
route.post("/create", verifyUserOrSecretKey, controller.createRequest);
route.post("/add", verifyUserOrSecretKey, controller.createRequest);
route.get("/userRequests", verifyUserOrSecretKey, controller.getUserRequests);
route.get("/my", verifyUserOrSecretKey, controller.getUserRequests);

// Admin endpoints (Super Admin JWT or Full-Access App Admin JWT; controller enforces role/access from JWT)
route.get("/adminRequests", verifyUserOrSecretKey, controller.getAdminRequests);
route.get("/list", verifyUserOrSecretKey, controller.getAdminRequests);
route.post("/list", verifyUserOrSecretKey, controller.getAdminRequests);
route.post("/approve", verifyUserOrSecretKey, controller.approveRequest);
route.patch("/approve", verifyUserOrSecretKey, controller.approveRequest);
route.post("/reject", verifyUserOrSecretKey, controller.rejectRequest);
route.patch("/reject", verifyUserOrSecretKey, controller.rejectRequest);

module.exports = route;
