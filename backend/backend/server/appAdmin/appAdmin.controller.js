const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const AppAdminLog = require("./appAdminLog.model");
const AppAdminEmail = require("./appAdminEmail.model");
const History = require("../history/history.model");
const moment = require("moment");

// Helper to check if requester is app admin
const verifyAppAdmin = async (adminId) => {
  if (!adminId) return false;
  const admin = await User.findById(adminId);
  if (!admin) return false;
  if (admin.isAppAdmin === true) return true;

  if (admin.email) {
    const emailNorm = admin.email.toLowerCase().trim();
    const isConfiguredEmail = await AppAdminEmail.findOne({ email: emailNorm });
    if (isConfiguredEmail) {
      admin.isAppAdmin = true;
      await admin.save();
      return true;
    }
    const systemAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
    if (systemAdmin) {
      admin.isAppAdmin = true;
      await admin.save();
      return true;
    }
  }
  return false;
};

// Check admin status for App
exports.checkAdminStatus = async (req, res) => {
  try {
    const { userId, email } = req.query;
    let isAdmin = false;
    let user = null;
    if (userId) {
      user = await User.findById(userId);
    }
    if (!user && email) {
      user = await User.findOne({ email: { $regex: new RegExp(`^${email.trim()}$`, "i") } });
    }

    if (user) {
      if (user.isAppAdmin === true) {
        isAdmin = true;
      } else if (user.email) {
        const emailNorm = user.email.toLowerCase().trim();
        const emailExists = await AppAdminEmail.findOne({ email: emailNorm });
        if (emailExists) {
          user.isAppAdmin = true;
          await user.save();
          isAdmin = true;
        } else {
          const sysAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
          if (sysAdmin) {
            user.isAppAdmin = true;
            await user.save();
            isAdmin = true;
          }
        }
      }
    } else if (email) {
      const emailNorm = email.toLowerCase().trim();
      const emailExists = await AppAdminEmail.findOne({ email: emailNorm });
      const sysAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
      if (emailExists || sysAdmin) {
        isAdmin = true;
      }
    }

    return res.status(200).json({ status: true, isAdmin });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getUsers = async (req, res) => {
  try {
    const { adminId, search } = req.query;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    let query = { isAppAdmin: { $ne: true } };
    if (search) {
      query = {
        isAppAdmin: { $ne: true },
        $or: [
          { name: { $regex: search, $options: "i" } },
          { email: { $regex: search, $options: "i" } }
        ]
      };
      
      // If search is a valid number, also search by uniqueId
      if (!isNaN(search)) {
        query.$or.push({ uniqueId: Number(search) });
      }
    }

    const users = await User.find(query)
      .populate("agentId", "name uniqueId email")
      .sort({ createdAt: -1 })
      .limit(100);
    return res.status(200).json({ status: true, message: "Success", users });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.toggleBlockUser = async (req, res) => {
  try {
    const { adminId, targetUserId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isBlock = !user.isBlock;
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: user.isBlock ? "BLOCK_USER" : "UNBLOCK_USER",
      targetUserId,
    });
    return res.status(200).json({ status: true, message: user.isBlock ? "User blocked successfully" : "User unblocked successfully", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.deleteUser = async (req, res) => {
  try {
    const { adminId, targetUserId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isDelete = true;
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "DELETE_USER",
      targetUserId,
    });
    return res.status(200).json({ status: true, message: "User deleted successfully" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.recoverUser = async (req, res) => {
  try {
    const { adminId, targetUserId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isDelete = false;
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "RECOVER_USER",
      targetUserId,
    });
    return res.status(200).json({ status: true, message: "User recovered successfully" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.updateUser = async (req, res) => {
  try {
    const { adminId, targetUserId, name, email, bio, coin, diamond, level } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (name !== undefined) user.name = name;
    if (email !== undefined) user.email = email;
    if (bio !== undefined) user.bio = bio;
    if (coin !== undefined) user.coin = Number(coin);
    if (diamond !== undefined) user.diamond = Number(diamond);
    if (level !== undefined) user.level = Number(level);

    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "UPDATE_USER",
      targetUserId,
      details: `Coins: ${coin}, Diamonds: ${diamond}, Level: ${level}`,
    });

    if (global.io && (coin !== undefined || diamond !== undefined)) {
      const userRoom = user._id.toString();
      global.io.to(userRoom).emit("balanceUpdated", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
      });
      global.io.to(userRoom).emit("walletUpdate", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
      });
    }

    return res.status(200).json({ status: true, message: "User updated successfully", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignFrame = async (req, res) => {
  try {
    const { adminId, targetUserId, frameId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.purchasedFrames) user.purchasedFrames = [];
    if (!user.purchasedFrames.includes(frameId)) {
      user.purchasedFrames.push(frameId);
    }
    user.currentFrame = frameId;
    
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "ASSIGN_FRAME",
      targetUserId,
      details: `Frame ID: ${frameId}`,
    });
    return res.status(200).json({ status: true, message: `Frame ${frameId} assigned successfully!`, user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignSkin = async (req, res) => {
  try {
    const { adminId, targetUserId, skinId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.purchasedSkins) user.purchasedSkins = [];
    if (!user.purchasedSkins.includes(skinId)) {
      user.purchasedSkins.push(skinId);
    }
    user.currentSkin = skinId;
    
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "ASSIGN_SKIN",
      targetUserId,
      details: `Skin: ${skinId}`,
    });
    return res.status(200).json({ status: true, message: `Skin ${skinId} assigned successfully!`, user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.addAdminEmail = async (req, res) => {
  try {
    const { adminId, email, label } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    if (!email || !email.includes("@")) {
      return res.status(400).json({ status: false, message: "Valid email is required" });
    }
    const emailNorm = email.toLowerCase().trim();
    await AppAdminEmail.findOneAndUpdate(
      { email: emailNorm },
      { $set: { email: emailNorm, label: label || "App Admin", addedBy: adminId } },
      { upsert: true, new: true }
    );
    await User.updateMany(
      { email: { $regex: new RegExp(`^${emailNorm}$`, "i") } },
      { $set: { isAppAdmin: true } }
    );
    return res.status(200).json({ status: true, message: `Admin email ${emailNorm} added successfully!` });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.removeAdminEmail = async (req, res) => {
  try {
    const { adminId, email } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    const emailNorm = email ? email.toLowerCase().trim() : "";
    await AppAdminEmail.deleteOne({ email: emailNorm });
    await User.updateMany(
      { email: { $regex: new RegExp(`^${emailNorm}$`, "i") } },
      { $set: { isAppAdmin: false } }
    );
    return res.status(200).json({ status: true, message: `Admin email ${emailNorm} removed successfully!` });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.listAdmins = async (req, res) => {
  try {
    const { adminId } = req.query;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    const configuredEmails = await AppAdminEmail.find().sort({ createdAt: -1 });
    const appAdmins = await User.find({ isAppAdmin: true }).select("name email uniqueId profileImage isAppAdmin");
    return res.status(200).json({ status: true, configuredEmails, appAdmins });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.listAdminEmails = exports.listAdmins;

// ----------------- AGENT MANAGEMENT UNDER ADMIN -----------------
exports.getAgents = async (req, res) => {
  try {
    const { adminId } = req.query;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    // Find all agents (or agents under this admin)
    const agents = await User.find({ isAgent: true })
      .select("name email uniqueId profileImage isAgent isBlock createdAt")
      .sort({ createdAt: -1 })
      .lean();

    // Attach user count for each agent
    const agentsWithCounts = await Promise.all(
      agents.map(async (agent) => {
        const userCount = await User.countDocuments({ agentId: agent._id });
        return { ...agent, userCount };
      })
    );

    return res.status(200).json({ status: true, message: "Success", agents: agentsWithCounts });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.createAgent = async (req, res) => {
  try {
    const { adminId, targetUserId, uniqueId, email } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    let user = null;
    if (targetUserId) {
      user = await User.findById(targetUserId);
    } else if (uniqueId) {
      user = await User.findOne({ uniqueId: Number(uniqueId) });
    } else if (email) {
      user = await User.findOne({ email: { $regex: new RegExp(`^${email.trim()}$`, "i") } });
    }

    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    user.isAgent = true;
    user.adminId = adminId;
    await user.save();

    await AppAdminLog.create({
      adminId,
      action: "CREATE_AGENT",
      targetUserId: user._id,
      details: `Designated user ${user.name} (${user.uniqueId}) as Agent`,
    });

    return res.status(200).json({ status: true, message: `User ${user.name} is now an Agent!`, user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.removeAgent = async (req, res) => {
  try {
    const { adminId, targetUserId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isAgent = false;
    await user.save();

    // Optionally unassign users under this agent
    await User.updateMany({ agentId: user._id }, { $set: { agentId: null } });

    await AppAdminLog.create({
      adminId,
      action: "REMOVE_AGENT",
      targetUserId: user._id,
      details: `Revoked agent privileges for ${user.name}`,
    });

    return res.status(200).json({ status: true, message: `Agent privileges revoked for ${user.name}` });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignUserToAgent = async (req, res) => {
  try {
    const { adminId, targetUserId, agentId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (agentId) {
      const agent = await User.findById(agentId);
      if (!agent || !agent.isAgent) {
        return res.status(200).json({ status: false, message: "Selected agent does not exist or is invalid" });
      }
      user.agentId = agent._id;
    } else {
      user.agentId = null;
    }

    await user.save();

    await AppAdminLog.create({
      adminId,
      action: "ASSIGN_USER_TO_AGENT",
      targetUserId: user._id,
      details: agentId ? `Assigned to Agent ID ${agentId}` : `Removed from Agent`,
    });

    return res.status(200).json({ status: true, message: "User assigned to agency successfully", user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignVipFrame = async (req, res) => {
  try {
    const { adminId, targetUserId, frameId, vipLevel, days } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isVip = true;
    const levelNum = Number(vipLevel) || 1;
    user.vipLevel = levelNum;
    user.vipExp = Math.max(user.vipExp || 0, levelNum * 9000);

    const expiryDays = Number(days) || 30;
    const expiry = new Date();
    expiry.setDate(expiry.getDate() + expiryDays);
    user.vipExpiry = expiry;

    const actualFrameId = frameId || `vip_badge_${levelNum}`;
    if (!user.purchasedFrames) user.purchasedFrames = [];
    if (!user.purchasedFrames.includes(actualFrameId)) {
      user.purchasedFrames.push(actualFrameId);
    }
    user.currentFrame = actualFrameId;
    user.currentPendant = actualFrameId;

    await user.save();

    await AppAdminLog.create({
      adminId,
      action: "ASSIGN_VIP_FRAME",
      targetUserId: user._id,
      details: `VIP Level: ${user.vipLevel}, Frame: ${frameId || "None"}, Duration: ${expiryDays} days`,
    });

    // Real-time socket notification to target user
    if (global.io) {
      global.io.to(user._id.toString()).emit("vipUpdated", {
        isVip: true,
        vipLevel: user.vipLevel,
        vipExpiry: user.vipExpiry,
        currentFrame: user.currentFrame,
        currentPendant: user.currentPendant,
        diamond: user.diamond,
        coin: user.coin,
      });
      global.io.emit("userVipChanged", {
        userId: user._id.toString(),
        isVip: true,
        vipLevel: user.vipLevel,
        currentFrame: user.currentFrame,
      });
    }

    return res.status(200).json({
      status: true,
      message: `VIP Level ${user.vipLevel} and Frame granted to ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.approveCoins = async (req, res) => {
  try {
    const { adminId, targetUserId, coinAmount, diamondAmount, reason } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const addCoins = Number(coinAmount) || 0;
    const addDiamonds = Number(diamondAmount) || 0;

    if (addCoins <= 0 && addDiamonds <= 0) {
      return res.status(200).json({ status: false, message: "Please specify coins or diamonds to credit." });
    }

    const updateQuery = {};
    if (addCoins > 0) {
      updateQuery.$inc = updateQuery.$inc || {};
      updateQuery.$inc.coin = addCoins;
      updateQuery.$inc.purchasedCoin = addCoins;
    }
    if (addDiamonds > 0) {
      updateQuery.$inc = updateQuery.$inc || {};
      updateQuery.$inc.diamond = addDiamonds;
    }

    const user = await User.findByIdAndUpdate(targetUserId, updateQuery, { new: true });
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    // Save transaction histories
    try {
      if (addCoins > 0) {
        await History.create({
          userId: user._id,
          coin: addCoins,
          type: 2,
          isIncome: true,
          paymentGateway: "Admin Direct Credit",
          date: moment().format("YYYY-MM-DD HH:mm:ss"),
        });
      }
      if (addDiamonds > 0) {
        await History.create({
          userId: user._id,
          diamond: addDiamonds,
          type: 2,
          isIncome: true,
          paymentGateway: "Admin Direct Credit",
          date: moment().format("YYYY-MM-DD HH:mm:ss"),
        });
      }
    } catch (hErr) {
      console.warn("History save warning:", hErr.message);
    }

    await AppAdminLog.create({
      adminId,
      action: "APPROVE_COINS_DIAMONDS",
      targetUserId: user._id,
      details: `Approved +${addCoins} Coins, +${addDiamonds} Diamonds. Reason: ${reason || "Direct Admin Approval"}`,
    });

    // Real-time socket notification to the user
    if (global.io) {
      const userRoom = user._id.toString();
      global.io.to(userRoom).emit("balanceUpdated", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
        creditedCoins: addCoins,
        creditedDiamonds: addDiamonds,
        message: `🎉 Admin credited +${addCoins} Coins and +${addDiamonds} Diamonds to your account!`,
      });

      global.io.to(userRoom).emit("walletUpdate", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
      });

      global.io.to(userRoom).emit("currencyReceived", {
        senderName: "Admin",
        type: addCoins > 0 ? "Coins" : "Diamonds",
        amount: addCoins > 0 ? addCoins : addDiamonds,
      });
    }

    return res.status(200).json({
      status: true,
      message: `Successfully credited ${addCoins} Coins and ${addDiamonds} Diamonds to ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.toggleOfficialBadge = async (req, res) => {
  try {
    const { adminId, targetUserId, isOfficial, officialBadgeTitle, officialBadgeType, squadName, squadLevel } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isOfficial = isOfficial !== undefined ? Boolean(isOfficial) : !user.isOfficial;
    if (officialBadgeTitle) user.officialBadgeTitle = officialBadgeTitle;
    if (officialBadgeType) user.officialBadgeType = officialBadgeType;
    if (squadName) user.squadName = squadName;
    if (squadLevel !== undefined) user.squadLevel = Number(squadLevel);

    await user.save();
    await AppAdminLog.create({
      adminId,
      action: user.isOfficial ? "GRANT_OFFICIAL_BADGE" : "REVOKE_OFFICIAL_BADGE",
      targetUserId,
      details: `Official status: ${user.isOfficial}, Badge Type: ${user.officialBadgeType}, Title: ${user.officialBadgeTitle}, Squad: ${user.squadName}`,
    });

    if (global.io) {
      const userRoom = user._id.toString();
      global.io.to(userRoom).emit("profileUpdate", {
        userId: userRoom,
        isOfficial: user.isOfficial,
        officialBadgeTitle: user.officialBadgeTitle,
        officialBadgeType: user.officialBadgeType,
        squadName: user.squadName,
        squadLevel: user.squadLevel,
      });
    }

    return res.status(200).json({
      status: true,
      message: user.isOfficial
        ? `Official Badge (${user.officialBadgeTitle}) granted to ${user.name}!`
        : `Official Badge revoked from ${user.name}.`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.updateSquad = async (req, res) => {
  try {
    const { adminId, targetUserId, squadName, squadLevel } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (squadName) user.squadName = squadName;
    if (squadLevel !== undefined) user.squadLevel = Number(squadLevel);
    await user.save();

    return res.status(200).json({
      status: true,
      message: `Squad updated to ${user.squadName} (Lv.${user.squadLevel}) for ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignDressup = async (req, res) => {
  try {
    const { adminId, targetUserId, dressupId } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.dressups) user.dressups = ["casual_tank"];
    if (!user.dressups.includes(dressupId)) {
      user.dressups.push(dressupId);
    }
    user.currentDressup = dressupId;

    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "ASSIGN_DRESSUP",
      targetUserId,
      details: `Dressup: ${dressupId}`,
    });

    return res.status(200).json({
      status: true,
      message: `Dressup outfit (${dressupId}) assigned to ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.updateLevels = async (req, res) => {
  try {
    const { adminId, targetUserId, level, wealthLevel, guardianLevel, charmLevel, honorLevel, honorPoints } = req.body;
    if (!(await verifyAppAdmin(adminId))) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (level !== undefined) user.level = Number(level);
    if (wealthLevel !== undefined) user.wealthLevel = Number(wealthLevel);
    if (guardianLevel !== undefined) user.guardianLevel = Number(guardianLevel);
    if (charmLevel !== undefined) user.charmLevel = Number(charmLevel);
    if (honorLevel !== undefined) user.honorLevel = Number(honorLevel);
    if (honorPoints !== undefined) user.honorPoints = Number(honorPoints);

    await user.save();
    await AppAdminLog.create({
      adminId,
      action: "UPDATE_LEVELS",
      targetUserId,
      details: `Level: ${user.level}, Wealth: ${user.wealthLevel}, Charm: ${user.charmLevel}, Guardian: ${user.guardianLevel}`,
    });

    return res.status(200).json({
      status: true,
      message: `Levels updated for ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

