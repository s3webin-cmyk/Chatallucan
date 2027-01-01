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

        if (!userId || !mongoose.Types.ObjectId.isValid(userId) || coin === undefined || coin === null) {
            return res.status(400).json({ status: false, message: "Valid User ID and positive Coin amount are required" });
        }
        const coinAmount = Number(coin);
        if (!Number.isInteger(coinAmount) || coinAmount <= 0) {
            return res.status(400).json({ status: false, message: "Coin amount must be a positive integer" });
        }
        const parsedAmount = amount !== undefined && amount !== null ? Number(amount) : 0;
        if (!Number.isFinite(parsedAmount) || parsedAmount < 0) {
            return res.status(400).json({ status: false, message: "Amount must be non-negative" });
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

        if (agent.availableStock < coinAmount) {
            return res.status(200).json({ 
                status: false, 
                message: `Insufficient stock! Your available stock is ${agent.availableStock} stars.` 
            });
        }
        // -----------------------------

        const request = new CoinSell();
        request.agentId = agentId;
        request.userId = userId;
        request.coin = coinAmount;
        request.amount = parsedAmount;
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
        if (!req.admin || Number(req.admin.role) !== 0) {
            return res.status(403).json({ status: false, message: "Forbidden: Superadmin access required" });
        }
        const { requestId, status } = req.body; // status: 1 (Approve), 2 (Decline)

        if (!requestId || !mongoose.Types.ObjectId.isValid(requestId) || ![1, 2].includes(status)) {
            return res.status(400).json({ status: false, message: "Invalid Details" });
        }

        const existing = await CoinSell.findById(requestId);
        if (!existing) {
            return res.status(404).json({ status: false, message: "Request not found" });
        }

        if (existing.status !== 0) {
            return res.status(200).json({ status: false, message: "Request already processed" });
        }

        const saleCoins = Number(existing.coin);
        if (status === 1 && (!Number.isInteger(saleCoins) || saleCoins <= 0)) {
            return res.status(400).json({ status: false, message: "Invalid negative or zero coin amount in request" });
        }

        const approvalDate = moment().format("YYYY-MM-DD HH:mm:ss");
        const request = await CoinSell.findOneAndUpdate(
            { _id: requestId, status: 0 },
            { $set: { status, approvalDate } },
            { new: true }
        );
        if (!request) {
            return res.status(200).json({ status: false, message: "Request already processed" });
        }

        if (status === 1) {
            // Atomically deduct from Agent Stock first
            const agent = await Admin.findOneAndUpdate(
                { _id: request.agentId, availableStock: { $gte: saleCoins } },
                { $inc: { availableStock: -saleCoins } },
                { new: true }
            );
            if (!agent) {
                await CoinSell.findByIdAndUpdate(request._id, { $set: { status: 0, approvalDate: null } });
                return res.status(200).json({ 
                    status: false, 
                    message: "Approval failed: Agent no longer has sufficient stock to fulfill this sale." 
                });
            }

            const user = await User.findByIdAndUpdate(
                request.userId,
                {
                    $inc: { coin: saleCoins, purchasedCoin: saleCoins },
                    $set: { isCoinPlan: true },
                },
                { new: true }
            );
            if (!user) {
                await Admin.findByIdAndUpdate(request.agentId, { $inc: { availableStock: saleCoins } });
                await CoinSell.findByIdAndUpdate(request._id, { $set: { status: 0, approvalDate: null } });
                return res.status(200).json({ status: false, message: "User not found" });
            }

            const history = new History();
            history.userId = user._id;
            history.coin = saleCoins;
            history.type = 2; // Purchased / Admin Credit
            history.paymentGateway = "Agent Sell"; 
            history.date = moment().format("YYYY-MM-DD HH:mm:ss");

            await history.save();

            if (global.io) {
                const userRoom = user._id.toString();
                global.io.to(userRoom).emit("balanceUpdated", {
                    userId: userRoom,
                    coin: user.coin,
                    diamond: user.diamond,
                    creditedAmount: saleCoins,
                    type: "coin",
                    message: `🎉 +${saleCoins} coins credited to your wallet!`,
                });
                global.io.to(userRoom).emit("walletUpdate", {
                    userId: userRoom,
                    coin: user.coin,
                    diamond: user.diamond,
                });
                global.io.to(userRoom).emit("currencyReceived", {
                    senderName: agent.name || "Agent",
                    type: "coins",
                    amount: saleCoins,
                });
            }
        }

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
