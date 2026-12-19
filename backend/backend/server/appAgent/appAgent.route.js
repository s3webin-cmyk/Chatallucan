const express = require("express");
const route = express.Router();

const AppAgentController = require("./appAgent.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

// Protect with secret key
route.use(checkAccessWithSecretKey());

// Verification & Status
route.get("/checkAgent", AppAgentController.checkAgentStatus);
route.get("/myUsers", AppAgentController.getMyUsers);
route.get("/monitor", AppAgentController.getLiveMonitoring);

// User Management (restricted to assigned users)
route.post("/user/update", AppAgentController.updateAssignedUser);
route.post("/user/assignFrame", AppAgentController.assignFrame);
route.post("/user/assignVip", AppAgentController.assignVipBadge);

module.exports = route;
