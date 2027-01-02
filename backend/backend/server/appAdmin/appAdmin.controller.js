const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const LiveUser = require("../liveUser/liveUser.model");
const ChatTopic = require("../chatTopic/chatTopic.model");
const Chat = require("../chat/chat.model");
const AppAdminLog = require("./appAdminLog.model");
const AppAdminEmail = require("./appAdminEmail.model");
const History = require("../history/history.model");
const Notification = require("../notification/notification.model");
const notificationUtil = require("../../util/notification");
const moment = require("moment");
const {
  OWNER_EMAIL,
  FULL_OWNER_EMAILS,
  CO_ADMIN_UNIQUE_IDS,
  CO_ADMIN_USER_IDS,
  CO_ADMIN_EMAILS,
  FULL_ACCESS_PERMISSIONS,
  FULL_ACCESS_LIMITS,
  DEFAULT_LIMITED_PERMISSIONS,
  DEFAULT_LIMITED_LIMITS,
  isPrimaryOwnerEmail,
  isPrimaryOwnerUser,
  isOwnerEmail,
  isOwnerUser,
  isCoAdminEmail,
  isCoAdminUser,
  normalizePermissions,
  normalizeLimits,
  scopePermissionsAndLimits,
  checkAndConsumeDailyCoinMintLimit,
  resolveAppAdminContext,
  transferOwnedRewards,
} = require("./roleAccess.helper");

const ownerDeniedResponse = (res, message = "You do not have permission for this action.") =>
  res.status(403).json({ status: false, message });

function hasPermission(ctx, permKey) {
  if (!ctx || !ctx.isAdmin) return false;
  if (ctx.hasFullAdminAccess) return true;
  return Boolean(ctx.permissions && ctx.permissions[permKey]);
}

function escapeRegExp(str) {
  return String(str).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

async function resolveRequestAdmin(req, fallbackAdminId) {
  if (req && req.admin) {
    if (req.admin.isBlock === true) {
      return {
        adminId: req.admin._id,
        user: null,
        isAdmin: false,
        isOwner: false,
        isPrimaryOwner: false,
        isCoAdmin: false,
        hasFullAdminAccess: false,
        canManageAdmins: false,
        permissions: normalizePermissions({}, { ...DEFAULT_LIMITED_PERMISSIONS, canManageUsers: false, canManageRooms: false, canBanUsers: false }),
        limits: normalizeLimits({}, { maxCoinMintPerDay: 0, maxCoinTransfer: 0, maxDiamondTransfer: 0 }),
      };
    }
    const roleNum = Number(req.admin.role);
    const isSuper = roleNum === 0;
    const isSysAdmin = roleNum === 0 || roleNum === 1;
    return {
      adminId: req.admin._id,
      user: req.admin,
      isAdmin: isSysAdmin,
      isOwner: isSuper,
      isPrimaryOwner: isSuper,
      isCoAdmin: false,
      hasFullAdminAccess: isSuper,
      canManageAdmins: isSuper,
      permissions: isSuper ? { ...FULL_ACCESS_PERMISSIONS } : normalizePermissions({}),
      limits: isSuper ? { ...FULL_ACCESS_LIMITS } : normalizeLimits({}),
    };
  }
  const actorId = req && req.user && req.user._id ? req.user._id : fallbackAdminId;
  const ctx = await resolveAppAdminContext(actorId);
  return { ...ctx, adminId: actorId };
}

function isProtectedUserTarget(ctx, targetUser) {
  if (!targetUser) return false;
  if (isPrimaryOwnerUser(targetUser) && !isPrimaryOwnerUser(ctx.user)) return true;
  if (!ctx.isOwner && isOwnerUser(targetUser)) return true;
  if (!ctx.hasFullAdminAccess && isCoAdminUser(targetUser)) return true;
  return false;
}

// Check admin status for App
exports.checkAdminStatus = async (req, res) => {
  try {
    const actorUserId = req.user ? req.user._id : (req.admin ? req.admin._id : req.query.userId);
    const email = (req.user || req.admin) ? null : req.query.email;
    let isAdmin = false;
    let isOwner = false;
    let isPrimaryOwner = false;
    let isCoAdmin = false;
    let hasFullAccess = false;
    let canManageAdmins = false;
    let permissions = { ...DEFAULT_LIMITED_PERMISSIONS };
    let limits = { ...DEFAULT_LIMITED_LIMITS };
    let user = null;

    if (actorUserId || req.admin) {
      const ctx = await resolveRequestAdmin(req, actorUserId);
      user = ctx.user;
      isAdmin = ctx.isAdmin;
      isOwner = ctx.isOwner;
      isPrimaryOwner = Boolean(ctx.isPrimaryOwner || isPrimaryOwnerUser(ctx.user));
      isCoAdmin = ctx.isCoAdmin;
      hasFullAccess = ctx.hasFullAdminAccess;
      canManageAdmins = ctx.canManageAdmins;
      permissions = ctx.permissions || permissions;
      limits = ctx.limits || limits;
    }

    if (!user && email) {
      const emailNorm = email.toLowerCase().trim();
      user = await User.findOne({ email: { $regex: new RegExp(`^${escapeRegExp(emailNorm)}$`, "i") } });
      if (user) {
        const ctx = await resolveAppAdminContext(user._id);
        user = ctx.user;
        isAdmin = ctx.isAdmin;
        isOwner = ctx.isOwner;
        isPrimaryOwner = Boolean(ctx.isPrimaryOwner || isPrimaryOwnerUser(ctx.user));
        isCoAdmin = ctx.isCoAdmin;
        hasFullAccess = ctx.hasFullAdminAccess;
        canManageAdmins = ctx.canManageAdmins;
        permissions = ctx.permissions || permissions;
        limits = ctx.limits || limits;
      } else {
        isPrimaryOwner = isPrimaryOwnerEmail(emailNorm);
        const revokedDoc = !isPrimaryOwner
          ? await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: true }).lean()
          : null;
        if (!revokedDoc) {
          isOwner = isOwnerEmail(emailNorm);
          isCoAdmin = !isOwner && isCoAdminEmail(emailNorm);
          hasFullAccess = isOwner || isCoAdmin;
          const emailExists = await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: { $ne: true } });
          const sysAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
          isAdmin = Boolean(isOwner || isCoAdmin || emailExists || sysAdmin);
          if (hasFullAccess) {
            permissions = { ...FULL_ACCESS_PERMISSIONS };
            limits = { ...FULL_ACCESS_LIMITS };
            canManageAdmins = true;
          } else if (emailExists) {
            permissions = normalizePermissions(emailExists.permissions);
            limits = normalizeLimits(emailExists.limits);
            canManageAdmins = Boolean(permissions.canManageAdmins);
          } else {
            canManageAdmins = false;
          }
        }
      }
    }

    return res.status(200).json({
      status: true,
      isAdmin,
      isOwner,
      isPrimaryOwner,
      isCoAdmin,
      hasFullAccess,
      canManageAdmins,
      permissions,
      limits,
      ownerEmail: OWNER_EMAIL,
      ownerEmails: Array.from(FULL_OWNER_EMAILS),
      coAdminEmails: Array.from(CO_ADMIN_EMAILS),
      balance: user
        ? {
            diamond: user.diamond || 0,
            coin: user.coin || 0,
            purchasedFrames: user.purchasedFrames || [],
            purchasedAnimations: user.purchasedAnimations || [],
            purchasedChatBubbles: user.purchasedChatBubbles || [],
          }
        : null,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getMyInventory = async (req, res) => {
  try {
    const ctx = await resolveRequestAdmin(req, req.query.adminId);
    if (!ctx.isAdmin || !ctx.user) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    return res.status(200).json({
      status: true,
      isOwner: ctx.isOwner,
      isCoAdmin: ctx.isCoAdmin,
      hasFullAccess: ctx.hasFullAdminAccess,
      canManageAdmins: ctx.canManageAdmins,
      permissions: ctx.permissions,
      limits: ctx.limits,
      balance: {
        diamond: ctx.user.diamond || 0,
        coin: ctx.user.coin || 0,
        purchasedFrames: ctx.user.purchasedFrames || [],
        purchasedAnimations: ctx.user.purchasedAnimations || [],
        purchasedChatBubbles: ctx.user.purchasedChatBubbles || [],
      },
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getUsers = async (req, res) => {
  try {
    const { search } = req.query;
    const ctx = await resolveRequestAdmin(req, req.query.adminId);
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    const baseAnd = [{ _id: { $ne: ctx.user._id } }];
    if (!ctx.isOwner) {
      baseAnd.push({ email: { $nin: Array.from(FULL_OWNER_EMAILS) } });
    }
    if (!ctx.hasFullAdminAccess) {
      baseAnd.push({
        uniqueId: { $nin: Array.from(CO_ADMIN_UNIQUE_IDS) },
        email: { $nin: Array.from(CO_ADMIN_EMAILS) },
      });
    }
    const baseFilter = baseAnd.length === 1 ? baseAnd[0] : { $and: baseAnd };

    let query = baseFilter;
    if (search) {
      const escapedSearch = escapeRegExp(String(search).trim());
      const orConds = [
        { name: { $regex: escapedSearch, $options: "i" } },
        { email: { $regex: escapedSearch, $options: "i" } },
        { mobileNumber: { $regex: escapedSearch, $options: "i" } },
      ];
      if (!isNaN(search)) {
        orConds.push({ uniqueId: Number(search) });
        orConds.push({ roomNumber: Number(search) });
      }
      query = { $and: [...baseAnd, { $or: orConds }] };
    }

    const users = await User.find(query)
      .populate("agentId", "name uniqueId email")
      .sort({ createdAt: -1 })
      .limit(100);
    return res.status(200).json({
      status: true,
      message: "Success",
      users,
      isOwner: ctx.isOwner,
      isCoAdmin: ctx.isCoAdmin,
      hasFullAccess: ctx.hasFullAdminAccess,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.toggleBlockUser = async (req, res) => {
  try {
    const { targetUserId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    if (!hasPermission(ctx, "canBanUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to ban or block users.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });
    if (isProtectedUserTarget(ctx, user)) {
      return ownerDeniedResponse(res, "Cannot block a protected super admin account.");
    }

    user.isBlock = !user.isBlock;
    await user.save();
    await AppAdminLog.create({
      adminId,
      action: user.isBlock ? "BLOCK_USER" : "UNBLOCK_USER",
      targetUserId,
    });
    return res.status(200).json({
      status: true,
      message: user.isBlock ? "User blocked successfully" : "User unblocked successfully",
      user,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.deleteUser = async (req, res) => {
  try {
    const { targetUserId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    if (!hasPermission(ctx, "canBanUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to delete users.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });
    if (isProtectedUserTarget(ctx, user)) {
      return ownerDeniedResponse(res, "Cannot delete a protected super admin account.");
    }

    user.isDeleted = true;
    user.deletedAt = new Date();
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
    const { targetUserId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    if (!hasPermission(ctx, "canBanUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to recover users.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isDeleted = false;
    user.deletedAt = null;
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
    const {
      targetUserId,
      name,
      idName,
      uniqueId,
      mobileNumber,
      email,
      bio,
      coin,
      diamond,
      level,
      roomLevel,
      roomName,
      roomNumber,
      wealthLevel,
      charmLevel,
      guardianLevel,
    } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }

    // Enforce granular permissions for user, room, and coin/diamond edits
    const touchingCoins = coin !== undefined || diamond !== undefined;
    const touchingVip = req.body.isVip !== undefined || req.body.vipLevel !== undefined;
    const touchingRoom = roomLevel !== undefined || roomName !== undefined || roomNumber !== undefined;
    const touchingUserProfile =
      name !== undefined ||
      idName !== undefined ||
      uniqueId !== undefined ||
      mobileNumber !== undefined ||
      email !== undefined ||
      bio !== undefined ||
      level !== undefined ||
      wealthLevel !== undefined ||
      charmLevel !== undefined ||
      guardianLevel !== undefined;

    if (touchingCoins && !hasPermission(ctx, "canManageCoins")) {
      return ownerDeniedResponse(res, "You do not have permission to modify Coins or Diamonds.");
    }
    if (touchingVip && !ctx.hasFullAdminAccess) {
      return ownerDeniedResponse(res, "Limited Admins cannot modify VIP status.");
    }
    if (touchingRoom && !hasPermission(ctx, "canManageRooms")) {
      return ownerDeniedResponse(res, "You do not have permission to manage Rooms.");
    }
    if (touchingUserProfile && !hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to edit User details.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });
    if (isProtectedUserTarget(ctx, user)) {
      return ownerDeniedResponse(res, "Cannot modify a protected super admin account.");
    }

    if (touchingCoins && !ctx.hasFullAdminAccess) {
      const limits = normalizeLimits(ctx.limits);
      if (coin !== undefined && limits.maxCoinTransfer >= 0) {
        const delta = Math.abs(Number(coin) - Number(user.coin || 0));
        if (delta > limits.maxCoinTransfer) {
          return ownerDeniedResponse(res, `Coin change (${delta}) exceeds your maxCoinTransfer limit (${limits.maxCoinTransfer}).`);
        }
      }
      if (diamond !== undefined && limits.maxDiamondTransfer >= 0) {
        const delta = Math.abs(Number(diamond) - Number(user.diamond || 0));
        if (delta > limits.maxDiamondTransfer) {
          return ownerDeniedResponse(res, `Diamond change (${delta}) exceeds your maxDiamondTransfer limit (${limits.maxDiamondTransfer}).`);
        }
      }
    }

    if (uniqueId !== undefined && String(uniqueId).trim() !== "") {
      const parsedUid = Number(uniqueId);
      if (isNaN(parsedUid) || parsedUid <= 0) {
        return res.status(200).json({ status: false, message: "Invalid numeric ID number." });
      }
      if (parsedUid !== user.uniqueId) {
        const clash = await User.findOne({ uniqueId: parsedUid, _id: { $ne: user._id } }).select("_id");
        if (clash) {
          return res.status(200).json({ status: false, message: `ID number ${parsedUid} is already taken.` });
        }
        user.uniqueId = parsedUid;
      }
    }

    if (name !== undefined) user.name = name;
    if (idName !== undefined) user.idName = idName;
    if (mobileNumber !== undefined) user.mobileNumber = mobileNumber;
    if (email !== undefined) user.email = String(email).trim();
    if (bio !== undefined) user.bio = bio;
    if (level !== undefined) user.level = Math.max(1, Number(level) || 1);
    if (wealthLevel !== undefined) user.wealthLevel = Math.max(1, Number(wealthLevel) || 1);
    if (charmLevel !== undefined) user.charmLevel = Math.max(1, Number(charmLevel) || 1);
    if (guardianLevel !== undefined) user.guardianLevel = Math.max(0, Number(guardianLevel) || 0);
    if (roomLevel !== undefined) user.roomLevel = Math.max(1, Number(roomLevel) || 1);
    if (roomName !== undefined) user.roomName = roomName;
    if (roomNumber !== undefined && String(roomNumber).trim() !== "") {
      const parsedRoomNo = Number(roomNumber);
      if (!isNaN(parsedRoomNo) && parsedRoomNo > 0) user.roomNumber = parsedRoomNo;
    }

    if (hasPermission(ctx, "canManageCoins")) {
      if (coin !== undefined) user.coin = Number(coin);
      if (diamond !== undefined) user.diamond = Number(diamond);
    }

    await user.save();

    // Sync room properties to any live room document for this host
    if (roomLevel !== undefined || roomName !== undefined || roomNumber !== undefined) {
      const liveSet = {};
      if (roomLevel !== undefined) liveSet.roomLevel = user.roomLevel;
      if (roomName !== undefined) {
        liveSet.roomName = user.roomName;
        liveSet.roomTitle = user.roomName;
      }
      if (roomNumber !== undefined && user.roomNumber) liveSet.roomNumber = user.roomNumber;
      await LiveUser.updateMany({ userId: user._id }, { $set: liveSet });
      if (global.io) {
        global.io.emit("roomDetailsUpdated", {
          userId: user._id.toString(),
          roomLevel: user.roomLevel,
          roomName: user.roomName,
          roomNumber: user.roomNumber,
        });
      }
    }

    await AppAdminLog.create({
      adminId,
      action: "UPDATE_USER",
      targetUserId,
      details: `Updated Name:${user.name}, UID:${user.uniqueId}, Level:${user.level}, RoomLv:${user.roomLevel}`,
    });

    if (global.io && hasPermission(ctx, "canManageCoins") && (coin !== undefined || diamond !== undefined)) {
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

// Read-only Inbox Inspection for App Admins
exports.getUserInbox = async (req, res) => {
  try {
    const { targetUserId, topicId } = req.query;
    const ctx = await resolveRequestAdmin(req, req.query.adminId);
    if (!ctx.isAdmin || !hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to inspect user inboxes.");
    }
    if (!targetUserId) {
      return res.status(400).json({ status: false, message: "targetUserId is required" });
    }

    const targetUser = await User.findById(targetUserId).select("name uniqueId email mobileNumber level roomLevel");
    if (!targetUser) {
      return res.status(200).json({ status: false, message: "User not found" });
    }
    if (isProtectedUserTarget(ctx, targetUser)) {
      return ownerDeniedResponse(res, "Cannot inspect a protected super admin account's inbox.");
    }

    if (topicId) {
      const topic = await ChatTopic.findById(topicId).lean();
      if (!topic || (String(topic.senderId) !== String(targetUserId) && String(topic.receiverId) !== String(targetUserId))) {
        return res.status(403).json({ status: false, message: "Conversation does not belong to this user." });
      }
      const messages = await Chat.find({ topicId }).sort({ createdAt: -1 }).limit(100).lean();
      return res.status(200).json({
        status: true,
        targetUser,
        messages: messages.reverse(),
      });
    }

    const topics = await ChatTopic.find({
      $or: [{ senderId: targetUserId }, { receiverId: targetUserId }],
    })
      .populate("senderId", "name uniqueId profileImage email")
      .populate("receiverId", "name uniqueId profileImage email")
      .populate("chat")
      .sort({ updatedAt: -1 })
      .limit(50)
      .lean();

    const threads = topics.map((t) => {
      const isSenderTarget = t.senderId && String(t.senderId._id) === String(targetUserId);
      const peer = isSenderTarget ? t.receiverId : t.senderId;
      return {
        topicId: t._id,
        peer: peer || { name: "Unknown User", uniqueId: "N/A" },
        lastMessage: t.chat ? t.chat.message || "[Media/Gift]" : "No messages",
        lastMessageDate: t.chat ? t.chat.date || t.updatedAt : t.updatedAt,
        updatedAt: t.updatedAt,
      };
    });

    return res.status(200).json({ status: true, targetUser, threads });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Transfer Diamonds, Coins, or Owned Backpack Rewards FROM Admin's Own Balance ONLY
exports.transferOwnBalance = async (req, res) => {
  try {
    const { targetUserId, diamondAmount, coinAmount, rewardType, rewardId, reason } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    if (!ctx.hasFullAdminAccess) {
      const limits = normalizeLimits(ctx.limits);
      const dAmt = Math.max(0, Math.floor(Number(diamondAmount) || 0));
      const cAmt = Math.max(0, Math.floor(Number(coinAmount) || 0));
      if (limits.maxCoinTransfer >= 0 && cAmt > limits.maxCoinTransfer) {
        return ownerDeniedResponse(res, `Coin transfer (${cAmt}) exceeds your maxCoinTransfer limit (${limits.maxCoinTransfer}).`);
      }
      if (limits.maxDiamondTransfer >= 0 && dAmt > limits.maxDiamondTransfer) {
        return ownerDeniedResponse(res, `Diamond transfer (${dAmt}) exceeds your maxDiamondTransfer limit (${limits.maxDiamondTransfer}).`);
      }
    }
    const result = await transferOwnedRewards({
      senderId: adminId,
      targetUserId,
      diamondAmount,
      coinAmount,
      rewardType,
      rewardId,
      actionPrefix: "ADMIN_OWN",
      reason,
    });
    return res.status(result.statusCode).json(result);
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignFrame = async (req, res) => {
  try {
    const { targetUserId, frameId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to assign frames.");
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
    const { targetUserId, skinId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageRooms")) {
      return ownerDeniedResponse(res, "You do not have permission to grant room skins.");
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

// Add / Remove / List Admins (Owner & Authorized Co-Admin 17616714)
// Added admins always get Limited Admin access only; Co-Admin cannot replace/remove Owner or self Co-Admin role.
exports.addAdminEmail = async (req, res) => {
  try {
    const { email, permissions: rawPermissions, limits: rawLimits, label } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.canManageAdmins) {
      return ownerDeniedResponse(res, "You do not have permission to assign Admin access.");
    }
    if (!email || !email.includes("@")) {
      return res.status(400).json({ status: false, message: "Valid email is required" });
    }
    const callerIsPrimaryOwner = isPrimaryOwnerUser(ctx.user);
    const emailNorm = email.toLowerCase().trim();
    if (isPrimaryOwnerEmail(emailNorm)) {
      return res.status(403).json({ status: false, message: "Cannot modify the Primary Owner email." });
    }
    if (!callerIsPrimaryOwner && isOwnerEmail(emailNorm)) {
      return res.status(403).json({ status: false, message: "Only Primary Owner can modify Full Owner accounts." });
    }
    if (!ctx.isOwner && isCoAdminEmail(emailNorm)) {
      return res.status(403).json({ status: false, message: "Restricted: You cannot modify or replace your Co-Admin tier." });
    }

    const scoped = scopePermissionsAndLimits({
      requestedPermissions: rawPermissions,
      requestedLimits: rawLimits,
      callerCtx: ctx,
    });
    if (scoped.error) {
      return res.status(403).json({ status: false, message: scoped.error });
    }

    const assignedLabel =
      callerIsPrimaryOwner && FULL_OWNER_EMAILS.has(emailNorm)
        ? "Owner / Full Access"
        : callerIsPrimaryOwner && CO_ADMIN_EMAILS.has(emailNorm)
          ? "Co-Admin"
          : (label && String(label).trim()) || "Limited Admin";

    const finalPermissions =
      assignedLabel === "Owner / Full Access" || assignedLabel === "Co-Admin"
        ? { ...FULL_ACCESS_PERMISSIONS }
        : scoped.permissions;
    const finalLimits =
      assignedLabel === "Owner / Full Access" || assignedLabel === "Co-Admin"
        ? { ...FULL_ACCESS_LIMITS }
        : scoped.limits;

    const doc = await AppAdminEmail.findOneAndUpdate(
      { email: emailNorm },
      {
        $set: {
          email: emailNorm,
          label: assignedLabel,
          addedBy: adminId,
          permissions: finalPermissions,
          limits: finalLimits,
          revokedByPrimaryOwner: false,
          revokedAt: null,
        },
      },
      { upsert: true, new: true }
    );

    const userSet = { isAppAdmin: true, adminRevokedByOwner: false };
    if (assignedLabel === "Owner / Full Access" || assignedLabel === "Co-Admin") {
      userSet.isAdmin = true;
    }
    await User.updateMany(
      { email: { $regex: new RegExp(`^${escapeRegExp(emailNorm)}$`, "i") } },
      { $set: userSet }
    );
    return res.status(200).json({
      status: true,
      message: `${assignedLabel} access granted to ${emailNorm}!`,
      adminEmail: doc,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.updateAdminPermissions = async (req, res) => {
  try {
    const { email, targetUserId, permissions: rawPermissions, limits: rawLimits, label } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.canManageAdmins) {
      return ownerDeniedResponse(res, "You do not have permission to update Admin permissions.");
    }

    let targetUser = null;
    if (targetUserId) {
      targetUser = await User.findById(targetUserId).select("_id email uniqueId name");
    }
    const emailNorm = email
      ? String(email).toLowerCase().trim()
      : targetUser && targetUser.email
        ? String(targetUser.email).toLowerCase().trim()
        : "";

    if (!emailNorm || !emailNorm.includes("@")) {
      return res.status(400).json({ status: false, message: "Valid admin email is required." });
    }

    const callerIsPrimaryOwner = isPrimaryOwnerUser(ctx.user);
    if (isPrimaryOwnerEmail(emailNorm) || isPrimaryOwnerUser(targetUser)) {
      return res.status(403).json({ status: false, message: "Cannot modify Primary Owner permissions." });
    }
    if (!callerIsPrimaryOwner && (isOwnerEmail(emailNorm) || isOwnerUser(targetUser))) {
      return res.status(403).json({ status: false, message: "Only Primary Owner can modify Full Owner permissions." });
    }
    if (!ctx.isOwner && (isCoAdminEmail(emailNorm) || isCoAdminUser(targetUser))) {
      return res.status(403).json({ status: false, message: "Restricted: You cannot modify Co-Admin permissions." });
    }
    if (ctx.user && ctx.user.email && ctx.user.email.toLowerCase().trim() === emailNorm && !ctx.isOwner) {
      return res.status(403).json({ status: false, message: "You cannot modify your own permissions." });
    }

    const scoped = scopePermissionsAndLimits({
      requestedPermissions: rawPermissions,
      requestedLimits: rawLimits,
      callerCtx: ctx,
    });
    if (scoped.error) {
      return res.status(403).json({ status: false, message: scoped.error });
    }

    const setFields = {
      email: emailNorm,
      permissions: scoped.permissions,
      limits: scoped.limits,
      revokedByPrimaryOwner: false,
      revokedAt: null,
    };
    if (label !== undefined && String(label).trim()) {
      setFields.label = String(label).trim();
    }

    const updatedDoc = await AppAdminEmail.findOneAndUpdate(
      { email: emailNorm },
      { $set: setFields, $setOnInsert: { addedBy: adminId } },
      { upsert: true, new: true }
    );

    await AppAdminLog.create({
      adminId,
      action: "UPDATE_ADMIN_PERMISSIONS",
      targetUserId: targetUser ? targetUser._id : undefined,
      details: `Updated permissions/limits for ${emailNorm}`,
    });

    return res.status(200).json({
      status: true,
      message: `Permissions updated for ${emailNorm}!`,
      adminEmail: updatedDoc,
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.removeAdminEmail = async (req, res) => {
  try {
    const { email, targetUserId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.canManageAdmins) {
      return ownerDeniedResponse(res, "Limited Admins cannot revoke Admin access.");
    }

    const callerIsPrimaryOwner = isPrimaryOwnerUser(ctx.user);
    let targetUser = null;
    if (targetUserId) {
      targetUser = await User.findById(targetUserId).select("_id email uniqueId name");
    }

    const emailNorm = email
      ? String(email).toLowerCase().trim()
      : targetUser && targetUser.email
        ? String(targetUser.email).toLowerCase().trim()
        : "";

    if (!emailNorm && !targetUser) {
      return res.status(400).json({ status: false, message: "Target admin email or user ID is required." });
    }

    if (isPrimaryOwnerEmail(emailNorm) || isPrimaryOwnerUser(targetUser)) {
      return res.status(403).json({ status: false, message: "Cannot remove the Primary Owner email." });
    }

    if (!callerIsPrimaryOwner) {
      if (isOwnerEmail(emailNorm) || isOwnerUser(targetUser)) {
        return res.status(403).json({
          status: false,
          message: "Restricted: Only the Primary Owner can remove Owner-level Admins.",
        });
      }
      if (
        !ctx.isOwner &&
        (isCoAdminEmail(emailNorm) ||
          isCoAdminUser(targetUser) ||
          (ctx.user && ctx.user.email && ctx.user.email.toLowerCase().trim() === emailNorm))
      ) {
        return res.status(403).json({
          status: false,
          message: "Restricted: You cannot remove or replace Co-Admin accounts.",
        });
      }
    }

    const revokedIds = new Set();
    if (targetUser) {
      revokedIds.add(targetUser._id.toString());
      await User.updateOne(
        { _id: targetUser._id },
        { $set: { isAppAdmin: false, isAdmin: false, adminRevokedByOwner: true } }
      );
    }

    if (emailNorm) {
      const emailRegex = new RegExp(`^${escapeRegExp(emailNorm)}$`, "i");
      const matchedUsers = await User.find({ email: { $regex: emailRegex } }).select("_id");
      for (const u of matchedUsers) {
        revokedIds.add(u._id.toString());
      }
      await User.updateMany(
        { email: { $regex: emailRegex } },
        { $set: { isAppAdmin: false, isAdmin: false, adminRevokedByOwner: true } }
      );
      await Admin.deleteMany({ email: { $regex: emailRegex } });

      if (FULL_OWNER_EMAILS.has(emailNorm) || CO_ADMIN_EMAILS.has(emailNorm)) {
        await AppAdminEmail.findOneAndUpdate(
          { email: emailNorm },
          {
            $set: {
              email: emailNorm,
              label: "Revoked by Owner",
              revokedByPrimaryOwner: true,
              revokedAt: new Date(),
            },
          },
          { upsert: true, new: true }
        );
      } else {
        await AppAdminEmail.deleteOne({ email: emailNorm });
      }
    }

    if (global.io) {
      for (const uid of revokedIds) {
        global.io.to(uid).emit("adminRevoked", { userId: uid, revokedBy: adminId });
      }
    }

    await AppAdminLog.create({
      adminId,
      action: "REVOKE_ADMIN_ACCESS",
      targetUserId: targetUser ? targetUser._id : undefined,
      details: `Revoked admin access for ${emailNorm || (targetUser ? targetUser._id.toString() : "unknown")}`,
    });

    const displayTarget = emailNorm || (targetUser && targetUser.name) || "admin";
    return res.status(200).json({ status: true, message: `Admin access revoked for ${displayTarget}!` });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.listAdmins = async (req, res) => {
  try {
    const ctx = await resolveRequestAdmin(req, req.query.adminId);
    if (!ctx.canManageAdmins) {
      return ownerDeniedResponse(res, "Limited Admins cannot view or manage the Admin directory.");
    }
    const configuredDocs = await AppAdminEmail.find({ revokedByPrimaryOwner: { $ne: true } }).sort({ createdAt: -1 }).lean();
    const byEmail = new Map();
    const configuredEmails = configuredDocs.map((doc) => {
      const em = String(doc.email || "").toLowerCase().trim();
      const isProtected = isOwnerEmail(em) || isCoAdminEmail(em);
      const perms = isProtected ? { ...FULL_ACCESS_PERMISSIONS } : normalizePermissions(doc.permissions);
      const lims = isProtected ? { ...FULL_ACCESS_LIMITS } : normalizeLimits(doc.limits);
      const enriched = { ...doc, permissions: perms, limits: lims };
      if (em) byEmail.set(em, enriched);
      return enriched;
    });

    const rawAdmins = await User.find({
      isAppAdmin: true,
      adminRevokedByOwner: { $ne: true },
    })
      .select("name email uniqueId profileImage isAppAdmin")
      .lean();
    const appAdmins = rawAdmins.map((adm) => {
      const em = String(adm.email || "").toLowerCase().trim();
      const isProtected = isOwnerEmail(em) || isCoAdminUser(adm);
      const emailCfg = em ? byEmail.get(em) : null;
      return {
        ...adm,
        permissions: isProtected
          ? { ...FULL_ACCESS_PERMISSIONS }
          : normalizePermissions(emailCfg && emailCfg.permissions),
        limits: isProtected
          ? { ...FULL_ACCESS_LIMITS }
          : normalizeLimits(emailCfg && emailCfg.limits),
      };
    });

    return res.status(200).json({
      status: true,
      configuredEmails,
      appAdmins,
      isPrimaryOwner: isPrimaryOwnerUser(ctx.user),
      callerPermissions: ctx.permissions,
      callerLimits: ctx.limits,
      ownerEmail: OWNER_EMAIL,
      ownerEmails: Array.from(FULL_OWNER_EMAILS),
      coAdminEmails: Array.from(CO_ADMIN_EMAILS),
    });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message });
  }
};

exports.listAdminEmails = exports.listAdmins;

// ----------------- AGENT MANAGEMENT -----------------
exports.getAgents = async (req, res) => {
  try {
    const ctx = await resolveRequestAdmin(req, req.query.adminId);
    if (!hasPermission(ctx, "canManageAgencies")) {
      return ownerDeniedResponse(res, "You do not have permission to manage Agencies.");
    }

    const agents = await User.find({ isAgent: true })
      .select("name email uniqueId profileImage isAgent isBlock diamond coin createdAt")
      .sort({ createdAt: -1 })
      .lean();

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
    const { targetUserId, uniqueId, email } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageAgencies")) {
      return ownerDeniedResponse(res, "You do not have permission to designate Agencies.");
    }

    let user = null;
    if (targetUserId) {
      user = await User.findById(targetUserId);
    } else if (uniqueId) {
      user = await User.findOne({ uniqueId: Number(uniqueId) });
    } else if (email) {
      user = await User.findOne({ email: { $regex: new RegExp(`^${escapeRegExp(String(email).trim())}$`, "i") } });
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
      details: `Designated user ${user.name} (${user.uniqueId}) as Agency Transfer ID`,
    });

    return res.status(200).json({ status: true, message: `User ${user.name} is now in Agencies!`, user });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.removeAgent = async (req, res) => {
  try {
    const { targetUserId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageAgencies")) {
      return ownerDeniedResponse(res, "You do not have permission to remove Agencies.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    user.isAgent = false;
    await user.save();
    await User.updateMany({ agentId: user._id }, { $set: { agentId: null } });

    await AppAdminLog.create({
      adminId,
      action: "REMOVE_AGENT",
      targetUserId: user._id,
      details: `Revoked agency transfer privileges for ${user.name}`,
    });

    return res.status(200).json({ status: true, message: `Agency privileges revoked for ${user.name}` });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.assignUserToAgent = async (req, res) => {
  try {
    const { targetUserId, agentId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageAgencies")) {
      return ownerDeniedResponse(res, "You do not have permission to assign users to Agencies.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });

    if (agentId) {
      const agent = await User.findById(agentId);
      if (!agent || !agent.isAgent) {
        return res.status(200).json({ status: false, message: "Selected agency does not exist or is invalid" });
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

// ----------------- FULL-ADMIN VIP / COIN MINTING / BADGE / DRESSUP -----------------
exports.assignVipFrame = async (req, res) => {
  try {
    const { targetUserId, frameId, vipLevel, days } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to transfer or grant VIP.");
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
    const { targetUserId, coinAmount, diamondAmount, reason } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageCoins")) {
      return ownerDeniedResponse(res, "You do not have permission to create/mint Coins or Diamonds. You can only transfer from your own ID balance.");
    }

    const addCoins = Number(coinAmount) || 0;
    const addDiamonds = Number(diamondAmount) || 0;

    if (addCoins <= 0 && addDiamonds <= 0) {
      return res.status(200).json({ status: false, message: "Please specify coins or diamonds to credit." });
    }

    if (!ctx.hasFullAdminAccess) {
      const limits = normalizeLimits(ctx.limits);
      if (limits.maxCoinTransfer >= 0 && addCoins > limits.maxCoinTransfer) {
        return ownerDeniedResponse(res, `Coin credit (${addCoins}) exceeds your maxCoinTransfer limit (${limits.maxCoinTransfer}).`);
      }
      if (limits.maxDiamondTransfer >= 0 && addDiamonds > limits.maxDiamondTransfer) {
        return ownerDeniedResponse(res, `Diamond credit (${addDiamonds}) exceeds your maxDiamondTransfer limit (${limits.maxDiamondTransfer}).`);
      }
      if (addCoins > 0) {
        const mintCheck = await checkAndConsumeDailyCoinMintLimit(ctx, addCoins);
        if (!mintCheck.allowed) {
          return ownerDeniedResponse(res, mintCheck.message);
        }
      }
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
      details: `Approved +${addCoins} Coins, +${addDiamonds} Diamonds. Reason: ${reason || "Direct Owner Credit"}`,
    });

    const parts = [];
    if (addCoins > 0) parts.push(`+${addCoins} Coins`);
    if (addDiamonds > 0) parts.push(`+${addDiamonds} Diamonds`);
    const creditTitle = "💎 Account Credited!";
    const creditMsg = `🎉 Admin credited ${parts.join(" and ")} to your account!`;

    try {
      await Notification.create({
        receiverId: user._id,
        userId: adminId || null,
        type: 4,
        title: creditTitle,
        message: creditMsg,
      });
    } catch (_) {}

    if (user.fcm_token) {
      notificationUtil.sendFCMNotification(user.fcm_token, creditTitle, creditMsg).catch(() => {});
    }

    if (global.io) {
      const userRoom = user._id.toString();
      global.io.to(userRoom).emit("balanceUpdated", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
        creditedCoins: addCoins,
        creditedDiamonds: addDiamonds,
        message: creditMsg,
      });
      global.io.to(userRoom).emit("walletUpdate", {
        userId: userRoom,
        coin: user.coin,
        diamond: user.diamond,
      });
      global.io.to(userRoom).emit("currencyReceived", {
        senderName: "Admin",
        type: addDiamonds > 0 && addCoins > 0 ? "Diamonds & Coins" : (addCoins > 0 ? "Coins" : "Diamonds"),
        amount: addDiamonds > 0 ? addDiamonds : addCoins,
        message: creditMsg,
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
    const { targetUserId, isOfficial, officialBadgeTitle, officialBadgeType, squadName, squadLevel } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to assign Official Badges.");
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
    const { targetUserId, squadName, squadLevel } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    if (!hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to update Official Squads.");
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
    const { targetUserId, dressupId } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to grant Dressups.");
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
    const {
      targetUserId,
      level,
      roomLevel,
      wealthLevel,
      guardianLevel,
      charmLevel,
      honorLevel,
      honorPoints,
    } = req.body;
    const ctx = await resolveRequestAdmin(req, req.body.adminId);
    const adminId = ctx.adminId;
    if (!ctx.isAdmin) {
      return res.status(403).json({ status: false, message: "Unauthorized access" });
    }
    const touchingUserLevels =
      level !== undefined ||
      wealthLevel !== undefined ||
      guardianLevel !== undefined ||
      charmLevel !== undefined ||
      honorLevel !== undefined ||
      honorPoints !== undefined;
    if (roomLevel !== undefined && !hasPermission(ctx, "canManageRooms")) {
      return ownerDeniedResponse(res, "You do not have permission to update Room Levels.");
    }
    if (touchingUserLevels && !hasPermission(ctx, "canManageUsers")) {
      return ownerDeniedResponse(res, "You do not have permission to update User Levels.");
    }

    const user = await User.findById(targetUserId);
    if (!user) return res.status(200).json({ status: false, message: "User not found" });
    if (isProtectedUserTarget(ctx, user)) {
      return ownerDeniedResponse(res, "Cannot modify a protected super admin account.");
    }

    if (level !== undefined) user.level = Math.max(1, Number(level) || 1);
    if (roomLevel !== undefined) user.roomLevel = Math.max(1, Number(roomLevel) || 1);
    if (wealthLevel !== undefined) user.wealthLevel = Math.max(1, Number(wealthLevel) || 1);
    if (guardianLevel !== undefined) user.guardianLevel = Math.max(0, Number(guardianLevel) || 0);
    if (charmLevel !== undefined) user.charmLevel = Math.max(1, Number(charmLevel) || 1);
    if (honorLevel !== undefined) user.honorLevel = Math.max(1, Number(honorLevel) || 1);
    if (honorPoints !== undefined) user.honorPoints = Math.max(0, Number(honorPoints) || 0);

    await user.save();

    if (roomLevel !== undefined) {
      await LiveUser.updateMany({ userId: user._id }, { $set: { roomLevel: user.roomLevel } });
      if (global.io) {
        global.io.emit("roomDetailsUpdated", {
          userId: user._id.toString(),
          roomLevel: user.roomLevel,
        });
      }
    }

    await AppAdminLog.create({
      adminId,
      action: "UPDATE_LEVELS",
      targetUserId,
      details: `Level: ${user.level}, RoomLevel: ${user.roomLevel}, Wealth: ${user.wealthLevel}, Charm: ${user.charmLevel}`,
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
