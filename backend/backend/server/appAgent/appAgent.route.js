const express = require("express");
const route = express.Router();

const AppAgentController = require("./appAgent.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// Strictly require valid JWT by default (legacy secretKey fallback only when STRICT_CLIENT_AUTH === "false")
route.use(verifyUserOrSecretKey);

// Verification & Status
route.get("/checkAgent", AppAgentController.checkAgentStatus);
route.get("/users", AppAgentController.searchUsersForTransfer);
route.get("/transfers", AppAgentController.getTransferHistory);
route.get("/myUsers", AppAgentController.getMyUsers);
route.get("/monitor", AppAgentController.getLiveMonitoring);

// Transfer Diamonds & Owned Rewards (from Agent's own balance)
route.post("/transfer", AppAgentController.transferToUser);

// Restricted legacy endpoints (locked on backend)
route.post("/user/update", AppAgentController.updateAssignedUser);
route.post("/user/assignFrame", AppAgentController.assignFrame);
route.post("/user/assignVip", AppAgentController.assignVipBadge);

module.exports = route;
