const User = require("../user/user.model");

const MAX_SEATS_CAP = 30;
const NORMAL_USER_MAX_SEATS = 10;

const ROOM_PREMIUM_PLANS = {
  day: { key: "day", label: "Daily Premium (15 & 25 Mics)", diamonds: 50, days: 1, maxMics: 25 },
  week: { key: "week", label: "Weekly Premium (15 & 25 Mics)", diamonds: 300, days: 7, maxMics: 25 },
  month: { key: "month", label: "Monthly Premium (15 & 25 Mics)", diamonds: 700, days: 30, maxMics: 25 },
};

const VIP_ECONOMY = {
  NORMAL_COIN_TO_DIAMOND: 1, // 1 Normal Coin = 1 Diamond
  VIP_COIN_TO_DIAMOND: 10, // 1 VIP Coin = 10 Diamonds
  STAR_TO_DIAMOND: 100, // 1 VIP Star = 100 Diamonds
};

const ROOM_ENTER_PERMISSIONS = [
  "Everyone",
  "Followers Only",
  "VIP Only",
  "Non-VIP Only",
  "Girls Only",
  "Request to Enter",
];

const MIC_PERMISSIONS = [
  "Everyone",
  "Followers Only",
  "Invite Only",
  "Admin & Host Only",
];

const VALID_MODES = ["chat", "music", "videoRoom", "truthDare", "pk"];

function effectiveVipLevel(userOrLevel) {
  if (typeof userOrLevel === "number") return Math.max(0, Math.floor(userOrLevel));
  if (!userOrLevel) return 0;
  const lvl = Number(userOrLevel.vipLevel || 0);
  if (lvl > 0) return Math.min(16, Math.floor(lvl));
  return userOrLevel.isVip === true ? 1 : 0;
}

/**
 * Normal user: 10 Room Admins.
 * VIP 1+: starts at 12 and adds +2 per VIP upgrade up to 25 max.
 */
function getMaxRoomAdminsForVip(vipLevel = 0) {
  const vip = effectiveVipLevel(vipLevel);
  if (vip <= 0) return 10;
  return Math.min(25, 10 + vip * 2);
}

/**
 * Seat limits combining VIP tier + Room Premium:
 * - Normal (no premium): 10 seats max
 * - Room Premium active: 25 seats (unlocks 15 & 25 mic options)
 * - VIP 1: 15 seats free (25 with Room Premium)
 * - VIP 2..4: 20 seats free (25 with Room Premium)
 * - VIP 5..9: 25 seats free ("All mics")
 * - VIP 10..16: 30 seats free ("Unlimited seats / All mics")
 */
function getMaxMicsForPolicy({ vipLevel = 0, roomLevel = 1, hasRoomPremium = false } = {}) {
  const vip = effectiveVipLevel(vipLevel);
  let maxMics = NORMAL_USER_MAX_SEATS;
  if (vip >= 10) {
    maxMics = MAX_SEATS_CAP;
  } else if (vip >= 5) {
    maxMics = 25;
  } else if (vip >= 2) {
    maxMics = 20;
  } else if (vip === 1) {
    maxMics = 15;
  }
  if (hasRoomPremium && maxMics < 25) {
    maxMics = 25;
  }
  // Never regress below room level progress either
  const lv = Number(roomLevel) || 1;
  if (lv >= 4 && maxMics < 10) maxMics = 10;
  return Math.min(MAX_SEATS_CAP, maxMics);
}

function getMaxMicsForLevel(roomLevel = 1, vipLevel = 0, hasRoomPremium = false) {
  return getMaxMicsForPolicy({ vipLevel, roomLevel, hasRoomPremium });
}

/**
 * Room background picture quota:
 * - Normal (VIP 0): 0 custom pictures (built-in default presets only)
 * - VIP 1: 10 custom pictures (+10 per room level above 1)
 * - VIP 2..9: 20 base (+10 per room level above 1)
 * - VIP 10..16: Unlimited (-1)
 */
function getRoomThemePictureLimit(vipLevel = 0, roomLevel = 1) {
  const vip = effectiveVipLevel(vipLevel);
  const rLv = Math.max(1, Number(roomLevel) || 1);
  if (vip <= 0) return 0;
  if (vip >= 10) return -1; // unlimited
  const base = vip === 1 ? 10 : 20;
  return base + (rLv - 1) * 10;
}

/**
 * Profile image & video upload change quotas per VIP tier:
 * - VIP 0..3: 5 profile photos, video disabled unless VIP 10+
 * - VIP 4..9: 10 profile photos
 * - VIP 10: 15 photos, 10 profile videos
 * - VIP 11..15: 20 / 30 / 40 / 50 / 60 photos & videos
 * - VIP 16: Unlimited (-1)
 */
function getProfileMediaLimits(vipLevel = 0) {
  const vip = effectiveVipLevel(vipLevel);
  if (vip >= 16) return { photoLimit: -1, videoLimit: -1, canDeleteRecoverCount: 3 };
  if (vip === 15) return { photoLimit: 60, videoLimit: 60, canDeleteRecoverCount: 0 };
  if (vip === 14) return { photoLimit: 50, videoLimit: 50, canDeleteRecoverCount: 0 };
  if (vip === 13) return { photoLimit: 40, videoLimit: 40, canDeleteRecoverCount: 0 };
  if (vip === 12) return { photoLimit: 30, videoLimit: 30, canDeleteRecoverCount: 0 };
  if (vip === 11) return { photoLimit: 20, videoLimit: 20, canDeleteRecoverCount: 0 };
  if (vip === 10) return { photoLimit: 15, videoLimit: 10, canDeleteRecoverCount: 0 };
  if (vip >= 4) return { photoLimit: 10, videoLimit: 0, canDeleteRecoverCount: 0 };
  return { photoLimit: 5, videoLimit: 0, canDeleteRecoverCount: 0 };
}

function getSoulmateMaxSlots(vipLevel = 0) {
  const vip = effectiveVipLevel(vipLevel);
  if (vip >= 7) return 9;
  if (vip >= 4) return 6;
  return 3;
}

function matchPermissionKey(listOrMap, rawValue) {
  if (!rawValue) return null;
  const keys = Array.isArray(listOrMap) ? listOrMap : Object.keys(listOrMap);
  const target = rawValue.toString().trim().toLowerCase();
  return keys.find((k) => k.toLowerCase() === target) || null;
}

function canUseEnterPermission(permission, vipLevel = 0) {
  const key = matchPermissionKey(ROOM_ENTER_PERMISSIONS, permission) || "Everyone";
  if (key === "Everyone") return { allowed: true, key };
  const vip = effectiveVipLevel(vipLevel);
  if (vip >= 1) return { allowed: true, key };
  return {
    allowed: false,
    key,
    message: `Room enter filter "${key}" is a VIP feature. Normal rooms are open to Everyone!`,
  };
}

function getRequiredLevelForEnterPermission(permission) {
  const key = matchPermissionKey(ROOM_ENTER_PERMISSIONS, permission) || "Everyone";
  return key === "Everyone" ? 0 : 1; // returns min VIP needed cleanly
}

function getRequiredLevelForMicPermission(permission) {
  const key = matchPermissionKey(MIC_PERMISSIONS, permission) || "Everyone";
  if (key === "Admin & Host Only") return 1;
  return 1;
}

function normalizeMicCount(requestedCount, roomLevel = 1, vipLevel = 0, hasRoomPremium = false) {
  const maxForPolicy = getMaxMicsForPolicy({ vipLevel, roomLevel, hasRoomPremium });
  const parsed = Number(requestedCount);
  if (!Number.isFinite(parsed) || parsed < 1) return Math.min(NORMAL_USER_MAX_SEATS, maxForPolicy);
  return Math.max(1, Math.min(MAX_SEATS_CAP, maxForPolicy, Math.floor(parsed)));
}

function resizeSeatsArray(seats = [], micCount = 10) {
  const capped = Math.max(1, Math.min(MAX_SEATS_CAP, Number(micCount) || 10));
  const next = Array.isArray(seats) ? [...seats] : [];
  while (next.length < capped) {
    next.push({
      userId: null,
      uniqueId: null,
      agoraUID: null,
      name: null,
      profileImage: null,
      isMuted: false,
      isVideoMuted: false,
      isLocked: false,
      seatIndex: next.length,
    });
  }
  while (next.length > capped) {
    next.pop();
  }
  return next;
}

function getVipTierSummary(vipLevel = 0) {
  const vip = effectiveVipLevel(vipLevel);
  const media = getProfileMediaLimits(vip);
  return {
    vipLevel: vip,
    maxAdmins: getMaxRoomAdminsForVip(vip),
    maxMicsFree: getMaxMicsForPolicy({ vipLevel: vip }),
    themePictureLimit: getRoomThemePictureLimit(vip, 1),
    profilePhotoLimit: media.photoLimit,
    profileVideoLimit: media.videoLimit,
    soulmateSlots: getSoulmateMaxSlots(vip),
    freeRoomLockDays: vip >= 10 ? -1 : (vip >= 6 ? 7 : 0),
    idDeleteRecoverLimit: media.canDeleteRecoverCount,
    noSubscriptionNeeded: vip >= 16,
    hideDiamondsShowStars: vip === 1,
    giftingDiamondRange: vip >= 3 ? { min: 5, max: 3000 } : null,
  };
}

async function syncUserRoomProgress(userId, liveUser) {
  if (!userId || !liveUser) return;
  try {
    await User.findByIdAndUpdate(userId, {
      roomLevel: liveUser.roomLevel || 1,
      roomExp: liveUser.roomExp ?? 150,
      roomTargetExp: liveUser.roomTargetExp || 5250,
    });
  } catch (err) {
    console.log("syncUserRoomProgress error:", err.message);
  }
}

module.exports = {
  MAX_SEATS_CAP,
  NORMAL_USER_MAX_SEATS,
  ROOM_PREMIUM_PLANS,
  VIP_ECONOMY,
  ROOM_ENTER_PERMISSIONS,
  MIC_PERMISSIONS,
  VALID_MODES,
  effectiveVipLevel,
  getMaxRoomAdminsForVip,
  getMaxMicsForLevel,
  getMaxMicsForPolicy,
  getRoomThemePictureLimit,
  getProfileMediaLimits,
  getSoulmateMaxSlots,
  getVipTierSummary,
  canUseEnterPermission,
  getRequiredLevelForEnterPermission,
  getRequiredLevelForMicPermission,
  normalizeMicCount,
  resizeSeatsArray,
  matchPermissionKey,
  syncUserRoomProgress,
};
