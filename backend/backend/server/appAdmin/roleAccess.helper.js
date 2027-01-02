const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const AppAdminEmail = require("./appAdminEmail.model");
const AppAdminLog = require("./appAdminLog.model");
const History = require("../history/history.model");
const Notification = require("../notification/notification.model");
const notificationUtil = require("../../util/notification");
const moment = require("moment");

const OWNER_EMAIL = "droy1998dipak@gmail.com";
const FULL_OWNER_EMAILS = new Set([
  OWNER_EMAIL,
  "devenmori@gmail.com",
]);
const CO_ADMIN_UNIQUE_IDS = new Set([17616714]);
const CO_ADMIN_USER_IDS = new Set(["6b2f2c0773d2c263cd22b0ce"]);
const CO_ADMIN_EMAILS = new Set(["p40349150@gmail.com"]);

const PERMISSION_KEYS = [
  "canManageCoins",
  "canManageUsers",
  "canManageAgencies",
  "canManageRooms",
  "canManageAdmins",
  "canBanUsers",
];

const LIMIT_KEYS = [
  "maxCoinMintPerDay",
  "maxCoinTransfer",
  "maxDiamondTransfer",
];

const FULL_ACCESS_PERMISSIONS = {
  canManageCoins: true,
  canManageUsers: true,
  canManageAgencies: true,
  canManageRooms: true,
  canManageAdmins: true,
  canBanUsers: true,
};

const FULL_ACCESS_LIMITS = {
  maxCoinMintPerDay: -1,
  maxCoinTransfer: -1,
  maxDiamondTransfer: -1,
};

const DEFAULT_LIMITED_PERMISSIONS = {
  canManageCoins: false,
  canManageUsers: true,
  canManageAgencies: false,
  canManageRooms: true,
  canManageAdmins: false,
  canBanUsers: true,
};

const DEFAULT_LIMITED_LIMITS = {
  maxCoinMintPerDay: 0,
  maxCoinTransfer: -1,
  maxDiamondTransfer: -1,
};

function normalizePermissions(raw, base = DEFAULT_LIMITED_PERMISSIONS) {
  const src = raw && typeof raw === "object" ? raw : {};
  const out = {};
  for (const key of PERMISSION_KEYS) {
    out[key] = src[key] !== undefined ? Boolean(src[key]) : Boolean(base[key]);
  }
  return out;
}

function normalizeLimits(raw, base = DEFAULT_LIMITED_LIMITS) {
  const src = raw && typeof raw === "object" ? raw : {};
  const out = {};
  for (const key of LIMIT_KEYS) {
    if (src[key] === undefined || src[key] === null || src[key] === "") {
      out[key] = base[key];
    } else {
      const num = Math.floor(Number(src[key]));
      out[key] = Number.isFinite(num) ? Math.max(-1, num) : base[key];
    }
  }
  return out;
}

/**
 * Validates and scopes requested permissions & limits against the caller's own context.
 * Returns { error } if the caller attempts to grant higher permissions/limits than they hold.
 */
function scopePermissionsAndLimits({ requestedPermissions, requestedLimits, callerCtx }) {
  const callerPerms = callerCtx && callerCtx.hasFullAdminAccess
    ? FULL_ACCESS_PERMISSIONS
    : normalizePermissions(callerCtx && callerCtx.permissions);
  const callerLimits = callerCtx && callerCtx.hasFullAdminAccess
    ? FULL_ACCESS_LIMITS
    : normalizeLimits(callerCtx && callerCtx.limits);

  const clampedDefaultPerms = {};
  for (const key of PERMISSION_KEYS) {
    clampedDefaultPerms[key] = Boolean(DEFAULT_LIMITED_PERMISSIONS[key] && callerPerms[key]);
  }
  const perms = normalizePermissions(requestedPermissions, clampedDefaultPerms);

  if (!callerCtx || !callerCtx.hasFullAdminAccess) {
    for (const key of PERMISSION_KEYS) {
      if (perms[key] && !callerPerms[key]) {
        return { error: `Cannot grant permission '${key}' that you do not hold.` };
      }
    }
  }

  const clampedDefaultLimits = {};
  for (const key of LIMIT_KEYS) {
    const defVal = DEFAULT_LIMITED_LIMITS[key];
    const cVal = callerLimits[key];
    if (cVal >= 0 && (defVal < 0 || defVal > cVal)) {
      clampedDefaultLimits[key] = cVal;
    } else {
      clampedDefaultLimits[key] = defVal;
    }
  }
  const limits = normalizeLimits(requestedLimits, clampedDefaultLimits);

  if (!callerCtx || !callerCtx.hasFullAdminAccess) {
    for (const key of LIMIT_KEYS) {
      const callerCap = callerLimits[key];
      const reqCap = limits[key];
      if (callerCap >= 0 && (reqCap < 0 || reqCap > callerCap)) {
        return {
          error: `Cannot grant limit '${key}' (${reqCap < 0 ? "unlimited" : reqCap}) higher than your own limit (${callerCap}).`,
        };
      }
    }
  }

  return { permissions: perms, limits };
}

async function checkAndConsumeDailyCoinMintLimit(ctx, amount) {
  if (!ctx || ctx.hasFullAdminAccess) return { allowed: true };
  const addCoins = Math.max(0, Math.floor(Number(amount) || 0));
  if (addCoins <= 0) return { allowed: true };

  const limits = normalizeLimits(ctx.limits);
  const maxPerDay = limits.maxCoinMintPerDay;
  if (maxPerDay < 0) return { allowed: true };
  if (maxPerDay === 0 || addCoins > maxPerDay) {
    return {
      allowed: false,
      message: `Daily coin mint limit exceeded (max ${maxPerDay} coins/day).`,
    };
  }

  const emailNorm = ctx.user && ctx.user.email ? String(ctx.user.email).toLowerCase().trim() : "";
  if (!emailNorm) {
    return { allowed: false, message: "Admin email record required for daily coin mint tracking." };
  }

  const todayStr = moment().format("YYYY-MM-DD");
  const doc = await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: { $ne: true } });
  if (!doc) {
    return { allowed: false, message: "Admin email configuration not found." };
  }

  const usedToday = doc.dailyCoinMintDate === todayStr ? Number(doc.dailyCoinMintUsed || 0) : 0;
  if (usedToday + addCoins > maxPerDay) {
    const remaining = Math.max(0, maxPerDay - usedToday);
    return {
      allowed: false,
      message: `Daily coin mint limit reached (${usedToday}/${maxPerDay} used today, ${remaining} remaining).`,
    };
  }

  doc.dailyCoinMintUsed = usedToday + addCoins;
  doc.dailyCoinMintDate = todayStr;
  await doc.save();
  return { allowed: true };
}

function isPrimaryOwnerEmail(email) {
  return Boolean(email && String(email).toLowerCase().trim() === OWNER_EMAIL);
}

function isPrimaryOwnerUser(user) {
  return Boolean(user && isPrimaryOwnerEmail(user.email));
}

function isOwnerEmail(email) {
  return Boolean(email && FULL_OWNER_EMAILS.has(String(email).toLowerCase().trim()));
}

function isOwnerUser(user) {
  return Boolean(user && isOwnerEmail(user.email));
}

function isCoAdminEmail(email) {
  return Boolean(email && CO_ADMIN_EMAILS.has(String(email).toLowerCase().trim()));
}

function isCoAdminUser(user) {
  if (!user) return false;
  if (user._id && CO_ADMIN_USER_IDS.has(String(user._id))) return true;
  if (user.uniqueId !== undefined && CO_ADMIN_UNIQUE_IDS.has(Number(user.uniqueId))) return true;
  if (user.email && isCoAdminEmail(user.email)) return true;
  return false;
}

/**
 * Resolves the caller's App Admin / Co-Admin / Owner context from MongoDB.
 * - Owner (droy1998dipak@gmail.com): full access + protected tier
 * - Co-Admin (UID 17616714): full access + can add/remove Limited Admins,
 *   but cannot remove/replace Owner or Co-Admin tier; added admins always get Limited access only.
 * - Any other Admin: Limited Admin access only.
 */
async function resolveAppAdminContext(adminId) {
  const emptyContext = (user = null) => ({
    user,
    isAdmin: false,
    isOwner: false,
    isPrimaryOwner: false,
    isCoAdmin: false,
    hasFullAdminAccess: false,
    canManageAdmins: false,
    permissions: normalizePermissions({}, { ...DEFAULT_LIMITED_PERMISSIONS, canManageUsers: false, canManageRooms: false, canBanUsers: false }),
    limits: normalizeLimits({}, { maxCoinMintPerDay: 0, maxCoinTransfer: 0, maxDiamondTransfer: 0 }),
  });

  if (!adminId) {
    return emptyContext(null);
  }
  const user = await User.findById(adminId);
  if (!user) {
    return emptyContext(null);
  }

  const isPrimaryOwner = isPrimaryOwnerUser(user);
  const emailNormForRevoke = user.email ? String(user.email).toLowerCase().trim() : "";
  if (!isPrimaryOwner) {
    let emailRevoked = false;
    if (emailNormForRevoke) {
      const revokedDoc = await AppAdminEmail.findOne({
        email: emailNormForRevoke,
        revokedByPrimaryOwner: true,
      })
        .select("_id")
        .lean();
      if (revokedDoc) emailRevoked = true;
    }
    if (user.adminRevokedByOwner === true || emailRevoked) {
      if (user.isAppAdmin === true || user.isAdmin === true || user.adminRevokedByOwner !== true) {
        user.isAppAdmin = false;
        user.isAdmin = false;
        user.adminRevokedByOwner = true;
        await user.save();
      }
      return emptyContext(user);
    }
  }

  const isOwner = isOwnerUser(user);
  const isCoAdmin = !isOwner && isCoAdminUser(user);
  if (isOwner || isCoAdmin) {
    if (user.isAppAdmin !== true || user.isAdmin !== true) {
      user.isAppAdmin = true;
      user.isAdmin = true;
      await user.save();
    }
    return {
      user,
      isAdmin: true,
      isOwner,
      isPrimaryOwner,
      isCoAdmin,
      hasFullAdminAccess: true,
      canManageAdmins: true,
      permissions: { ...FULL_ACCESS_PERMISSIONS },
      limits: { ...FULL_ACCESS_LIMITS },
    };
  }

  const emailNorm = user.email ? user.email.toLowerCase().trim() : "";
  const configuredDoc = emailNorm
    ? await AppAdminEmail.findOne({ email: emailNorm, revokedByPrimaryOwner: { $ne: true } })
    : null;

  const buildLimitedContext = (emailDoc) => {
    const permissions = normalizePermissions(emailDoc && emailDoc.permissions);
    const limits = normalizeLimits(emailDoc && emailDoc.limits);
    return {
      user,
      isAdmin: true,
      isOwner: false,
      isPrimaryOwner: false,
      isCoAdmin: false,
      hasFullAdminAccess: false,
      canManageAdmins: Boolean(permissions.canManageAdmins),
      permissions,
      limits,
    };
  };

  if (user.isAppAdmin === true) {
    return buildLimitedContext(configuredDoc);
  }

  if (configuredDoc) {
    user.isAppAdmin = true;
    await user.save();
    return buildLimitedContext(configuredDoc);
  }

  if (emailNorm) {
    const systemAdmin = await Admin.findOne({ email: emailNorm, role: { $in: [0, 1] } });
    if (systemAdmin) {
      user.isAppAdmin = true;
      await user.save();
      return buildLimitedContext(null);
    }
  }

  return emptyContext(user);
}

const REWARD_FIELD_MAP = {
  frame: { arrayField: "purchasedFrames", activeField: "currentFrame", label: "Frame" },
  animation: { arrayField: "purchasedAnimations", activeField: "equippedEntryAnimation", label: "Entrance Animation" },
  bubble: { arrayField: "purchasedChatBubbles", activeField: "chatBubble", label: "Chat Bubble" },
};

function emitWalletSockets(userDoc, extra = {}) {
  if (!global.io || !userDoc) return;
  const userRoom = userDoc._id.toString();
  global.io.to(userRoom).emit("balanceUpdated", {
    userId: userRoom,
    coin: userDoc.coin || 0,
    diamond: userDoc.diamond || 0,
    ...extra,
  });
  global.io.to(userRoom).emit("walletUpdate", {
    userId: userRoom,
    coin: userDoc.coin || 0,
    diamond: userDoc.diamond || 0,
  });
}

/**
 * Atomically transfers Diamonds, Coins, or an owned Backpack Reward
 * ONLY from the sender's own wallet/inventory to the target user.
 */
async function transferOwnedRewards({
  senderId,
  targetUserId,
  diamondAmount = 0,
  coinAmount = 0,
  rewardType = "",
  rewardId = "",
  actionPrefix = "USER",
  reason = "",
}) {
  if (!senderId || !targetUserId) {
    return { statusCode: 400, status: false, message: "Sender and target user IDs are required." };
  }
  if (String(senderId) === String(targetUserId)) {
    return { statusCode: 400, status: false, message: "Cannot transfer to your own account." };
  }

  const dAmt = Math.max(0, Math.floor(Number(diamondAmount) || 0));
  const cAmt = Math.max(0, Math.floor(Number(coinAmount) || 0));
  const rType = String(rewardType || "").toLowerCase().trim();
  const rId = String(rewardId || "").trim();
  const rewardCfg = REWARD_FIELD_MAP[rType] || null;

  if (dAmt <= 0 && cAmt <= 0 && !rewardCfg) {
    return { statusCode: 200, status: false, message: "Enter Diamonds, Coins, or select an owned Reward to send." };
  }
  if (rewardCfg && !rId) {
    return { statusCode: 200, status: false, message: "Select a specific reward item from your backpack." };
  }

  const targetExists = await User.findById(targetUserId).select("_id name uniqueId");
  if (!targetExists) {
    return { statusCode: 200, status: false, message: "Target user not found." };
  }

  let updatedSender = await User.findById(senderId);
  if (!updatedSender) {
    return { statusCode: 403, status: false, message: "Sender account not found." };
  }

  // Atomic balance debit with rollback safety if a later step fails
  let debitedDiamond = 0;
  let debitedCoin = 0;
  if (dAmt > 0 || cAmt > 0) {
    const query = { _id: senderId };
    const inc = {};
    if (dAmt > 0) {
      query.diamond = { $gte: dAmt };
      inc.diamond = -dAmt;
    }
    if (cAmt > 0) {
      query.coin = { $gte: cAmt };
      inc.coin = -cAmt;
    }
    const afterDebit = await User.findOneAndUpdate(query, { $inc: inc }, { new: true });
    if (!afterDebit) {
      return {
        statusCode: 200,
        status: false,
        message: "Insufficient Diamonds or Coins in your own ID balance.",
      };
    }
    updatedSender = afterDebit;
    debitedDiamond = dAmt;
    debitedCoin = cAmt;
  }

  let transferredRewardLabel = null;
  if (rewardCfg) {
    const pullQuery = { _id: senderId, [rewardCfg.arrayField]: rId };
    const afterPull = await User.findOneAndUpdate(
      pullQuery,
      { $pull: { [rewardCfg.arrayField]: rId } },
      { new: true }
    );
    if (!afterPull) {
      // Rollback currency debit if reward check failed
      if (debitedDiamond > 0 || debitedCoin > 0) {
        await User.findByIdAndUpdate(senderId, {
          $inc: { diamond: debitedDiamond, coin: debitedCoin },
        });
      }
      return {
        statusCode: 200,
        status: false,
        message: `You do not own this ${rewardCfg.label} (${rId}) in your backpack.`,
      };
    }
    if (afterPull[rewardCfg.activeField] === rId) {
      afterPull[rewardCfg.activeField] = "";
      await afterPull.save();
    }
    updatedSender = afterPull;
    transferredRewardLabel = `${rewardCfg.label}:${rId}`;
  }

  // Credit target user
  const targetUpdate = {};
  if (debitedDiamond > 0 || debitedCoin > 0) {
    targetUpdate.$inc = {};
    if (debitedDiamond > 0) targetUpdate.$inc.diamond = debitedDiamond;
    if (debitedCoin > 0) targetUpdate.$inc.coin = debitedCoin;
  }
  if (rewardCfg) {
    targetUpdate.$addToSet = { [rewardCfg.arrayField]: rId };
  }
  const updatedTarget = await User.findByIdAndUpdate(targetUserId, targetUpdate, { new: true });

  const nowStr = moment().format("YYYY-MM-DD HH:mm:ss");
  try {
    if (debitedDiamond > 0) {
      await History.create({
        userId: updatedTarget._id,
        otherUserId: updatedSender._id,
        diamond: debitedDiamond,
        type: 2,
        isIncome: true,
        paymentGateway: `${actionPrefix} Transfer`,
        date: nowStr,
      });
    }
    if (debitedCoin > 0) {
      await History.create({
        userId: updatedTarget._id,
        otherUserId: updatedSender._id,
        coin: debitedCoin,
        type: 2,
        isIncome: true,
        paymentGateway: `${actionPrefix} Transfer`,
        date: nowStr,
      });
    }
  } catch (err) {
    console.warn("Transfer history warning:", err.message);
  }

  const summaryParts = [];
  if (debitedDiamond > 0) summaryParts.push(`${debitedDiamond} Diamonds`);
  if (debitedCoin > 0) summaryParts.push(`${debitedCoin} Coins`);
  if (transferredRewardLabel) summaryParts.push(transferredRewardLabel);

  await AppAdminLog.create({
    adminId: updatedSender._id,
    action: `${actionPrefix}_SELF_TRANSFER`,
    targetUserId: updatedTarget._id,
    details: `Transferred ${summaryParts.join(", ")} from own ID. Note: ${reason || "Transfer"}`,
  });

  emitWalletSockets(updatedSender);
  const transferMsg = `Received ${summaryParts.join(", ")} from ${updatedSender.name || "Official"}!`;
  emitWalletSockets(updatedTarget, {
    creditedCoins: debitedCoin,
    creditedDiamonds: debitedDiamond,
    message: transferMsg,
  });

  try {
    await Notification.create({
      receiverId: updatedTarget._id,
      userId: updatedSender._id,
      type: 4,
      title: "💎 Reward / Balance Received!",
      message: transferMsg,
      image: updatedSender.profileImage || "",
    });
  } catch (_) {}

  if (updatedTarget && updatedTarget.fcm_token) {
    notificationUtil.sendFCMNotification(updatedTarget.fcm_token, "💎 Balance Received!", transferMsg).catch(() => {});
  }

  if (global.io && updatedTarget) {
    global.io.to(updatedTarget._id.toString()).emit("currencyReceived", {
      senderName: updatedSender.name || "Official",
      senderImage: updatedSender.profileImage || "",
      type: debitedDiamond > 0 ? "Diamonds" : debitedCoin > 0 ? "Coins" : "Reward",
      amount: debitedDiamond > 0 ? debitedDiamond : debitedCoin,
      message: transferMsg,
    });
  }

  return {
    statusCode: 200,
    status: true,
    message: `Transferred ${summaryParts.join(", ")} to ${updatedTarget.name || "user"}!`,
    senderBalance: {
      diamond: updatedSender.diamond || 0,
      coin: updatedSender.coin || 0,
      purchasedFrames: updatedSender.purchasedFrames || [],
      purchasedAnimations: updatedSender.purchasedAnimations || [],
      purchasedChatBubbles: updatedSender.purchasedChatBubbles || [],
    },
    targetUser: updatedTarget,
  };
}

module.exports = {
  OWNER_EMAIL,
  FULL_OWNER_EMAILS,
  CO_ADMIN_UNIQUE_IDS,
  CO_ADMIN_USER_IDS,
  CO_ADMIN_EMAILS,
  PERMISSION_KEYS,
  LIMIT_KEYS,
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
};
