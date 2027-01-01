const WithdrawRequest = require("./withDrawRequest.model");
const User = require("../user/user.model");
const History = require("../history/history.model");

const mongoose = require("mongoose");

const admin = require("../../util/privateKey");

// get withdrawRequest list [admin]
exports.adminIndex = async (req, res) => {
  try {
    if (req.admin.role === 1 || req.admin.role === 0) {
      // Allowed
    } else {
      return res.status(403).json({ status: false, message: "Only Admin or Super Admin can view withdrawal requests!" });
    }

    if (!req.query.type) {
      return res.status(200).json({ status: false, message: "Type is Required!" });
    }

    let query = {};
    if (req.query.type.trim() === "pending") query.status = 0;
    else if (req.query.type.trim() === "solved") query.status = 1;
    else if (req.query.type.trim() === "decline") query.status = 2;

    if (req.admin.role === 1) {
      // Find agents and users belonging to this admin
      const [agents, users] = await Promise.all([
        require("../admin/admin.model").find({ adminId: req.admin._id }),
        User.find({ adminId: req.admin._id })
      ]);

      const agentIds = agents.map(a => a._id);
      const userIds = users.map(u => u._id);

      query.$or = [
        { adminId: req.admin._id },              // Own requests
        { adminId: { $in: agentIds } },          // Agent requests
        { userId: { $in: userIds } }             // User requests
      ];
    }

    const withdrawRequest = await WithdrawRequest.find(query)
      .populate("userId", "name profileImage country")
      .populate("adminId", "name image email role")
      .sort({ createdAt: -1 });

    return res.status(200).json({ status: true, message: "Success!!", withdrawRequest });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// statusUpdate by admin
exports.requestAccept = async (req, res) => {
  try {
    if (!req.query.withdrawRequestId || !mongoose.Types.ObjectId.isValid(req.query.withdrawRequestId)) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const existing = await WithdrawRequest.findById(req.query.withdrawRequestId);
    if (!existing) {
      return res.status(200).json({ status: false, message: "withdraw Request doesn't Exist." });
    }

    if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Only Super Admin can approve withdrawal requests!" });
    }

    if (existing.status == 1) {
      return res.status(200).json({ status: false, message: "withdraw Request already accepted by the admin." });
    }

    if (existing.status == 2) {
      return res.status(200).json({ status: false, message: "withdraw Request already declined by the admin." });
    }

    const user = existing.userId ? await User.findById(existing.userId) : null;
    const AdminModel = require("../admin/admin.model");
    const adminRequest = existing.adminId ? await AdminModel.findById(existing.adminId) : null;

    if (!user && !adminRequest) {
      return res.status(200).json({ status: false, message: "Requester does not found." });
    }

    const amount = Number(existing.diamond) || 0;
    if (amount <= 0) {
      return res.status(200).json({ status: false, message: "Invalid withdrawal amount." });
    }

    const withdrawRequest = await WithdrawRequest.findOneAndUpdate(
      { _id: existing._id, status: 0 },
      { $set: { status: 1 } },
      { new: true }
    );
    if (!withdrawRequest) {
      return res.status(200).json({ status: false, message: "withdraw Request already processed." });
    }

    // Only deduct here if NOT already deducted at submission time (e.g. /wallet/withdraw)
    if (!withdrawRequest.deductedOnSubmit) {
      if (user) {
        const updatedUser = await User.findOneAndUpdate(
          { _id: user._id, diamond: { $gte: amount } },
          { $inc: { diamond: -amount } },
          { new: true }
        );
        if (!updatedUser) {
          await WithdrawRequest.findByIdAndUpdate(withdrawRequest._id, { $set: { status: 0 } });
          return res.status(200).json({ status: false, message: "Insufficient diamonds!" });
        }
        const outgoing = new History();
        outgoing.userId = user._id;
        outgoing.diamond = amount;
        outgoing.type = 4;
        outgoing.isIncome = false;
        outgoing.date = new Date().toLocaleString();
        await outgoing.save();
      } else if (adminRequest) {
        const updatedAdmin = await AdminModel.findOneAndUpdate(
          { _id: adminRequest._id, wallet: { $gte: amount } },
          { $inc: { wallet: -amount } },
          { new: true }
        );
        if (!updatedAdmin) {
          await WithdrawRequest.findByIdAndUpdate(withdrawRequest._id, { $set: { status: 0 } });
          return res.status(200).json({ status: false, message: "Insufficient wallet balance!" });
        }
        const outgoing = new History();
        outgoing.adminId = adminRequest._id;
        outgoing.diamond = amount;
        outgoing.type = 4;
        outgoing.isIncome = false;
        outgoing.date = new Date().toLocaleString();
        await outgoing.save();
      }
    }

    res.status(200).json({ status: true, message: "Withdrawal Request Accepted.", withdrawRequest });

    if (user && !user.isBlock && user.fcm_token !== null) {
      const adminPromise = await admin;

      const payload = {
        token: user?.fcm_token,
        notification: {
          title: "Withdrawal Request Accepted",
          body: `Dear ${user?.name}, your withdrawal request has been accepted. Please check your account for further details.`,
        },
      };

      adminPromise
        .messaging()
        .send(payload)
        .then(async (response) => {
          console.log("Successfully sent with response: ", response);
        })
        .catch((error) => {
          console.log("Error sending message:      ", error);
        });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error!!" });
  }
};

// request decline by admin
exports.requestDecline = async (req, res) => {
  try {
    if (!req.query.withdrawRequestId || !mongoose.Types.ObjectId.isValid(req.query.withdrawRequestId)) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const existing = await WithdrawRequest.findById(req.query.withdrawRequestId);
    if (!existing) {
      return res.status(200).json({ status: false, message: "withdrawRequest doesn't Exist !!" });
    }

    if (req.admin.role !== 0) {
      return res.status(403).json({ status: false, message: "Only Super Admin can decline withdrawal requests!" });
    }

    if (existing.status == 1) {
      return res.status(200).json({ status: false, message: "withdraw Request already accepted by the admin." });
    }

    if (existing.status == 2) {
      return res.status(200).json({ status: false, message: "withdraw Request already declined by the admin." });
    }

    const withdrawRequest = await WithdrawRequest.findOneAndUpdate(
      { _id: existing._id, status: 0 },
      { $set: { status: 2 } },
      { new: true }
    );
    if (!withdrawRequest) {
      return res.status(200).json({ status: false, message: "withdraw Request already processed." });
    }

    // Refund diamonds if they were deducted on submit (e.g. /wallet/withdraw)
    if (withdrawRequest.deductedOnSubmit && withdrawRequest.userId && Number(withdrawRequest.diamond) > 0) {
      const refundAmount = Number(withdrawRequest.diamond);
      await User.findByIdAndUpdate(withdrawRequest.userId, { $inc: { diamond: refundAmount } });
      const refundHistory = new History();
      refundHistory.userId = withdrawRequest.userId;
      refundHistory.diamond = refundAmount;
      refundHistory.type = 4;
      refundHistory.isIncome = true;
      refundHistory.date = new Date().toLocaleString();
      await refundHistory.save();
    }

    return res.status(200).json({ status: true, message: "Success!!", withdrawRequest });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error!!" });
  }
};

//Get WithdrawRequest by user
exports.index = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.query.userId;
    if (!rawUserId || !mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }
    if (req.user && req.query.userId && String(req.user._id) !== String(req.query.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot view another user's withdrawal requests." });
    }

    const userId = new mongoose.Types.ObjectId(rawUserId);

    const [user, withdrawRequest] = await Promise.all([User.findById(userId), WithdrawRequest.find({ userId: userId }).sort({ _id: -1 })]);

    if (!user) {
      return res.status(200).json({ status: false, message: "user does not found." });
    }

    return res.status(200).json({ status: true, message: "Success!!", withdrawRequest });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error!!" });
  }
};

// Create Withdraw for Admin/Agent [adminPanel]
exports.adminStore = async (req, res) => {
  try {
    if (!req.body.diamond || !req.body.details || !req.body.paymentGateway) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    const diamondAmount = Number(req.body.diamond);
    if (!Number.isInteger(diamondAmount) || diamondAmount <= 0) {
      return res.status(200).json({ status: false, message: "Valid positive integer diamond amount is required!" });
    }

    const adminId = req.admin._id;
    const adminRequest = await require("../admin/admin.model").findById(adminId);

    if (!adminRequest) {
      return res.status(200).json({ status: false, message: "Admin does not Exist !!" });
    }

    const withdrawRequestExist = await WithdrawRequest.findOne({ adminId: adminId, status: 0 });
    if (withdrawRequestExist) {
      return res.status(200).json({ status: false, message: "A pending withdrawal request already exists!" });
    }

    if (adminRequest.wallet < parseInt(req.body.diamond)) {
      return res.status(200).json({ status: false, message: "You don't have enough balance in your wallet!" });
    }

    const withdrawRequest = new WithdrawRequest();
    withdrawRequest.adminId = adminId;
    withdrawRequest.details = req.body.details;
    withdrawRequest.diamond = parseInt(req.body.diamond);
    withdrawRequest.paymentGateway = req.body.paymentGateway;
    withdrawRequest.status = 0;
    withdrawRequest.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
    await withdrawRequest.save();

    return res.status(200).json({
      status: true,
      message: "Withdrawal Request Created Successfully!",
      withdrawRequest,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//Get WithdrawRequest by Admin/Agent
exports.adminGetWithdraw = async (req, res) => {
  try {
    const adminId = req.admin._id;
    const withdrawRequest = await WithdrawRequest.find({ adminId: adminId }).sort({ _id: -1 });

    return res.status(200).json({ status: true, message: "Success!!", withdrawRequest });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error!!" });
  }
};

//Create Withdraw
exports.store = async (req, res) => {
  try {
    const rawUserId = req.user ? String(req.user._id) : req.body.userId;
    if (req.body.diamond === undefined || req.body.diamond === null || req.body.diamond === "" || !req.body.details || !req.body.paymentGateway || !rawUserId) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Invalid User ID" });
    }
    if (req.user && req.body.userId && String(req.user._id) !== String(req.body.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot create withdrawal request for another user." });
    }
    const diamondAmount = Number(req.body.diamond);
    if (!Number.isInteger(diamondAmount) || diamondAmount <= 0) {
      return res.status(400).json({ status: false, message: "Valid positive integer diamond amount is required!" });
    }
    const withdrawLimit = Number((global.settingJSON && global.settingJSON.withdrawLimit) || 0);
    if (withdrawLimit > 0 && diamondAmount < withdrawLimit) {
      return res.status(400).json({ status: false, message: `Minimum withdrawal limit is ${withdrawLimit} diamonds.` });
    }

    const userId = new mongoose.Types.ObjectId(rawUserId);

    const [user, withdrawRequestExist] = await Promise.all([User.findById(userId), WithdrawRequest.findOne({ userId: userId, status: 0 })]);

    if (!user) {
      return res.status(200).json({ status: false, message: "User does not Exist !!" });
    }

    if (withdrawRequestExist) {
      return res.status(200).json({ status: false, message: "WithdrawRequest is exist !!" });
    }

    if (user?.diamond < diamondAmount) {
      return res.status(200).json({ status: false, message: "You don't have enough Diamond !!" });
    }

    const withdrawRequest = new WithdrawRequest();
    withdrawRequest.userId = userId;
    withdrawRequest.details = req.body.details;
    withdrawRequest.diamond = diamondAmount;
    withdrawRequest.paymentGateway = req.body.paymentGateway;
    withdrawRequest.status = 0;
    withdrawRequest.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
    await withdrawRequest.save();

    res.status(200).json({
      status: true,
      message: "withdrawRequest Create Successfully..!",
      withdrawRequest,
    });

    if (user && !user.isBlock && user.fcm_token !== null) {
      const adminPromise = await admin;

      const payload = {
        token: user?.fcm_token,
        notification: {
          title: "Withdraw Request Submitted Successfully",
          body: `Dear ${user?.name}, we are pleased to inform you that your redeem request has been successfully processed.`,
        },
      };

      adminPromise
        .messaging()
        .send(payload)
        .then(async (response) => {
          console.log("Successfully sent with response: ", response);
        })
        .catch((error) => {
          console.log("Error sending message:      ", error);
        });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//Update Withdraw
exports.update = async (req, res) => {
  try {
    if (!req.query.withdrawRequestId || !mongoose.Types.ObjectId.isValid(req.query.withdrawRequestId)) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }

    const withdrawRequest = await WithdrawRequest.findById(req.query.withdrawRequestId);
    if (!withdrawRequest) {
      return res.status(404).json({ status: false, message: "withdraw does not exist!!" });
    }

    if (req.user && !req.admin && String(withdrawRequest.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot modify another user's withdrawal request." });
    }

    if (withdrawRequest.status == 1) {
      return res.status(200).json({ status: false, message: "Withdrawal request already accepted by the admin." });
    }

    if (withdrawRequest.status == 2) {
      return res.status(200).json({ status: false, message: "Withdrawal request already declined by the admin." });
    }

    const user = await User.findById(withdrawRequest.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User is not exist !! " });
    }

    if (req.body.diamond !== undefined && req.body.diamond !== null && req.body.diamond !== "") {
      if (withdrawRequest.deductedOnSubmit) {
        return res.status(400).json({ status: false, message: "Cannot change diamond amount on a request that was already deducted on submit." });
      }
      const newDiamond = Number(req.body.diamond);
      if (!Number.isInteger(newDiamond) || newDiamond <= 0) {
        return res.status(400).json({ status: false, message: "Valid positive integer diamond amount is required!" });
      }
      const withdrawLimit = Number((global.settingJSON && global.settingJSON.withdrawLimit) || 0);
      if (withdrawLimit > 0 && newDiamond < withdrawLimit) {
        return res.status(400).json({ status: false, message: `Minimum withdrawal limit is ${withdrawLimit} diamonds.` });
      }
      if (user?.diamond < newDiamond) {
        return res.status(200).json({ status: false, message: "You don't have enough Diamond !!" });
      }

      withdrawRequest.diamond = newDiamond;
    }

    withdrawRequest.details = req.body.details ? req.body.details : withdrawRequest.details;
    withdrawRequest.paymentGateway = req.body.paymentGateway ? req.body.paymentGateway : withdrawRequest.paymentGateway;
    await withdrawRequest.save();

    return res.status(200).json({
      status: true,
      message: "withdrawRequest Updated Successfully..!",
      withdrawRequest,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//Delete Withdraw
exports.delete = async (req, res) => {
  try {
    if (!req.query.withdrawRequestId || !mongoose.Types.ObjectId.isValid(req.query.withdrawRequestId)) {
      return res.status(400).json({ status: false, message: "Oops ! Invalid Details!!" });
    }

    const existing = await WithdrawRequest.findById(req.query.withdrawRequestId);
    if (!existing) {
      return res.status(404).json({ status: false, message: "withdrawRequest does not exist!!" });
    }

    if (req.user && !req.admin && String(existing.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot delete another user's withdrawal request." });
    }

    if (existing.status == 1) {
      return res.status(200).json({ status: false, message: "withdrawRequest already approved!!" });
    }
    if (existing.status == 2) {
      return res.status(200).json({ status: false, message: "withdrawRequest already declined!!" });
    }

    // Atomically delete only while still pending (status: 0) so delete + decline can never double-refund
    const deleted = await WithdrawRequest.findOneAndDelete({ _id: existing._id, status: 0 });
    if (!deleted) {
      return res.status(200).json({ status: false, message: "withdrawRequest already processed!!" });
    }

    if (deleted.deductedOnSubmit && deleted.userId && Number(deleted.diamond) > 0) {
      const refundAmount = Number(deleted.diamond);
      await User.findByIdAndUpdate(deleted.userId, { $inc: { diamond: refundAmount } });
      const refundHistory = new History();
      refundHistory.userId = deleted.userId;
      refundHistory.diamond = refundAmount;
      refundHistory.type = 4;
      refundHistory.isIncome = true;
      refundHistory.date = new Date().toLocaleString();
      await refundHistory.save();
    }

    return res.status(200).json({ status: true, message: "Success!!" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
