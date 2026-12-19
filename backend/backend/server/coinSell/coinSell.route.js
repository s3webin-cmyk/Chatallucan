const express = require("express");
const router = express.Router();

const AdminMiddleware = require("../middleware/admin.middleware");
const CoinSellController = require("./coinSell.controller");

// Agent: Create coin sell request
router.post("/request", AdminMiddleware, CoinSellController.createRequest);

// Agent: Get own requests
router.get("/agent/requests", AdminMiddleware, CoinSellController.getAgentRequests);

// Superadmin: Get all requests
router.get("/admin/requests", AdminMiddleware, CoinSellController.getAdminRequests);

// Superadmin: Approve/Decline request
router.put("/approve", AdminMiddleware, CoinSellController.approveRequest);

module.exports = router;
