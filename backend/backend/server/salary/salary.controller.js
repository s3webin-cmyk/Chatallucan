const Salary = require("./salary.model");
const Admin = require("../admin/admin.model");
const User = require("../user/user.model");
const History = require("../history/history.model");
const mongoose = require("mongoose");
const moment = require("moment");

// Get Salary stats for all Admins (role 1)
exports.getSalaryStats = async (req, res) => {
  try {
    const month = req.query.month || moment().format("MM-YYYY"); // Default to current month
    const [startMonth, endMonth] = [moment(month, "MM-YYYY").startOf("month").toDate(), moment(month, "MM-YYYY").endOf("month").toDate()];

    // 1. Find all Admins (role 1)
    const admins = await Admin.find({ role: 1 }).select("name email image wallet");

    const salaryStats = await Promise.all(
      admins.map(async (admin) => {
        try {
            // 2. Find all Agencies (Agents, role 2) under this Admin
            const agencies = await Admin.find({ role: 2, adminId: admin._id });
            const totalAgenciesCount = agencies.length;

            // 3. Find all Users under these Agencies
            // We aggregate the performance (coins) from History for users belonging to these agencyIds
            const performance = await History.aggregate([
            {
                $match: {
                type: { $in: [0, 1] }, // Gift or Call
                isIncome: false, // Use the 'spend' record which has the 'coin' field
                createdAt: { $gte: startMonth, $lte: endMonth }
                }
            },
            {
                $lookup: {
                from: "users",
                localField: "receiverId",
                foreignField: "_id",
                as: "receiver"
                }
            },
            { $unwind: "$receiver" },
            {
                $match: {
                    "receiver.adminId": new mongoose.Types.ObjectId(admin._id) // Explicitly cast to ObjectId
                }
            },
            {
                $group: {
                _id: "$receiver.agentId", // Group by Agency to track active status
                totalCoins: { $sum: "$coin" }
                }
            }
            ]);

            const totalCoins = performance.reduce((acc, curr) => acc + curr.totalCoins, 0);
            const revenue = totalCoins * 0.00012;
            const activeAgenciesCount = performance.filter((p) => p.totalCoins > 0).length;

            // 4. Calculate Commission based on Tiers
            let commission = 0;
            let tier = "None";

            if (revenue >= 3000 && activeAgenciesCount >= 5) {
                commission = 120;
                tier = "Tier 4 ($3000+ & 5 Active Agencies)";
            } else if (revenue >= 2000 && activeAgenciesCount >= 5) {
                commission = 80;
                tier = "Tier 3 ($2000+ & 5 Active Agencies)";
            } else if (revenue >= 1500 && activeAgenciesCount >= 5) {
                commission = 50;
                tier = "Tier 2 ($1500+ & 5 Active Agencies)";
            } else if (revenue >= 1000 && totalAgenciesCount >= 5) {
                commission = 30;
                tier = "Tier 1 ($1000+ & 5 Agencies)";
            }

            // 5. Check if already paid for this month
            const salaryRecord = await Salary.findOne({ adminId: admin._id, month: month });

            return {
                adminId: admin._id,
                name: admin.name,
                email: admin.email,
                image: admin.image,
                totalCoins,
                revenue: parseFloat(revenue.toFixed(2)),
                totalAgencies: totalAgenciesCount,
                activeAgencies: activeAgenciesCount,
                commission,
                tier,
                status: salaryRecord ? (salaryRecord.status === 1 ? "Paid" : "Pending") : "Unprocessed",
                payoutId: salaryRecord ? salaryRecord._id : null
            };
        } catch (err) {
            console.error(`Error calculating salary for admin ${admin.name}:`, err);
            return {
                adminId: admin._id,
                name: admin.name,
                totalCoins: 0,
                revenue: 0,
                totalAgencies: 0,
                activeAgencies: 0,
                commission: 0,
                tier: "Error",
                status: "Error",
                error: err.message
            };
        }
      })
    );

    return res.status(200).json({
      status: true,
      message: "Salary stats retrieved successfully",
      month,
      data: salaryStats
    });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

const activeSalaryLocks = new Set();

// Process / Pay Salary
exports.paySalary = async (req, res) => {
  const { adminId, amount, month } = req.body || {};
  const lockKey = adminId && month ? `${adminId}:${month}` : null;
  let acquired = false;
  try {
    if (!req.admin || Number(req.admin.role) !== 0) {
      return res.status(403).json({ status: false, message: "Forbidden: Superadmin access required" });
    }
    const payAmount = Number(amount);

    if (!adminId || !mongoose.Types.ObjectId.isValid(adminId) || !Number.isFinite(payAmount) || payAmount <= 0 || !month || typeof month !== "string") {
      return res.status(400).json({ status: false, message: "Valid adminId, positive amount, and month are required" });
    }

    const normalizedMonth = month.trim();
    const key = `${adminId}:${normalizedMonth}`;
    if (activeSalaryLocks.has(key)) {
      return res.status(409).json({ status: false, message: "Salary payment already in progress for this admin and month" });
    }
    activeSalaryLocks.add(key);
    acquired = true;

    const existingPaid = await Salary.findOne({ adminId, month: normalizedMonth, status: 1 });
    if (existingPaid) {
      return res.status(200).json({ status: false, message: "Salary already paid for this month" });
    }

    const salary = await Salary.findOneAndUpdate(
      { adminId, month: normalizedMonth, status: { $ne: 1 } },
      {
        $set: {
          amount: payAmount,
          status: 1, // Paid
          date: moment().format("YYYY-MM-DD HH:mm:ss"),
        },
        $setOnInsert: {
          adminId,
          month: normalizedMonth,
        },
      },
      { upsert: true, new: true }
    );

    if (!salary) {
      return res.status(200).json({ status: false, message: "Salary already paid for this month" });
    }

    return res.status(200).json({
      status: true,
      message: "Salary processed successfully",
      salary,
    });
  } catch (error) {
    if (error && error.code === 11000) {
      return res.status(200).json({ status: false, message: "Salary already paid for this month" });
    }
    console.error(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  } finally {
    if (acquired && lockKey) {
      activeSalaryLocks.delete(`${adminId}:${month.trim()}`);
    }
  }
};
