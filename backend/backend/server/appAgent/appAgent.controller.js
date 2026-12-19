const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");

// Helper to verify if requester is a designated Agent
const verifyAppAgent = async (agentId) => {
  if (!agentId) return null;
  const agent = await User.findById(agentId);
  if (!agent) return null;

  if (agent.isAgent === true) return agent;

  // Fallback: check if linked to Admin with role 2 (Agent)
  if (agent.email) {
    const emailNorm = agent.email.toLowerCase().trim();
    const sysAgent = await Admin.findOne({ email: emailNorm, role: 2 });
    if (sysAgent) {
      agent.isAgent = true;
      await agent.save();
      return agent;
    }
  }

  return null;
};

// Check Agent Status
exports.checkAgentStatus = async (req, res) => {
  try {
    const { userId } = req.query;
    const agent = await verifyAppAgent(userId);
    if (!agent) {
      return res.status(200).json({ status: true, isAgent: false });
    }

    const assignedCount = await User.countDocuments({ agentId: agent._id });
    const liveCount = await User.countDocuments({ agentId: agent._id, isLive: true });

    return res.status(200).json({
      status: true,
      isAgent: true,
      agent: {
        _id: agent._id,
        name: agent.name,
        email: agent.email,
        uniqueId: agent.uniqueId,
        profileImage: agent.profileImage,
        assignedCount,
        liveCount,
      },
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Get only the users assigned to this agent
exports.getMyUsers = async (req, res) => {
  try {
    const { agentId, search } = req.query;
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    let query = { agentId: agent._id };
    if (search) {
      query.$or = [
        { name: { $regex: search, $options: "i" } },
        { email: { $regex: search, $options: "i" } },
      ];
      if (!isNaN(search)) {
        query.$or.push({ uniqueId: Number(search) });
      }
    }

    const users = await User.find(query)
      .select("name email uniqueId profileImage coin diamond level isLive isOnline isBlock isVip vipLevel currentFrame followers following receivedGiftCount receivedGiftDiamonds receivedGiftCoins totalGiftEarnings createdAt")
      .sort({ createdAt: -1 });

    return res.status(200).json({
      status: true,
      message: "Success",
      users,
      totalCount: users.length,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Live Monitoring for Agent's assigned hosts
exports.getLiveMonitoring = async (req, res) => {
  try {
    const { agentId } = req.query;
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    // Find all users assigned to this agent
    const assignedUsers = await User.find({ agentId: agent._id })
      .select("name email uniqueId profileImage isLive isOnline diamond coin channel liveStreamingId receivedGiftCount totalGiftEarnings")
      .lean();

    const liveHosts = [];
    const onlineUsers = [];
    const offlineUsers = [];

    for (const u of assignedUsers) {
      if (u.isLive) {
        let liveDetails = null;
        if (u.liveStreamingId) {
          liveDetails = await LiveStreamingHistory.findById(u.liveStreamingId)
            .select("duration user count channel createdAt")
            .lean();
        }
        liveHosts.push({
          ...u,
          liveDetails: liveDetails || { channel: u.channel, duration: "Active" },
        });
      } else if (u.isOnline) {
        onlineUsers.push(u);
      } else {
        offlineUsers.push(u);
      }
    }

    return res.status(200).json({
      status: true,
      summary: {
        totalAssigned: assignedUsers.length,
        liveCount: liveHosts.length,
        onlineCount: onlineUsers.length,
        offlineCount: offlineUsers.length,
      },
      liveHosts,
      onlineUsers,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Edit Profile Details of Assigned User (STRICT: Cannot approve or modify coins/diamonds)
exports.updateAssignedUser = async (req, res) => {
  try {
    const { agentId, targetUserId, name, bio, gender, age, dob } = req.body;
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    // STRICT CHECK: Agents are NOT allowed to approve or modify coins/diamonds
    if (req.body.coin !== undefined || req.body.diamond !== undefined) {
      return res.status(403).json({
        status: false,
        message: "Permission Denied: Agents cannot approve or alter coins and diamonds. Only Admins possess coin approval authority.",
      });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    // Verify user belongs to this agency
    if (!user.agentId || user.agentId.toString() !== agent._id.toString()) {
      return res.status(403).json({ status: false, message: "Access Denied: This user is not assigned under your agency." });
    }

    if (name !== undefined) user.name = name;
    if (bio !== undefined) user.bio = bio;
    if (gender !== undefined) user.gender = gender;
    if (age !== undefined) user.age = Number(age);
    if (dob !== undefined) user.dob = dob;

    await user.save();

    return res.status(200).json({
      status: true,
      message: `User ${user.name} profile updated successfully by Agency!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Provide Frame to Assigned User
exports.assignFrame = async (req, res) => {
  try {
    const { agentId, targetUserId, frameId } = req.body;
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.agentId || user.agentId.toString() !== agent._id.toString()) {
      return res.status(403).json({ status: false, message: "Access Denied: This user is not assigned under your agency." });
    }

    if (!user.purchasedFrames) user.purchasedFrames = [];
    if (!user.purchasedFrames.includes(frameId)) {
      user.purchasedFrames.push(frameId);
    }
    user.currentFrame = frameId;
    await user.save();

    return res.status(200).json({
      status: true,
      message: `Frame assigned to ${user.name} successfully!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Assign VIP Badge/Frame to Assigned User
exports.assignVipBadge = async (req, res) => {
  try {
    const { agentId, targetUserId, vipLevel, frameId, days } = req.body;
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (!user.agentId || user.agentId.toString() !== agent._id.toString()) {
      return res.status(403).json({ status: false, message: "Access Denied: This user is not assigned under your agency." });
    }

    user.isVip = true;
    user.vipLevel = Number(vipLevel) || 1;

    const expiryDays = Number(days) || 30;
    const expiry = new Date();
    expiry.setDate(expiry.getDate() + expiryDays);
    user.vipExpiry = expiry;

    if (frameId) {
      if (!user.purchasedFrames) user.purchasedFrames = [];
      if (!user.purchasedFrames.includes(frameId)) {
        user.purchasedFrames.push(frameId);
      }
      user.currentFrame = frameId;
      user.currentPendant = frameId;
    }

    await user.save();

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
      message: `VIP Badge (Level ${user.vipLevel}) granted to ${user.name}!`,
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
