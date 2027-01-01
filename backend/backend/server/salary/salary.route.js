const express = require("express");
const router = express.Router();

const AdminMiddleware = require("../middleware/admin.middleware");
const { requireAdminRole } = require("../../middleware/auth");
const SalaryController = require("./salary.controller");

// Get Salary Statistics for Admins (Superadmin only)
router.get("/stats", AdminMiddleware, requireAdminRole(0), SalaryController.getSalaryStats);

// Process / Mark Salary as Paid (Superadmin only)
router.post("/pay", AdminMiddleware, requireAdminRole(0), SalaryController.paySalary);

module.exports = router;
