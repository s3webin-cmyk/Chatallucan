const User = require("../user/user.model");

const MAX_SEATS_CAP = 10;

const ROOM_ENTER_PERMISSION_LEVELS = {
  Everyone: 1,
  "Followers Only": 2,
  "VIP Only": 3,
  "Request to Enter": 4,
};

const MIC_PERMISSION_LEVELS = {
  Everyone: 1,
  "Followers Only": 2,
  "Invite Only": 3,
  "Admin & Host Only": 4,
};

const VALID_MODES = ["chat", "music", "videoRoom", "truthDare", "pk"];

function getMaxMicsForLevel(roomLevel = 1) {
  const lv = Number(roomLevel) || 1;
  if (lv >= 4) return 10;
  if (lv === 3) return 8;
  if (lv === 2) return 6;
  return 4;
}

function getMaxRoomAdminsForVip(vipLevel = 0) {
  const vip = Math.max(0, Number(vipLevel) || 0);
  if (vip <= 0) return 5; // Normal non-VIP host limit
  if (vip <= 2) return 8;
  if (vip <= 4) return 12;
  return 15; // VIP 5+
}

function getRequiredLevelForMics(micCount = 4) {
  const c = Math.max(1, Math.min(MAX_SEATS_CAP, Number(micCount) || 4));
  if (c <= 4) return 1;
  if (c <= 6) return 2;
  if (c <= 8) return 3;
  return 4;
}

function matchPermissionKey(map, rawValue) {
  if (!rawValue) return null;
  const target = rawValue.toString().trim().toLowerCase();
  return Object.keys(map).find((k) => k.toLowerCase() === target) || null;
}

function getRequiredLevelForEnterPermission(permission) {
  const key = matchPermissionKey(ROOM_ENTER_PERMISSION_LEVELS, permission);
  return key ? ROOM_ENTER_PERMISSION_LEVELS[key] : 1;
}

function getRequiredLevelForMicPermission(permission) {
  const key = matchPermissionKey(MIC_PERMISSION_LEVELS, permission);
  return key ? MIC_PERMISSION_LEVELS[key] : 1;
}

function normalizeMicCount(requestedCount, roomLevel = 1) {
  const maxForLevel = getMaxMicsForLevel(roomLevel);
  const parsed = Number(requestedCount);
  if (!Number.isFinite(parsed) || parsed < 1) return maxForLevel;
  return Math.max(1, Math.min(MAX_SEATS_CAP, maxForLevel, Math.floor(parsed)));
}

function resizeSeatsArray(seats = [], micCount = 4) {
  const capped = Math.max(1, Math.min(MAX_SEATS_CAP, Number(micCount) || 4));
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
  ROOM_ENTER_PERMISSION_LEVELS,
  MIC_PERMISSION_LEVELS,
  VALID_MODES,
  getMaxMicsForLevel,
  getMaxRoomAdminsForVip,
  getRequiredLevelForMics,
  matchPermissionKey,
  getRequiredLevelForEnterPermission,
  getRequiredLevelForMicPermission,
  normalizeMicCount,
  resizeSeatsArray,
  syncUserRoomProgress,
};
