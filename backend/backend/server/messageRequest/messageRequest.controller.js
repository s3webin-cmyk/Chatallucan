const MessageRequest = require("./messageRequest.model");
const User = require("../user/user.model");

// Send a message request
exports.sendRequest = async (req, res) => {
    try {
        const { receiverId, message } = req.body;
        const senderId = req.user._id;

        if (senderId.toString() === receiverId) {
            return res.status(400).json({ status: false, message: "Cannot send request to yourself." });
        }

        const existing = await MessageRequest.findOne({ sender: senderId, receiver: receiverId });
        if (existing) {
            return res.status(200).json({ status: false, message: "Request already sent.", request: existing });
        }

        const request = new MessageRequest({ sender: senderId, receiver: receiverId, message: message || "" });
        await request.save();

        return res.status(200).json({ status: true, message: "Message request sent!", request });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Get incoming pending requests for the logged-in user
exports.getIncoming = async (req, res) => {
    try {
        const userId = req.user._id;
        const requests = await MessageRequest.find({ receiver: userId, status: "pending" })
            .populate("sender", "name profileImage isVerified")
            .sort({ createdAt: -1 });

        return res.status(200).json({ status: true, message: "Success", requests });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Get outgoing requests sent by the logged-in user
exports.getOutgoing = async (req, res) => {
    try {
        const userId = req.user._id;
        const requests = await MessageRequest.find({ sender: userId })
            .populate("receiver", "name profileImage isVerified")
            .sort({ createdAt: -1 });

        return res.status(200).json({ status: true, message: "Success", requests });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Accept or decline a request
exports.respondToRequest = async (req, res) => {
    try {
        const { requestId } = req.params;
        const { action } = req.body; // "accepted" or "declined"
        const userId = req.user._id;

        if (!["accepted", "declined"].includes(action)) {
            return res.status(400).json({ status: false, message: "Action must be 'accepted' or 'declined'." });
        }

        const request = await MessageRequest.findOne({ _id: requestId, receiver: userId });
        if (!request) {
            return res.status(404).json({ status: false, message: "Request not found." });
        }

        request.status = action;
        await request.save();

        return res.status(200).json({ status: true, message: `Request ${action}!`, request });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Check if a request exists between two users
exports.checkStatus = async (req, res) => {
    try {
        const senderId = req.user._id;
        const { receiverId } = req.params;

        const request = await MessageRequest.findOne({
            $or: [
                { sender: senderId, receiver: receiverId },
                { sender: receiverId, receiver: senderId },
            ],
        });

        return res.status(200).json({ status: true, request: request || null });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Admin: get all requests
exports.adminGetAll = async (req, res) => {
    try {
        const { status, page = 1, limit = 20 } = req.query;
        const filter = status ? { status } : {};

        const requests = await MessageRequest.find(filter)
            .populate("sender", "name profileImage")
            .populate("receiver", "name profileImage")
            .sort({ createdAt: -1 })
            .skip((page - 1) * limit)
            .limit(parseInt(limit));

        const total = await MessageRequest.countDocuments(filter);

        return res.status(200).json({ status: true, message: "Success", requests, total, page: parseInt(page) });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Admin: delete a request
exports.adminDelete = async (req, res) => {
    try {
        const { id } = req.params;
        await MessageRequest.findByIdAndDelete(id);
        return res.status(200).json({ status: true, message: "Deleted successfully." });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};
