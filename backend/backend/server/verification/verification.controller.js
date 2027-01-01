const VerificationRequest = require("./verification.model");
const User = require("../user/user.model");
const mongoose = require("mongoose");
const config = require("../../config");
const baseURL = config.baseURL;
const fs = require("fs");
const Notification = require("../notification/notification.model");
const notificationUtil = require("../../util/notification");
const Setting = require("../setting/setting.model");

// [App] Create Verification Request
exports.createRequest = async (req, res) => {
    try {
        const actorUserId = req.user ? req.user._id : req.body.userId;
        if (!actorUserId || !req.body.name) {
            if (req.files) {
                if (req.files.documentImage) fs.unlinkSync(req.files.documentImage[0].path);
                if (req.files.selfieImage) fs.unlinkSync(req.files.selfieImage[0].path);
            }
            return res.status(200).json({ status: false, message: "UserId and Name are required." });
        }
        if (req.user && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
            return res.status(403).json({ status: false, message: "Forbidden: cannot submit verification for another user." });
        }
        if (!mongoose.Types.ObjectId.isValid(actorUserId)) {
            return res.status(400).json({ status: false, message: "Invalid userId." });
        }

        const user = await User.findById(actorUserId);
        if (!user) {
            return res.status(200).json({ status: false, message: "User does not exist." });
        }

        // Check if a pending request already exists
        const existingRequest = await VerificationRequest.findOne({ userId: user._id, status: 0 });
        if (existingRequest) {
            return res.status(200).json({ status: false, message: "You already have a pending verification request." });
        }

        const verificationRequest = new VerificationRequest();
        verificationRequest.userId = user._id;
        verificationRequest.name = req.body.name;

        if (req.files) {
            if (req.files.documentImage) {
                verificationRequest.documentImage = config.baseURL + req.files.documentImage[0].path;
            }
            if (req.files.selfieImage) {
                verificationRequest.selfieImage = config.baseURL + req.files.selfieImage[0].path;
            }
        }

        await verificationRequest.save();

        return res.status(200).json({
            status: true,
            message: "Verification request submitted successfully.",
            verificationRequest,
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};

// [Admin] Get All Verification Requests
exports.getRequests = async (req, res) => {
    try {
        const start = req.query.start ? parseInt(req.query.start) : 1;
        const limit = req.query.limit ? parseInt(req.query.limit) : 20;

        const requests = await VerificationRequest.find()
            .populate("userId", "name uniqueId profileImage")
            .sort({ createdAt: -1 })
            .skip((start - 1) * limit)
            .limit(limit);

        const totalRequests = await VerificationRequest.countDocuments();

        return res.status(200).json({
            status: true,
            message: "Verification requests fetched successfully.",
            requests,
            totalRequests,
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};

// [Admin] Update Verification Request Status
exports.updateStatus = async (req, res) => {
    try {
        const requestId = req.query.requestId || req.body.requestId;
        if (!requestId || req.body.status === undefined) {
            return res.status(200).json({ status: false, message: "RequestId and Status are required." });
        }
        if (!mongoose.Types.ObjectId.isValid(requestId)) {
            return res.status(400).json({ status: false, message: "Invalid requestId." });
        }

        const request = await VerificationRequest.findById(requestId);
        if (!request) {
            return res.status(200).json({ status: false, message: "Verification request not found." });
        }

        request.status = req.body.status;
        if (req.body.status == 2) {
            request.rejectionReason = req.body.rejectionReason || "Identity verification failed.";
        }

        await request.save();

        const setting = await Setting.findOne();
        const brandName = setting && setting.welcomeMessage ? setting.welcomeMessage.replace("Welcome To ", "").replace(" app", "") : "Chat All U Can";

        // If approved, update user's isVerified status
        if (req.body.status == 1) {
            // Live access granted, account must also be approved
            const user = await User.findByIdAndUpdate(request.userId, { isVerified: true, isApproved: true }, { new: true });
            if (user && user.fcm_token) {
                 // Create Database Notification
                 const notification = new Notification();
                 notification.receiverId = user._id;
                 notification.userId = user._id;
                 notification.type = 4; // admin
                 notification.title = brandName;
                 notification.message = "Congratulations! Your live stream application has been approved. You can now Go Live and have a Blue Tick!";
                 notification.image = baseURL + "chatallucan_logo.png";
                 await notification.save();

                 // Send FCM
                 await notificationUtil.sendFCMNotification(
                     user.fcm_token,
                     notification.title,
                     notification.message,
                     notification.image
                 );
            }
        } else if (req.body.status == 2) {
            const user = await User.findByIdAndUpdate(request.userId, { isVerified: false }, { new: true });
            if (user && user.fcm_token) {
                // Create Database Notification
                const notification = new Notification();
                notification.receiverId = user._id;
                notification.userId = user._id;
                notification.type = 4; // admin
                notification.title = brandName;
                notification.message = `Your live stream application was declined. Reason: ${request.rejectionReason}`;
                notification.image = baseURL + "chatallucan_logo.png";
                await notification.save();

                // Send FCM
                await notificationUtil.sendFCMNotification(
                    user.fcm_token,
                    notification.title,
                    notification.message,
                    notification.image
                );
            }
        }

        const updatedRequest = await VerificationRequest.findById(request._id).populate("userId", "name uniqueId profileImage");

        return res.status(200).json({
            status: true,
            message: "Verification request status updated successfully.",
            request: updatedRequest,
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};

// [Admin] Delete Verification Request
exports.deleteRequest = async (req, res) => {
    try {
        const requestId = req.query.requestId;
        if (!requestId || !mongoose.Types.ObjectId.isValid(requestId)) {
            return res.status(400).json({ status: false, message: "Valid requestId is required." });
        }
        const request = await VerificationRequest.findByIdAndDelete(requestId);
        if (!request) {
            return res.status(200).json({ status: false, message: "Verification request not found." });
        }
        return res.status(200).json({ status: true, message: "Verification request deleted successfully." });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
};
