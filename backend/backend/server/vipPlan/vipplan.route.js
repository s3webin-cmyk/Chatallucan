const express = require("express");
const router = express.Router();
const checkAccess = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");

const VipPlanController = require("./vipplan.controller");

// App API
router.get("/all", checkAccess(), VipPlanController.getPlans);

// Backend API
router.post("/create", AdminMiddleware, VipPlanController.createPlan);
router.patch("/update", AdminMiddleware, VipPlanController.updatePlan);
router.delete("/delete", AdminMiddleware, VipPlanController.deletePlan);

module.exports = router;
