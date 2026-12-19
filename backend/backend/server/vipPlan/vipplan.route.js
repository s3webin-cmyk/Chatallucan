const express = require("express");
const router = express.Router();
const checkAccess = require("../../checkAccess");

const VipPlanController = require("./vipplan.controller");

// App API
router.get("/all", checkAccess(), VipPlanController.getPlans);

// Backend API
router.post("/create", checkAccess(), VipPlanController.createPlan);
router.patch("/update", checkAccess(), VipPlanController.updatePlan);
router.delete("/delete", checkAccess(), VipPlanController.deletePlan);

module.exports = router;
