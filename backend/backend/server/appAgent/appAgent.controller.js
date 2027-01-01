const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const AppAdminLog = require("../appAdmin/appAdminLog.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");
const { transferOwnedRewards } = require("../appAdmin/roleAccess.helper");

function escapeRegExp(str) {
  return String(str).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function resolveActorAgentId(req, fallbackId) {
  if (req.user && req.user._id) return req.user._id;
  if (req.admin && req.admin._id) return req.admin._id;
  return fallbackId;
}

// Helper to verify if requester is a designated Agent / Agency Transfer ID
const verifyAppAgent = async (agentId) => {
  if (!agentId) return null;
  const agent = await User.findById(agentId);
  if (!agent || agent.isBlock || agent.isDeleted) return null;

  if (agent.isAgent === true) return agent;

  if (agent.email) {
    const emailNorm = agent.email.toLowerCase().trim();
    const sysAgent = await Admin.findOne({ email: emailNorm, role: 2, isBlock: { $ne: true } });
    if (sysAgent) {
      agent.isAgent = true;
      await agent.save();
      return agent;
    }
  }

  return null;
};

// Check Agent Status + Own Transferable Balance
exports.checkAgentStatus = async (req, res) => {
  try {
    const userId = resolveActorAgentId(req, req.query.userId);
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
        diamond: agent.diamond || 0,
        coin: agent.coin || 0,
        purchasedFrames: agent.purchasedFrames || [],
        purchasedAnimations: agent.purchasedAnimations || [],
        purchasedChatBubbles: agent.purchasedChatBubbles || [],
        assignedCount,
        liveCount,
      },
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Search users for Diamond & Reward transfer ONLY
exports.searchUsersForTransfer = async (req, res) => {
  try {
    const { search } = req.query;
    const agentId = resolveActorAgentId(req, req.query.agentId);
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    let query = { _id: { $ne: agent._id } };
    if (search && String(search).trim().length > 0) {
      const term = String(search).trim();
      const escapedTerm = escapeRegExp(term);
      const orConds = [
        { name: { $regex: escapedTerm, $options: "i" } },
        { email: { $regex: escapedTerm, $options: "i" } },
      ];
      if (!isNaN(term)) {
        orConds.push({ uniqueId: Number(term) });
      }
      query = { $and: [{ _id: { $ne: agent._id } }, { $or: orConds }] };
    }

    const users = await User.find(query)
      .select("name email uniqueId profileImage diamond coin level isVip vipLevel currentFrame")
      .sort({ createdAt: -1 })
      .limit(80)
      .lean();

    return res.status(200).json({
      status: true,
      users,
      agentBalance: {
        diamond: agent.diamond || 0,
        coin: agent.coin || 0,
        purchasedFrames: agent.purchasedFrames || [],
        purchasedAnimations: agent.purchasedAnimations || [],
        purchasedChatBubbles: agent.purchasedChatBubbles || [],
      },
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Transfer Diamonds or Owned Rewards strictly from this Agency ID's own balance
exports.transferToUser = async (req, res) => {
  try {
    const { targetUserId, diamondAmount, coinAmount, rewardType, rewardId, reason } = req.body;
    const agentId = resolveActorAgentId(req, req.body.agentId);
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    const result = await transferOwnedRewards({
      senderId: agent._id,
      targetUserId,
      diamondAmount,
      coinAmount,
      rewardType,
      rewardId,
      actionPrefix: "AGENT_OWN",
      reason: reason || "Agency Diamond/Reward Transfer",
    });

    return res.status(result.statusCode).json(result);
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getTransferHistory = async (req, res) => {
  try {
    const agentId = resolveActorAgentId(req, req.query.agentId);
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    const logs = await AppAdminLog.find({
      adminId: agent._id,
      action: "AGENT_OWN_SELF_TRANSFER",
    })
      .populate("targetUserId", "name uniqueId profileImage email")
      .sort({ createdAt: -1 })
      .limit(80)
      .lean();

    return res.status(200).json({ status: true, logs });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getMyUsers = async (req, res) => {
  try {
    const { search } = req.query;
    const agentId = resolveActorAgentId(req, req.query.agentId);
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    let query = { agentId: agent._id };
    if (search) {
      const escapedSearch = escapeRegExp(String(search).trim());
      query.$or = [
        { name: { $regex: escapedSearch, $options: "i" } },
        { email: { $regex: escapedSearch, $options: "i" } },
      ];
      if (!isNaN(search)) {
        query.$or.push({ uniqueId: Number(search) });
      }
    }

    const users = await User.find(query)
      .select("name email uniqueId profileImage coin diamond level isLive isOnline isBlock isVip vipLevel currentFrame followers following receivedGiftCount receivedGiftDiamonds receivedGiftCoins totalGiftEarnings createdAt")
      .sort({ createdAt: -1 });

    return res.status(200).json({ status: true, message: "Success", users, totalCount: users.length });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getLiveMonitoring = async (req, res) => {
  try {
    const agentId = resolveActorAgentId(req, req.query.agentId);
    const agent = await verifyAppAgent(agentId);
    if (!agent) {
      return res.status(403).json({ status: false, message: "Unauthorized. Agency access required." });
    }

    const assignedUsers = await User.find({ agentId: agent._id })
      .select("name email uniqueId profileImage isLive isOnline diamond coin channel liveStreamingId receivedGiftCount totalGiftEarnings")
      .lean();

    const liveHosts = [];
    const onlineUsers = [];
    for (const u of assignedUsers) {
      if (u.isLive) {
        let liveDetails = null;
        if (u.liveStreamingId) {
          liveDetails = await LiveStreamingHistory.findById(u.liveStreamingId)
            .select("duration user count channel createdAt")
            .lean();
        }
        liveHosts.push({ ...u, liveDetails: liveDetails || { channel: u.channel, duration: "Active" } });
      } else if (u.isOnline) {
        onlineUsers.push(u);
      }
    }

    return res.status(200).json({
      status: true,
      summary: {
        totalAssigned: assignedUsers.length,
        liveCount: liveHosts.length,
        onlineCount: onlineUsers.length,
      },
      liveHosts,
      onlineUsers,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Strictly restricted per user policy: Agencies may only send Diamonds & owned Rewards
exports.updateAssignedUser = async (req, res) => {
  return res.status(403).json({
    status: false,
    message: "Restricted: Agency accounts can only transfer Diamonds and owned Rewards to users.",
  });
};

exports.assignFrame = async (req, res) => {
  return res.status(403).json({
    status: false,
    message: "Restricted: Agency accounts cannot grant free frames. Transfer an owned reward from your balance instead.",
  });
};

exports.assignVipBadge = async (req, res) => {
  return res.status(403).json({
    status: false,
    message: "Restricted: Agency accounts cannot assign VIP badges.",
  });
};
