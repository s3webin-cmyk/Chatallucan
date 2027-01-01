const express = require("express");
const router = express.Router();

const AdminMiddleware = require("../middleware/admin.middleware");
const { requireAdminRole } = require("../../middleware/auth");
const CoinSellController = require("./coinSell.controller");

// Agent: Create coin sell request
router.post("/request", AdminMiddleware, requireAdminRole(0, 1, 2), CoinSellController.createRequest);

// Agent: Get own requests
router.get("/agent/requests", AdminMiddleware, requireAdminRole(0, 1, 2), CoinSellController.getAgentRequests);

// Superadmin: Get all requests
router.get("/admin/requests", AdminMiddleware, requireAdminRole(0), CoinSellController.getAdminRequests);

// Superadmin: Approve/Decline request
router.put("/approve", AdminMiddleware, requireAdminRole(0), CoinSellController.approveRequest);

module.exports = router;
