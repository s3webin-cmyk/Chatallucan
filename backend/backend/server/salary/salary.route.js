const express = require("express");
const router = express.Router();

const AdminMiddleware = require("../middleware/admin.middleware");
const SalaryController = require("./salary.controller");

// Get Salary Statistics for Admins (Superadmin only)
router.get("/stats", AdminMiddleware, SalaryController.getSalaryStats);

// Process / Mark Salary as Paid (Superadmin only)
router.post("/pay", AdminMiddleware, SalaryController.paySalary);

module.exports = router;
