const CoinSell = require("./coinSell.model");
const User = require("../user/user.model");
const History = require("../history/history.model");
const Admin = require("../admin/admin.model");
const mongoose = require("mongoose");
const moment = require("moment");

// Create a new Sell Request (Agent only)
exports.createRequest = async (req, res) => {
    try {
        const { userId, coin, amount } = req.body;
        const agentId = req.admin._id;

        if (!userId || !coin) {
            return res.status(200).json({ status: false, message: "User ID and Coin amount are required" });
        }

        const user = await User.findById(userId);
        if (!user) {
            return res.status(200).json({ status: false, message: "User not found" });
        }

        // --- NEW: Agent Stock Check ---
        const agent = await Admin.findById(agentId);
        if (!agent) {
            return res.status(200).json({ status: false, message: "Agent account not found" });
        }

        if (agent.availableStock < coin) {
            return res.status(200).json({ 
                status: false, 
                message: `Insufficient stock! Your available stock is ${agent.availableStock} stars.` 
            });
        }
        // -----------------------------

        const request = new CoinSell();
        request.agentId = agentId;
        request.userId = userId;
        request.coin = coin;
        request.amount = amount || 0;
        request.date = moment().format("YYYY-MM-DD HH:mm:ss");
        
        await request.save();

        return res.status(200).json({
            status: true,
            message: "Coin sell request submitted for approval",
            request
        });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
    }
};

// Get requests for the logged-in Agent
exports.getAgentRequests = async (req, res) => {
    try {
        const agentId = req.admin._id;
        const requests = await CoinSell.find({ agentId })
            .populate("userId", "name email uniqueId profileImage")
            .sort({ createdAt: -1 });

        return res.status(200).json({
            status: true,
            message: "Requests retrieved successfully",
            data: requests
        });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
    }
};

// Get all requests (Superadmin only)
exports.getAdminRequests = async (req, res) => {
    try {
        const requests = await CoinSell.find()
            .populate("agentId", "name email image")
            .populate("userId", "name email uniqueId profileImage")
            .sort({ createdAt: -1 });

        return res.status(200).json({
            status: true,
            message: "All requests retrieved successfully",
            data: requests
        });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
    }
};

// Approve or Decline Request (Superadmin only)
exports.approveRequest = async (req, res) => {
    try {
        const { requestId, status } = req.body; // status: 1 (Approve), 2 (Decline)

        if (!requestId || ![1, 2].includes(status)) {
            return res.status(200).json({ status: false, message: "Invalid Details" });
        }

        const request = await CoinSell.findById(requestId);
        if (!request) {
            return res.status(200).json({ status: false, message: "Request not found" });
        }

        if (request.status !== 0) {
            return res.status(200).json({ status: false, message: "Request already processed" });
        }

        request.status = status;
        request.approvalDate = moment().format("YYYY-MM-DD HH:mm:ss");

        if (status === 1) {
            // Credit Coins to User
            const user = await User.findById(request.userId);
            if (!user) {
                return res.status(200).json({ status: false, message: "User not found" });
            }

            user.coin += request.coin;
            user.purchasedCoin += request.coin;
            user.isCoinPlan = true;
            
            // --- NEW: Deduct from Agent Stock ---
            const agent = await Admin.findById(request.agentId);
            if (!agent) {
                return res.status(200).json({ status: false, message: "Agent not found" });
            }

            if (agent.availableStock < request.coin) {
                return res.status(200).json({ 
                    status: false, 
                    message: "Approval failed: Agent no longer has sufficient stock to fulfill this sale." 
                });
            }

            agent.availableStock -= request.coin;
            // ------------------------------------

            const history = new History();
            history.userId = user._id;
            history.coin = request.coin;
            history.type = 2; // Purchased / Admin Credit
            history.paymentGateway = "Agent Sell"; 
            history.date = moment().format("YYYY-MM-DD HH:mm:ss");

            await Promise.all([user.save(), agent.save(), history.save()]);

            if (global.io) {
                const userRoom = user._id.toString();
                global.io.to(userRoom).emit("balanceUpdated", {
                    userId: userRoom,
                    coin: user.coin,
                    diamond: user.diamond,
                    creditedAmount: request.coin,
                    type: "coin",
                    message: `🎉 +${request.coin} coins credited to your wallet!`,
                });
                global.io.to(userRoom).emit("walletUpdate", {
                    userId: userRoom,
                    coin: user.coin,
                    diamond: user.diamond,
                });
                global.io.to(userRoom).emit("currencyReceived", {
                    senderName: agent.name || "Agent",
                    type: "coins",
                    amount: request.coin,
                });
            }
        }

        await request.save();

        return res.status(200).json({
            status: true,
            message: status === 1 ? "Request approved and coins credited" : "Request declined",
            request
        });
    } catch (error) {
        console.error(error);
        return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
    }
};
