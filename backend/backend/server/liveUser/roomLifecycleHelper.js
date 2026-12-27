const User = require("../user/user.model");
const LiveView = require("../liveView/liveView.model");

function getRoomKeys(liveUser, extraRoomId = null) {
  const keys = new Set();
  if (extraRoomId) keys.add(extraRoomId.toString());
  if (liveUser?.liveStreamingId) keys.add(liveUser.liveStreamingId.toString());
  if (liveUser?._id) keys.add(liveUser._id.toString());
  return Array.from(keys).filter(Boolean);
}

function getActiveViews(liveUser) {
  const list = Array.isArray(liveUser?.view) ? liveUser.view : [];
  const seen = new Set();
  const active = [];
  for (const v of list) {
    if (!v || v.isAdd === false) continue;
    const uid = v.userId ? v.userId.toString() : "";
    if (!uid || seen.has(uid)) continue;
    seen.add(uid);
    active.push(v);
  }
  return active;
}

/**
 * Returns non-host room admin user IDs from liveUser.admins / liveUser.adminId.
 */
function getNonHostAdminIds(liveUser) {
  const hostId = liveUser?.userId ? liveUser.userId.toString() : "";
  const adminIds = new Set();
  if (Array.isArray(liveUser?.admins)) {
    for (const a of liveUser.admins) {
      if (a && a.toString() !== hostId) adminIds.add(a.toString());
    }
  }
  if (liveUser?.adminId && liveUser.adminId.toString() !== hostId) {
    adminIds.add(liveUser.adminId.toString());
  }
  return Array.from(adminIds);
}

/**
 * Returns non-host Room Admin IDs who are currently active inside this room
 * (present in active viewers, seated on mic, or actively connected via socket in this room).
 */
function getActiveNonHostAdminsInRoom(liveUser, io = null, excludeUserId = null) {
  const nonHostAdmins = getNonHostAdminIds(liveUser);
  if (nonHostAdmins.length === 0) return [];

  const excludeStr = excludeUserId ? excludeUserId.toString() : "";
  const presentUserIds = new Set();

  for (const v of getActiveViews(liveUser)) {
    if (v?.userId) presentUserIds.add(v.userId.toString());
  }
  if (Array.isArray(liveUser?.seats)) {
    for (const s of liveUser.seats) {
      if (s && s.userId) presentUserIds.add(s.userId.toString());
    }
  }

  if (io && io.sockets && io.sockets.adapter && io.sockets.adapter.rooms) {
    const roomKeys = getRoomKeys(liveUser);
    for (const key of roomKeys) {
      const sids = io.sockets.adapter.rooms.get(key);
      if (!sids) continue;
      for (const sid of sids) {
        const sock = io.sockets.sockets.get(sid);
        if (!sock) continue;
        try {
          const qObj = sock.handshake?.query?.obj
            ? JSON.parse(sock.handshake.query.obj)
            : null;
          const uid = (qObj?.showUserRoom || sock.handshake?.query?.globalRoom || "").toString();
          if (uid) presentUserIds.add(uid);
        } catch (_) {}
      }
    }
  }

  return nonHostAdmins.filter((id) => id !== excludeStr && presentUserIds.has(id));
}

/**
 * Keeps the LiveUser room alive under active non-host Admin supervision when the Host exits.
 */
async function markHostOfflineKeepRoom(liveUser, { activeAdmins, io = null, extraRoomId = null } = {}) {
  const hostId = liveUser.userId ? liveUser.userId.toString() : "";
  liveUser.isHostOffline = true;
  if (Array.isArray(activeAdmins) && activeAdmins.length > 0) {
    liveUser.adminId = activeAdmins[0];
  }

  if (Array.isArray(liveUser.view)) {
    for (const v of liveUser.view) {
      if (v && v.userId && v.userId.toString() === hostId) {
        v.isAdd = false;
      }
    }
    liveUser.markModified("view");
  }

  if (Array.isArray(liveUser.seats)) {
    let seatsChanged = false;
    for (let i = 0; i < liveUser.seats.length; i++) {
      const s = liveUser.seats[i];
      if (s && s.userId && s.userId.toString() === hostId) {
        liveUser.seats[i] = {
          ...(s.toObject ? s.toObject() : s),
          userId: null,
          name: null,
          image: null,
          frame: "",
          uniqueId: "",
          agoraUid: null,
          isMute: false,
          isMuted: false,
        };
        seatsChanged = true;
      }
    }
    if (seatsChanged) liveUser.markModified("seats");
  }

  await liveUser.save();

  if (hostId) {
    await User.findByIdAndUpdate(hostId, { isLive: false, isBusy: false });
    if (liveUser.liveStreamingId) {
      await LiveView.deleteMany({ userId: hostId, liveStreamingId: liveUser.liveStreamingId });
    }
  }

  const keys = getRoomKeys(liveUser, extraRoomId);
  const activeViews = getActiveViews(liveUser);
  if (io) {
    for (const key of keys) {
      io.in(key).emit("hostOfflineStatus", {
        liveStreamingId: liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : key,
        mongoId: liveUser._id.toString(),
        isHostOffline: true,
        activeAdmins: activeAdmins || [],
        message: "The host has left. The room remains live under Admin supervision.",
      });
      io.in(key).emit("view", activeViews);
      if (Array.isArray(liveUser.seats)) {
        io.in(key).emit("seatUpdate", liveUser.seats);
      }
    }
  }
}

async function closeAndDeleteRoom(liveUser, { io = null, extraRoomId = null, message = "The room has been ended." } = {}) {
  if (liveUser && (liveUser.isPermanentAdminRoom === true || liveUser.isFamilyRoom === true)) {
    // Persistent continuous admin rooms and family audio rooms are never deleted by room-exit flows.
    liveUser.isHostOffline = true;
    await liveUser.save();
    const keys = getRoomKeys(liveUser, extraRoomId);
    const activeViews = getActiveViews(liveUser);
    if (io) {
      for (const key of keys) {
        io.in(key).emit("view", activeViews);
        if (Array.isArray(liveUser.seats)) {
          io.in(key).emit("seatUpdate", liveUser.seats);
        }
      }
    }
    return;
  }
  const keys = getRoomKeys(liveUser, extraRoomId);
  if (liveUser?.userId) {
    await User.findByIdAndUpdate(liveUser.userId, { isLive: false, isBusy: false });
  }
  await liveUser.deleteOne();

  if (io) {
    for (const key of keys) {
      io.in(key).emit("roomEnded", {
        liveStreamingId: key,
        message,
      });
      io.emit("roomClosedGlobally", {
        liveStreamingId: key,
      });
    }
  }
}

module.exports = {
  getRoomKeys,
  getActiveViews,
  getNonHostAdminIds,
  getActiveNonHostAdminsInRoom,
  markHostOfflineKeepRoom,
  closeAndDeleteRoom,
};
