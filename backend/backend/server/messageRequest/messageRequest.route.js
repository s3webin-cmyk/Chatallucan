const router = require("express").Router();
const ctrl = require("./messageRequest.controller");
const { verifyToken } = require("../../middleware/auth");
const { verifyAdmin } = require("../../middleware/auth");
const { verifyApproval } = require("../../middleware/approval");

// User routes
router.post("/send", verifyToken, verifyApproval, ctrl.sendRequest);
router.get("/incoming", verifyToken, ctrl.getIncoming);
router.get("/outgoing", verifyToken, ctrl.getOutgoing);
router.put("/respond/:requestId", verifyToken, ctrl.respondToRequest);
router.get("/status/:receiverId", verifyToken, ctrl.checkStatus);

// Admin routes
router.get("/admin/all", verifyAdmin, ctrl.adminGetAll);
router.delete("/admin/:id", verifyAdmin, ctrl.adminDelete);

module.exports = router;
