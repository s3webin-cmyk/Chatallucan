const DiamondRequest = require("./diamondRequest.model");
const User = require("../user/user.model");
const History = require("../history/history.model");
const dayjs = require("dayjs");
const admin = require("../../util/privateKey");
const { resolveAppAdminContext } = require("../appAdmin/roleAccess.helper");

exports.createRequest = async (req, res) => {
  try {
    const userId = req.body.userId || req.query.userId;
    let reqType = (req.body.type || req.body.currency || "").toString().toLowerCase();

    if (reqType.includes("coin") || reqType.includes("star")) {
      reqType = "coin";
    } else if (reqType.includes("diamond")) {
      reqType = "diamond";
    } else {
      if (req.body.coin && !req.body.diamond) {
        reqType = "coin";
      } else {
        reqType = "diamond";
      }
    }

    const amount = parseInt(
      req.body.amount || req.body.diamond || req.body.coin || req.body.requestedAmount || 0
    );
    const reason = req.body.reason || `${reqType === "coin" ? "Coins" : "Diamonds"} Request`;

    if (!userId) {
      return res.status(200).json({ status: false, message: "User ID is required" });
    }
    if (!amount || amount <= 0) {
      return res.status(200).json({ status: false, message: `Valid ${reqType} amount is required` });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not exist" });
    }

    const newRequest = new DiamondRequest({
      userId: user._id,
      userName: user.name || "User",
      userImage: user.image || user.profileImage || "",
      type: reqType,
      amount: amount,
      diamond: reqType === "diamond" ? amount : 0,
      coin: reqType === "coin" ? amount : 0,
      reason: reason,
      status: 0, // Pending
      date: dayjs().format("YYYY-MM-DD HH:mm:ss"),
    });

    await newRequest.save();

    return res.status(200).json({
      status: true,
      message: `${reqType === "coin" ? "Coin" : "Diamond"} request submitted successfully! Waiting for admin approval.`,
      request: newRequest,
    });
  } catch (error) {
    console.error("createRequest error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getUserRequests = async (req, res) => {
  try {
    const userId = req.query.userId || req.body.userId;
    if (!userId) {
      return res.status(200).json({ status: false, message: "User ID is required" });
    }

    const requests = await DiamondRequest.find({ userId }).sort({ createdAt: -1 }).limit(50);
    return res.status(200).json({ status: true, message: "Success", requests });
  } catch (error) {
    console.error("getUserRequests error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getAdminRequests = async (req, res) => {
  try {
    const adminId = req.query.adminId || req.body.adminId;
    if (adminId) {
      const ctx = await resolveAppAdminContext(adminId);
      if (!ctx.isOwner) {
        return res.status(403).json({
          status: false,
          message: "Only Dipak Roy (Primary Owner) can manage coin/diamond mint requests.",
        });
      }
    }
    const status = req.query.status !== undefined ? parseInt(req.query.status) : null;
    let query = {};
    if (status !== null && !isNaN(status)) {
      query.status = status;
    }

    const requests = await DiamondRequest.find(query)
      .populate("userId", "name image profileImage uniqueId email diamond coin")
      .sort({ createdAt: -1 })
      .limit(100);
    return res.status(200).json({ status: true, message: "Success", requests });
  } catch (error) {
    console.error("getAdminRequests error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.approveRequest = async (req, res) => {
  try {
    const adminId = req.body.adminId || req.query.adminId;
    if (adminId) {
      const ctx = await resolveAppAdminContext(adminId);
      if (!ctx.isOwner) {
        return res.status(403).json({
          status: false,
          message: "Only Dipak Roy (Primary Owner) can approve coin/diamond mint requests.",
        });
      }
    }
    const requestId = req.body.requestId || req.query.requestId;
    if (!requestId) {
      return res.status(200).json({ status: false, message: "requestId is required" });
    }

    const request = await DiamondRequest.findById(requestId);
    if (!request) {
      return res.status(200).json({ status: false, message: "Request not found" });
    }

    if (request.status === 1) {
      return res.status(200).json({ status: false, message: "Request already approved" });
    }

    const isCoin =
      request.type === "coin" ||
      (request.coin > 0 && (!request.diamond || request.diamond === 0));

    const creditAmount = Math.max(
      Number(request.amount) || 0,
      isCoin ? Number(request.coin) || 0 : Number(request.diamond) || 0,
      Number(request.diamond) || 0,
      Number(request.coin) || 0
    );

    if (creditAmount <= 0) {
      return res.status(200).json({ status: false, message: "Invalid request amount to credit" });
    }

    // Atomic update on User
    const updateField = isCoin ? "coin" : "diamond";
    const updateQuery = {
      $inc: {
        [updateField]: creditAmount,
        ...(isCoin ? { purchasedCoin: creditAmount } : {}),
      },
    };

    const updatedUser = await User.findByIdAndUpdate(request.userId, updateQuery, { new: true });
    if (!updatedUser) {
      return res.status(200).json({ status: false, message: "Target user not found" });
    }

    // Save transaction history
    try {
      const history = new History({
        userId: updatedUser._id,
        [updateField]: creditAmount,
        type: 2, // 2: Purchase / Admin Recharge
        isIncome: true,
        paymentGateway: "Admin Approval",
        date: dayjs().format("YYYY-MM-DD HH:mm:ss"),
      });
      await history.save();
    } catch (hErr) {
      console.warn("History save warning:", hErr.message);
    }

    // Update request state
    request.status = 1; // Approved
    request.adminNote = req.body.adminNote || "Approved by Admin";
    request.amount = creditAmount;
    if (isCoin) {
      request.coin = creditAmount;
      request.diamond = 0;
    } else {
      request.diamond = creditAmount;
      request.coin = 0;
    }
    await request.save();

    // Real-time socket notification to the user
    if (global.io) {
      const userRoom = updatedUser._id.toString();
      global.io.to(userRoom).emit("balanceUpdated", {
        userId: userRoom,
        coin: updatedUser.coin,
        diamond: updatedUser.diamond,
        creditedAmount: creditAmount,
        type: isCoin ? "coin" : "diamond",
        message: `🎉 Admin approved your request! Added +${creditAmount} ${isCoin ? "Coins" : "Diamonds"}.`,
      });

      global.io.to(userRoom).emit("walletUpdate", {
        userId: userRoom,
        coin: updatedUser.coin,
        diamond: updatedUser.diamond,
        creditedAmount: creditAmount,
        type: isCoin ? "coin" : "diamond",
      });

      global.io.to(userRoom).emit("currencyReceived", {
        senderName: "Admin",
        type: isCoin ? "coins" : "diamonds",
        amount: creditAmount,
      });
    }

    // Push Notification via FCM
    try {
      if (updatedUser.fcmToken) {
        const payload = {
          to: updatedUser.fcmToken,
          notification: {
            title: "Request Approved!",
            body: `Your request for ${creditAmount} ${isCoin ? "Coins" : "Diamonds"} has been approved and added to your balance!`,
          },
          data: {
            type: "BALANCE_APPROVED",
            coin: String(updatedUser.coin),
            diamond: String(updatedUser.diamond),
          },
        };
        await admin.messaging().send(payload);
      }
    } catch (fcmErr) {
      console.log("FCM send info:", fcmErr.message);
    }

    return res.status(200).json({
      status: true,
      message: `Approved! ${creditAmount} ${isCoin ? "coins" : "diamonds"} credited to user.`,
      request,
      userDiamond: updatedUser.diamond,
      userCoin: updatedUser.coin,
    });
  } catch (error) {
    console.error("approveRequest error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.rejectRequest = async (req, res) => {
  try {
    const adminId = req.body.adminId || req.query.adminId;
    if (adminId) {
      const ctx = await resolveAppAdminContext(adminId);
      if (!ctx.isOwner) {
        return res.status(403).json({
          status: false,
          message: "Only Dipak Roy (Primary Owner) can reject coin/diamond mint requests.",
        });
      }
    }
    const requestId = req.body.requestId || req.query.requestId;
    if (!requestId) {
      return res.status(200).json({ status: false, message: "requestId is required" });
    }

    const request = await DiamondRequest.findById(requestId);
    if (!request) {
      return res.status(200).json({ status: false, message: "Request not found" });
    }

    request.status = 2; // Declined
    request.adminNote = req.body.adminNote || "Declined by Admin";
    await request.save();

    return res.status(200).json({
      status: true,
      message: "Request declined.",
      request,
    });
  } catch (error) {
    console.error("rejectRequest error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};
