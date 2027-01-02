console.log("LOADING SOCKET.JS...");
const moment = require("moment");

//mongoose
const mongoose = require("mongoose");

//import model
const User = require("./server/user/user.model");
const LiveView = require("./server/liveView/liveView.model");
const LiveStreamingHistory = require("./server/liveStreamingHistory/liveStreamingHistory.model");
const LiveUser = require("./server/liveUser/liveUser.model");
const ChatTopic = require("./server/chatTopic/chatTopic.model");
const History = require("./server/history/history.model");
const Chat = require("./server/chat/chat.model");
const Gift = require("./server/gift/gift.model");
const Notification = require("./server/notification/notification.model");
const Follow = require("./server/follow/follow.model");
const Family = require("./server/family/family.model");
const Block = require("./server/block/block.model");
const PKBattle = require("./server/pkBattle/pkBattle.model");
const Setting = require("./server/setting/setting.model");
const {
  MAX_SEATS_CAP,
  effectiveVipLevel,
  getMaxRoomAdminsForVip,
  getMaxMicsForLevel,
  getMaxMicsForPolicy,
  normalizeMicCount,
  resizeSeatsArray,
  syncUserRoomProgress,
} = require("./server/liveUser/roomLevelRules");
const RoomPremium = require("./server/roomPremium/roomPremium.model");

const {
  getRoomKeys,
  getActiveViews,
  getActiveNonHostAdminsInRoom,
  markHostOfflineKeepRoom,
  closeAndDeleteRoom,
} = require("./server/liveUser/roomLifecycleHelper");

const SEAT_APPROVAL_TTL_MS = 5 * 60 * 1000;
const ROOM_ENTRY_TTL_MS = 20 * 60 * 1000;
const approvedSeatJoins = new Map();
const approvedRoomEntries = new Map();
const roomMediaState = new Map();
const giftPkTimers = new Map();

function emitToRoomKeys(io, event, payload, roomIds) {
  if (!io || !event) return;
  const unique = [...new Set((roomIds || []).filter(Boolean).map((r) => r.toString()))];
  if (!unique.length) return;
  let emitter = io.to(unique[0]);
  for (let i = 1; i < unique.length; i++) {
    emitter = emitter.to(unique[i]);
  }
  emitter.emit(event, payload);
}

function pruneExpiredMap(map) {
  const now = Date.now();
  for (const [k, exp] of map.entries()) {
    if (!exp || exp <= now) map.delete(k);
  }
}

function grantSeatApproval(roomKeys, userId, seatIndex = null) {
  if (!userId) return;
  pruneExpiredMap(approvedSeatJoins);
  const uid = userId.toString();
  const parsed = seatIndex !== undefined && seatIndex !== null && seatIndex !== "" ? Number(seatIndex) : null;
  const suffix = parsed !== null && Number.isInteger(parsed) && parsed >= 0 ? String(parsed) : "any";
  const expiresAt = Date.now() + SEAT_APPROVAL_TTL_MS;
  for (const rk of roomKeys || []) {
    if (rk) approvedSeatJoins.set(`${rk.toString()}_${uid}_${suffix}`, expiresAt);
  }
}

function revokeSeatApproval(roomKeys, userId, seatIndex = null) {
  if (!userId) return;
  const uid = userId.toString();
  const parsed = seatIndex !== undefined && seatIndex !== null && seatIndex !== "" ? Number(seatIndex) : null;
  for (const rk of roomKeys || []) {
    if (!rk) continue;
    const prefix = `${rk.toString()}_${uid}_`;
    if (parsed !== null && Number.isInteger(parsed) && parsed >= 0) {
      approvedSeatJoins.delete(`${prefix}${parsed}`);
      approvedSeatJoins.delete(`${prefix}any`);
    } else {
      for (const k of Array.from(approvedSeatJoins.keys())) {
        if (k.startsWith(prefix)) approvedSeatJoins.delete(k);
      }
    }
  }
}

function consumeSeatApproval(roomKeys, userId, seatIndex) {
  if (!userId) return false;
  pruneExpiredMap(approvedSeatJoins);
  const uid = userId.toString();
  const idxStr = String(seatIndex);
  let matchedExact = false;
  let matchedAny = false;
  for (const rk of roomKeys || []) {
    if (!rk) continue;
    if (approvedSeatJoins.has(`${rk.toString()}_${uid}_${idxStr}`)) matchedExact = true;
    if (approvedSeatJoins.has(`${rk.toString()}_${uid}_any`)) matchedAny = true;
  }
  if (!matchedExact && !matchedAny) return false;
  for (const rk of roomKeys || []) {
    if (!rk) continue;
    if (matchedExact) approvedSeatJoins.delete(`${rk.toString()}_${uid}_${idxStr}`);
    else approvedSeatJoins.delete(`${rk.toString()}_${uid}_any`);
  }
  return true;
}

function grantApprovedRoomEntry(liveUserOrId, userId) {
  if (!liveUserOrId || !userId) return;
  pruneExpiredMap(approvedRoomEntries);
  const uid = userId.toString();
  const expiresAt = Date.now() + ROOM_ENTRY_TTL_MS;
  const keys = typeof liveUserOrId === "string"
    ? [liveUserOrId]
    : getRoomKeys(liveUserOrId);
  for (const k of keys) {
    if (k) approvedRoomEntries.set(`${k}_${uid}`, expiresAt);
  }
}

function hasApprovedRoomEntry(liveUser, userId) {
  if (!liveUser || !userId) return false;
  pruneExpiredMap(approvedRoomEntries);
  const uid = userId.toString();
  for (const k of getRoomKeys(liveUser)) {
    if (approvedRoomEntries.has(`${k}_${uid}`)) return true;
  }
  return false;
}

function hasVerifiedEntryInGlobalMap(globalMapName, liveUser, userId) {
  const m = global[globalMapName];
  if (!m || !(m instanceof Map) || !liveUser || !userId) return false;
  const uid = userId.toString();
  const now = Date.now();
  const candidateRooms = getRoomKeys(liveUser);
  for (const r of candidateRooms) {
    for (const sep of [":", "_"]) {
      const k = `${r}${sep}${uid}`;
      const val = m.get(k);
      if (val === undefined || val === null) continue;
      const exp = typeof val === "number" ? val : Number(val && val.expiresAt);
      if (!Number.isFinite(exp) || exp <= now) {
        m.delete(k);
        continue;
      }
      return true;
    }
  }
  return false;
}

function getSocketActorId(socket) {
  return (socket?.data?.boundUserId || socket?.data?.activeUserId || "").toString().trim();
}

async function findLiveUserByPayload(data, fallbackRoom = null) {
  const mongoId = data?.mongoId || data?.liveUserMongoId;
  if (mongoId && mongoose.Types.ObjectId.isValid(mongoId.toString())) {
    const byId = await LiveUser.findById(mongoId.toString());
    if (byId) return byId;
  }
  const candidates = [
    data?.liveStreamingId,
    data?.liveRoom,
    data?.roomId,
    data?.targetRoom,
    fallbackRoom,
  ]
    .filter((v) => v !== undefined && v !== null && v.toString().trim() !== "" && v.toString() !== "undefined" && v.toString() !== "null")
    .map((v) => v.toString().trim());

  for (const c of candidates) {
    const q = mongoose.Types.ObjectId.isValid(c)
      ? { $or: [{ liveStreamingId: new mongoose.Types.ObjectId(c) }, { _id: new mongoose.Types.ObjectId(c) }, { channel: c }] }
      : { channel: c };
    const found = await LiveUser.findOne(q);
    if (found) return found;
  }
  return null;
}

async function resolveActorAuth(socket, liveUser = null) {
  const actorId = getSocketActorId(socket);
  if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
    return {
      actorId: "",
      isAuthenticated: false,
      isHost: false,
      isRoomAdmin: false,
      isAppAdmin: false,
      isPrivileged: false,
      actorUser: null,
    };
  }
  const hostId = liveUser?.userId ? liveUser.userId.toString() : "";
  const isHost = Boolean(hostId && hostId === actorId);
  const adminIds = Array.isArray(liveUser?.admins) ? liveUser.admins.map((a) => (a ? a.toString() : "")) : [];
  if (liveUser?.adminId) adminIds.push(liveUser.adminId.toString());
  const isRoomAdmin = adminIds.includes(actorId);

  let actorUser = null;
  let isAppAdmin = false;
  try {
    actorUser = await User.findById(actorId).select("isAppAdmin isAdmin name profileImage").lean();
    isAppAdmin = Boolean(actorUser && (actorUser.isAppAdmin || actorUser.isAdmin));
  } catch (_) {}

  return {
    actorId,
    isAuthenticated: true,
    isHost,
    isRoomAdmin,
    isAppAdmin,
    isPrivileged: isHost || isRoomAdmin || isAppAdmin,
    actorUser,
  };
}

async function checkRoomEntryGate(liveUser, rawViewerId, options = {}) {
  if (!liveUser) return { allowed: true, userDoc: null };
  const socket = options.socket || null;
  const suppliedPass = (options.password || options.lockPassword || "").toString().trim();
  const viewerId = (rawViewerId || "").toString().trim();

  if (socket?.data?.boundUserId && viewerId && viewerId !== socket.data.boundUserId) {
    return { allowed: false, reason: "identity_mismatch", message: "Socket identity mismatch." };
  }

  if (!viewerId) {
    const hasRestrictions =
      liveUser.isLocked === true ||
      liveUser.isFamilyRoom === true ||
      Number(liveUser.entryDiamondFee || 0) > 0 ||
      ((liveUser.roomEnterPermission || "Everyone").toString().trim().toLowerCase() !== "everyone");
    if (hasRestrictions) {
      return { allowed: false, reason: "auth_required", message: "User ID is required to enter this room." };
    }
    return { allowed: true, userDoc: null };
  }

  let userDoc = null;
  if (mongoose.Types.ObjectId.isValid(viewerId)) {
    try {
      userDoc = await User.findById(viewerId)
        .select("uniqueId name profileImage vipLevel isVip currentFrame isAppAdmin isAdmin gender")
        .lean();
    } catch (_) {}
  }

  const hostIdStr = liveUser.userId ? liveUser.userId.toString() : "";
  const isHostUser = Boolean(hostIdStr && viewerId === hostIdStr);
  const adminIds = Array.isArray(liveUser.admins) ? liveUser.admins.map((a) => (a ? a.toString() : "")) : [];
  if (liveUser.adminId) adminIds.push(liveUser.adminId.toString());
  const isRoomAdmin = adminIds.includes(viewerId);
  const isGlobalAdmin = Boolean(userDoc && (userDoc.isAppAdmin || userDoc.isAdmin));

  // 1. Blocklist / kicked enforcement
  if (!isHostUser && !isGlobalAdmin) {
    const isInRoomBlocklist =
      Array.isArray(liveUser.blockedUsers) &&
      liveUser.blockedUsers.some((id) => id && id.toString() === viewerId);
    let isHostBlocked = false;
    if (!isInRoomBlocklist && hostIdStr && mongoose.Types.ObjectId.isValid(hostIdStr) && mongoose.Types.ObjectId.isValid(viewerId)) {
      isHostBlocked = Boolean(await Block.exists({ from: hostIdStr, to: viewerId }));
    }
    if (isInRoomBlocklist || isHostBlocked) {
      return {
        allowed: false,
        reason: "kicked_blocked",
        message: "You were removed from this room. Only the Room Owner can restore access!",
      };
    }
  }

  // 2. Family Room gate
  if (liveUser.isFamilyRoom === true && liveUser.familyId && !isGlobalAdmin) {
    const accessMode = (liveUser.familyRoomAccess || liveUser.roomEnterPermission || "Family Only").trim().toLowerCase();
    if (accessMode === "family only") {
      const fam = await Family.findById(liveUser.familyId).select("ownerId members").lean();
      const isFamMember = Boolean(
        fam && (
          (fam.ownerId && fam.ownerId.toString() === viewerId) ||
          (Array.isArray(fam.members) && fam.members.some((m) => m.userId && m.userId.toString() === viewerId))
        )
      );
      if (!isFamMember) {
        return {
          allowed: false,
          reason: "family_only",
          message: "Only members of this family can enter while set to Family Only.",
        };
      }
    }
  }

  // 3. Room Lock, Enter Permission & Paid Entry gates for non-privileged viewers
  if (!isHostUser && !isRoomAdmin && !isGlobalAdmin) {
    if (liveUser.isLocked === true) {
      const roomPass = (liveUser.lockPassword || "").toString().trim();
      const hasVerifiedLock = hasVerifiedEntryInGlobalMap("__verifiedRoomEntries", liveUser, viewerId);
      const cachedPass = socket?.data?.verifiedPassRooms?.get(liveUser._id.toString());
      const hasSocketPass = Boolean(roomPass && cachedPass === roomPass);
      if (!hasVerifiedLock && !hasSocketPass && (!roomPass || suppliedPass !== roomPass)) {
        return {
          allowed: false,
          reason: "room_locked",
          message: roomPass
            ? "This room is locked. Enter the room passcode to join."
            : "This room is currently locked by the host.",
        };
      }
      if (roomPass && suppliedPass === roomPass && socket) {
        socket.data = socket.data || {};
        if (!socket.data.verifiedPassRooms) socket.data.verifiedPassRooms = new Map();
        socket.data.verifiedPassRooms.set(liveUser._id.toString(), roomPass);
      }
    }

    if (liveUser.isFamilyRoom !== true) {
      const enterPerm = (liveUser.roomEnterPermission || "Everyone").toString().trim().toLowerCase();
      if (enterPerm === "followers only") {
        const isFollower =
          mongoose.Types.ObjectId.isValid(viewerId) &&
          mongoose.Types.ObjectId.isValid(hostIdStr) &&
          Boolean(await Follow.exists({ from: viewerId, to: hostIdStr }));
        if (!isFollower) {
          return {
            allowed: false,
            reason: "followers_only",
            message: "Follow the room host to enter this room (Followers Only).",
          };
        }
      } else if (enterPerm === "vip only") {
        const isVipUser = Boolean(userDoc && (userDoc.isVip === true || Number(userDoc.vipLevel || 0) > 0));
        if (!isVipUser) {
          return {
            allowed: false,
            reason: "vip_only",
            message: "This room is restricted to VIP members only!",
          };
        }
      } else if (enterPerm === "non-vip only") {
        const isVipUser = Boolean(userDoc && (userDoc.isVip === true || Number(userDoc.vipLevel || 0) > 0));
        if (isVipUser) {
          return {
            allowed: false,
            reason: "non_vip_only",
            message: "This room is restricted to Non-VIP guests only!",
          };
        }
      } else if (enterPerm === "girls only") {
        const g = (userDoc?.gender || "").toString().trim().toLowerCase();
        if (g !== "female" && g !== "girl") {
          return {
            allowed: false,
            reason: "girls_only",
            message: "This room is restricted to Girls Only!",
          };
        }
      } else if (enterPerm === "request to enter") {
        const isApproved =
          hasApprovedRoomEntry(liveUser, viewerId) ||
          hasVerifiedEntryInGlobalMap("__verifiedRoomEntries", liveUser, viewerId);
        if (!isApproved) {
          return {
            allowed: false,
            reason: "request_required",
            message: "This room requires Host approval to enter.",
          };
        }
      }
    }

    const requiredFee = Number(liveUser.entryDiamondFee || 0);
    if (requiredFee > 0) {
      const hasPaid = hasVerifiedEntryInGlobalMap("__paidRoomEntries", liveUser, viewerId);
      if (!hasPaid) {
        return {
          allowed: false,
          reason: "payment_required",
          message: `Joining requires ${requiredFee} Diamond(s).`,
        };
      }
    }
  }

  return { allowed: true, userDoc };
}

function getRoomMediaSnapshot(liveUser) {
  if (!liveUser) return {};
  const idStr = liveUser._id ? liveUser._id.toString() : "";
  const mem = idStr ? (roomMediaState.get(idStr) || {}) : {};
  const raw = liveUser._doc
    ? liveUser._doc
    : (typeof liveUser.toObject === "function" ? liveUser.toObject() : liveUser);
  return {
    videoUrl: mem.videoUrl ?? raw.videoUrl ?? "",
    youtubeVideoId: mem.youtubeVideoId ?? raw.youtubeVideoId ?? "",
    mediaTitle: mem.mediaTitle ?? raw.mediaTitle ?? "",
    mediaThumbnail: mem.mediaThumbnail ?? raw.mediaThumbnail ?? "",
    trackName: mem.trackName ?? raw.trackName ?? "",
    isPlaying: mem.isPlaying !== undefined ? Boolean(mem.isPlaying) : Boolean(raw.isPlaying),
    chatClearedAt: mem.chatClearedAt ?? raw.chatClearedAt ?? null,
  };
}

async function persistRoomMediaState(liveUser, patch = {}) {
  if (!liveUser || !liveUser._id) return;
  const idStr = liveUser._id.toString();
  const current = roomMediaState.get(idStr) || {};
  const next = { ...current, ...patch };
  roomMediaState.set(idStr, next);
  try {
    await LiveUser.updateOne({ _id: liveUser._id }, { $set: patch }, { strict: false });
  } catch (err) {
    console.log("persistRoomMediaState warn:", err.message);
  }
}

function computeLivePkRemainingTime(pkState) {
  if (!pkState) return 0;
  if (!pkState.isActive) return 0;
  const dur = Math.max(1, Number(pkState.duration) || 60);
  const endMs = pkState.endTime
    ? new Date(pkState.endTime).getTime()
    : (pkState.startTime ? new Date(pkState.startTime).getTime() + dur * 1000 : Date.now() + dur * 1000);
  return Math.max(0, Math.ceil((endMs - Date.now()) / 1000));
}

function clearGiftPkTimer(roomId) {
  if (!roomId) return;
  const key = roomId.toString();
  const existing = giftPkTimers.get(key);
  if (existing) {
    clearTimeout(existing);
    giftPkTimers.delete(key);
  }
}

async function finalizeGiftPk(io, liveUserId, extraRoomId = null) {
  try {
    clearGiftPkTimer(liveUserId);
    const liveUser = await LiveUser.findById(liveUserId);
    if (!liveUser || !liveUser.pkState || !liveUser.pkState.isActive) return null;

    let winner = "tie";
    const s1 = Number(liveUser.pkState.score1) || 0;
    const s2 = Number(liveUser.pkState.score2) || 0;
    if (s1 > s2) winner = "user1";
    else if (s2 > s1) winner = "user2";

    liveUser.pkState.isActive = false;
    liveUser.pkState.remainingTime = 0;
    liveUser.pkState.winner = winner;
    liveUser.markModified("pkState");
    await liveUser.save();

    emitToRoomKeys(
      io,
      "pkEnded",
      { pkState: liveUser.pkState, winner },
      getRoomKeys(liveUser, extraRoomId)
    );
    return liveUser.pkState;
  } catch (err) {
    console.log("finalizeGiftPk warn:", err.message);
    return null;
  }
}

function scheduleGiftPkTimer(io, liveUser, durationSeconds, extraRoomId = null) {
  if (!liveUser || !liveUser._id) return;
  const key = liveUser._id.toString();
  clearGiftPkTimer(key);
  const ms = Math.max(1000, Math.round(durationSeconds * 1000));
  const timer = setTimeout(() => {
    finalizeGiftPk(io, key, extraRoomId);
  }, ms);
  if (typeof timer.unref === "function") timer.unref();
  giftPkTimers.set(key, timer);
}

function makeEmptySeat(idx, prevSeat = null) {
  return {
    userId: null,
    uniqueId: null,
    agoraUID: null,
    name: null,
    profileImage: null,
    isMuted: false,
    isVideoMuted: false,
    isLocked: Boolean(prevSeat && prevSeat.isLocked === true),
    level: 1,
    currentFrame: "",
    vipLevel: 0,
    seatIndex: idx,
  };
}

function getConnectedUserIdsForRoom(io, liveUser, extraRoomId = null) {
  const connected = new Set();
  if (!io || !io.sockets || !io.sockets.adapter || !io.sockets.adapter.rooms) return connected;
  const keys = getRoomKeys(liveUser, extraRoomId);
  for (const key of keys) {
    const sids = io.sockets.adapter.rooms.get(key);
    if (!sids) continue;
    for (const sid of sids) {
      const s = io.sockets.sockets.get(sid);
      if (!s || !s.connected) continue;
      try {
        const o = s.handshake?.query?.obj ? JSON.parse(s.handshake.query.obj) : null;
        const uid = (o?.showUserRoom || o?.liveUserRoom || s.handshake?.query?.globalRoom || "").toString();
        if (uid) connected.add(uid);
      } catch (_) {}
    }
  }
  return connected;
}

async function clearUserFromOtherRooms(io, userId, keepRoomIds = []) {
  if (!userId) return;
  const uidStr = userId.toString();
  const keepSet = new Set((keepRoomIds || []).filter(Boolean).map((id) => id.toString()));
  try {
    const queryOr = [{ "seats.userId": uidStr }, { "view": { $elemMatch: { userId: uidStr, isAdd: true } } }];
    if (mongoose.Types.ObjectId.isValid(uidStr)) {
      const oid = new mongoose.Types.ObjectId(uidStr);
      queryOr.push({ "seats.userId": oid }, { "view": { $elemMatch: { userId: oid, isAdd: true } } });
    }
    const candidates = await LiveUser.find({ $or: queryOr });
    for (const lu of candidates) {
      const luId = lu._id.toString();
      const luStreamId = lu.liveStreamingId ? lu.liveStreamingId.toString() : "";
      if (keepSet.has(luId) || (luStreamId && keepSet.has(luStreamId))) {
        continue;
      }
      const isRoomHost = lu.userId && lu.userId.toString() === uidStr;
      let viewChanged = false;
      let seatsChanged = false;

      if (Array.isArray(lu.view)) {
        for (const v of lu.view) {
          if (v && v.userId && v.userId.toString() === uidStr && v.isAdd !== false) {
            v.isAdd = false;
            viewChanged = true;
          }
        }
      }
      if (Array.isArray(lu.seats)) {
        for (let i = 0; i < lu.seats.length; i++) {
          const s = lu.seats[i];
          if (s && s.userId && s.userId.toString() === uidStr) {
            // Keep host seat 0 only if user truly hosts that room and doesn't leave it; otherwise vacate
            if (isRoomHost && i === 0 && !lu.isPermanentAdminRoom && !lu.isFamilyRoom) {
              continue;
            }
            lu.seats[i] = makeEmptySeat(i, s);
            seatsChanged = true;
          }
        }
      }
      if (viewChanged || seatsChanged) {
        if (viewChanged) lu.markModified("view");
        if (seatsChanged) lu.markModified("seats");
        await lu.save();
        if (luStreamId) {
          await LiveView.deleteMany({ userId: uidStr, liveStreamingId: luStreamId }).catch(() => {});
        }
        const keys = getRoomKeys(lu);
        const activeViews = getActiveViews(lu);
        for (const k of keys) {
          if (viewChanged) io.in(k).emit("view", activeViews);
          if (seatsChanged) io.in(k).emit("seatUpdate", lu.seats);
        }
      }
    }
  } catch (err) {
    console.warn("clearUserFromOtherRooms warn:", err.message);
  }
}

async function vacateUserInRoom(io, liveUser, userId, { targetRoom = null, allowHostSeatClear = false } = {}) {
  if (!liveUser || !userId) return { viewChanged: false, seatsChanged: false };
  const uidStr = userId.toString();
  const isRoomHost = liveUser.userId && liveUser.userId.toString() === uidStr;
  let viewChanged = false;
  let seatsChanged = false;

  if (Array.isArray(liveUser.view)) {
    for (const v of liveUser.view) {
      if (v && v.userId && v.userId.toString() === uidStr && v.isAdd !== false) {
        v.isAdd = false;
        viewChanged = true;
      }
    }
  }

  if (Array.isArray(liveUser.seats) && (!isRoomHost || allowHostSeatClear || liveUser.isPermanentAdminRoom || liveUser.isFamilyRoom)) {
    for (let i = 0; i < liveUser.seats.length; i++) {
      const s = liveUser.seats[i];
      if (s && s.userId && s.userId.toString() === uidStr) {
        liveUser.seats[i] = makeEmptySeat(i, s);
        seatsChanged = true;
      }
    }
  }

  if (viewChanged || seatsChanged) {
    if (viewChanged) liveUser.markModified("view");
    if (seatsChanged) liveUser.markModified("seats");
    await liveUser.save();
  }

  const streamKey = liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : targetRoom;
  if (streamKey) {
    await LiveView.deleteMany({ userId: uidStr, liveStreamingId: streamKey }).catch(() => {});
  }

  const roomKeys = getRoomKeys(liveUser, targetRoom);
  const activeViews = getActiveViews(liveUser);
  for (const k of roomKeys) {
    if (viewChanged) io.in(k).emit("view", activeViews);
    if (seatsChanged) io.in(k).emit("seatUpdate", liveUser.seats);
  }
  return { viewChanged, seatsChanged };
}

//private key
const admin = require("./util/privateKey");

global.io.on("connect", (socket) => {
  console.log(`Socket Connected: ${socket.id} from ${socket.handshake.address}`);

  // Global Socket For Login User
  const query = socket.handshake?.query || {};
  const { globalRoom, chatRoom, videoCallRoom, callRoom } = query;
  console.log("------globalRoom Connect------", globalRoom);

  const validGlobalRoom =
    globalRoom && globalRoom !== "undefined" && globalRoom !== "null"
      ? globalRoom.toString().trim()
      : "";

  const setting = global.settingJSON ? global.settingJSON : null;
  console.log("setting in socket.js:  ", setting?._id);

  let live = null;
  if (query.obj) {
    try {
      live = typeof query.obj === "string" ? JSON.parse(query.obj) : query.obj;
    } catch (parseErr) {
      console.warn("Invalid socket.handshake.query.obj:", parseErr.message);
      live = null;
    }
  }
  console.log("------------ socket.handshake.query.obj", query.obj);

  let liveRoom, liveUserRoom, showUserRoom, mongoRoomId;

  if (live !== null && typeof live === "object") {
    liveRoom = live.liveRoom;
    liveUserRoom = live.liveUserRoom;
    showUserRoom = live.showUserRoom;
    mongoRoomId = live.mongoId;
  }

  console.log("------liveRoom------", liveRoom);
  console.log("------liveUserRoom------", liveUserRoom);
  console.log("------showUserRoom------", showUserRoom);

  const validShowUserRoom =
    showUserRoom && showUserRoom !== "undefined" && showUserRoom !== "null"
      ? showUserRoom.toString().trim()
      : "";

  socket.data = socket.data || {};
  const strictClientAuth = process.env.STRICT_CLIENT_AUTH !== "false";
  const jwtUid = socket.data.jwtVerified ? String(socket.data.boundUserId || "") : "";
  if (!jwtUid && !strictClientAuth) {
    const fallbackUid = validShowUserRoom || validGlobalRoom || "";
    if (fallbackUid) {
      socket.data.boundUserId = fallbackUid;
    }
  }
  const effectiveActorId = (socket.data.boundUserId || "").toString().trim();

  const canJoinUserRoom = (roomId) => {
    if (!roomId) return false;
    if (socket.data.isAdmin === true) return true;
    if (jwtUid) return roomId === jwtUid;
    if (!strictClientAuth) return !effectiveActorId || roomId === effectiveActorId;
    return false;
  };

  const canJoinGlobalRoom = canJoinUserRoom(validGlobalRoom);
  if (canJoinGlobalRoom) {
    socket.join(validGlobalRoom);
  } else if (validGlobalRoom) {
    console.warn(`[SOCKET CONNECT] Denied globalRoom join for ${socket.id}: ${validGlobalRoom}`);
  }

  const canJoinShowUserRoom = canJoinUserRoom(validShowUserRoom);
  if (canJoinShowUserRoom) {
    socket.join(validShowUserRoom); // showUserRoom's userId
  } else if (validShowUserRoom) {
    console.warn(`[SOCKET CONNECT] Denied showUserRoom join for ${socket.id}: ${validShowUserRoom}`);
  }

  const validChatRoom =
    chatRoom && chatRoom !== "undefined" && chatRoom !== "null"
      ? chatRoom.toString().trim()
      : "";

  if (videoCallRoom && videoCallRoom !== "undefined" && videoCallRoom !== "null") {
    socket.join(videoCallRoom.toString());
  }
  if (callRoom && callRoom !== "undefined" && callRoom !== "null") {
    socket.join(callRoom.toString());
  }

  socket.on("addView", async (data) => {
    try {
      const targetRoom = (data?.liveStreamingId || liveRoom || "").toString().trim();
      const requestedMongoId = data?.mongoId ? data.mongoId.toString().trim() : "";

      const liveStreamingHistory = (targetRoom && mongoose.Types.ObjectId.isValid(targetRoom))
        ? await LiveStreamingHistory.findById(targetRoom)
        : null;

      let liveUser = (requestedMongoId && mongoose.Types.ObjectId.isValid(requestedMongoId))
        ? await LiveUser.findById(requestedMongoId)
        : null;
      if (!liveUser && targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
        liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }] });
      }

      const denyEntry = (reason, message) => {
        const leaveKeys = new Set([
          targetRoom,
          requestedMongoId,
          liveRoom?.toString(),
          mongoRoomId?.toString(),
          ...(liveUser ? getRoomKeys(liveUser, targetRoom) : []),
        ].filter(Boolean));
        for (const k of leaveKeys) socket.leave(k);
        socket.emit("roomAccessDenied", {
          reason,
          message,
          liveStreamingId: targetRoom,
          mongoId: liveUser?._id?.toString() || requestedMongoId,
        });
      };

      const rawViewerId = (data?.userId || socket.data.boundUserId || "").toString().trim();
      const gateResult = await checkRoomEntryGate(liveUser, rawViewerId, {
        socket,
        password: data?.password,
        lockPassword: data?.lockPassword,
      });
      if (!gateResult.allowed) {
        denyEntry(gateResult.reason, gateResult.message);
        return;
      }

      if (liveUser && rawViewerId) {
        const userDocForView = gateResult.userDoc;

        socket.data.activeUserId = rawViewerId;
        if (!socket.data.activeRoomIds) socket.data.activeRoomIds = new Set();
        socket.data.activeRoomIds.add(liveUser._id.toString());
        if (liveUser.liveStreamingId) socket.data.activeRoomIds.add(liveUser.liveStreamingId.toString());
        socket.join(rawViewerId);

        const resolvedName = (data.name && data.name !== "User" ? data.name : (userDocForView?.name || data.name || "User")).toString();
        const resolvedImage = (data.profileImage || userDocForView?.profileImage || "").toString();
        const resolvedUniqueId = userDocForView?.uniqueId ? userDocForView.uniqueId.toString() : (data.uniqueId ? data.uniqueId.toString() : "");

        // Remove any stale viewer/seat presence for this user in OTHER rooms before joining this room
        await clearUserFromOtherRooms(io, rawViewerId, [
          liveUser._id.toString(),
          liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : "",
          targetRoom,
        ]);

        const existingIdx = (liveUser.view || []).findIndex(
          (v) => v && v.userId && v.userId.toString() === rawViewerId
        );
        if (existingIdx >= 0) {
          liveUser.view[existingIdx].userId = data.userId || rawViewerId;
          liveUser.view[existingIdx].uniqueId = resolvedUniqueId || liveUser.view[existingIdx].uniqueId || "";
          liveUser.view[existingIdx].name = resolvedName || liveUser.view[existingIdx].name || "User";
          liveUser.view[existingIdx].profileImage = resolvedImage || liveUser.view[existingIdx].profileImage || "";
          liveUser.view[existingIdx].liveStreamingId = targetRoom;
          liveUser.view[existingIdx].isAdd = true;
        } else {
          liveUser.view.push({
            userId: data.userId || rawViewerId,
            uniqueId: resolvedUniqueId,
            name: resolvedName,
            profileImage: resolvedImage,
            liveStreamingId: targetRoom,
            isAdd: true,
          });
        }
        let hostCameBackOnline = false;
        if (liveUser.userId && liveUser.userId.toString() === rawViewerId && liveUser.isHostOffline === true) {
          liveUser.isHostOffline = false;
          hostCameBackOnline = true;
        }
        liveUser.markModified("view");
        await liveUser.save();
        if (hostCameBackOnline) {
          for (const k of getRoomKeys(liveUser, targetRoom)) {
            io.in(k).emit("hostOfflineStatus", { isHostOffline: false, hostId: liveUser.userId.toString() });
          }
        }

        const viewStreamId = data?.liveStreamingId || (liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : "");
        if (viewStreamId && mongoose.Types.ObjectId.isValid(rawViewerId) && mongoose.Types.ObjectId.isValid(viewStreamId)) {
          await LiveView.updateOne(
            { userId: rawViewerId, liveStreamingId: viewStreamId },
            {
              $set: {
                userId: rawViewerId,
                name: resolvedName,
                profileImage: resolvedImage,
                liveStreamingId: viewStreamId,
              },
            },
            { upsert: true }
          );
        }
      } else if (data?.userId && data?.liveStreamingId && mongoose.Types.ObjectId.isValid(data.userId) && mongoose.Types.ObjectId.isValid(data.liveStreamingId)) {
        await LiveView.updateOne(
          { userId: data.userId, liveStreamingId: data.liveStreamingId },
          {
            $set: {
              userId: data.userId,
              name: data.name || "User",
              profileImage: data.profileImage || "",
              liveStreamingId: data.liveStreamingId,
            },
          },
          { upsert: true }
        );
      }

      const activeViews = getActiveViews(liveUser);

      if (liveStreamingHistory && liveUser) {
        liveStreamingHistory.userView = activeViews.length;
        liveStreamingHistory.endTime = new Date().toLocaleString();
        await liveStreamingHistory.save();
      }

      if (liveUser) {
        const roomKeys = getRoomKeys(liveUser, targetRoom);
        if (requestedMongoId && !roomKeys.includes(requestedMongoId)) roomKeys.push(requestedMongoId);
        if (liveRoom && !roomKeys.includes(liveRoom.toString())) roomKeys.push(liveRoom.toString());
        for (const k of roomKeys) socket.join(k);

        emitToRoomKeys(io, "view", activeViews, roomKeys);

        if (liveUser.isAudioLive || liveUser.isMultiLive || liveUser.isVideoRoom) {
          if (Array.isArray(liveUser.seats)) {
            let seatsUpdated = false;
            for (let i = 0; i < liveUser.seats.length; i++) {
              const s = liveUser.seats[i];
              if (s && s.userId && (!s.uniqueId || s.uniqueId.toString().trim() === "")) {
                try {
                  const uDoc = await User.findById(s.userId).select("uniqueId");
                  if (uDoc && uDoc.uniqueId) {
                    liveUser.seats[i].uniqueId = uDoc.uniqueId.toString();
                    seatsUpdated = true;
                  }
                } catch (_) {}
              }
            }
            if (seatsUpdated) {
              liveUser.markModified("seats");
              await liveUser.save();
            }
          }
          emitToRoomKeys(io, "seatUpdate", liveUser.seats, roomKeys);
        }
      } else if (targetRoom) {
        socket.join(targetRoom);
      }
    } catch (e) {
      console.error("addView error:", e);
    }
  });

  socket.on("lessView", async (data) => {
    try {
      const targetRoom = (data?.liveStreamingId || liveRoom || "").toString();
      const liveStreamingHistory = (data?.liveStreamingId && mongoose.Types.ObjectId.isValid(data.liveStreamingId))
        ? await LiveStreamingHistory.findById(data.liveStreamingId)
        : null;

      let filter = (data?.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId))
        ? { _id: data.mongoId }
        : (targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)
            ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }] }
            : null);

      let liveUser = filter ? await LiveUser.findOne(filter) : null;

      const actorAuth = await resolveActorAuth(socket, liveUser);
      const targetUserId = data?.userId ? data.userId.toString().trim() : "";
      if (!actorAuth.isAuthenticated) {
        socket.emit("actionDenied", { action: "lessView", message: "Authentication required." });
        return;
      }
      if (targetUserId && !actorAuth.isPrivileged && actorAuth.actorId !== targetUserId) {
        socket.emit("actionDenied", { action: "lessView", message: "Cannot remove another user from the room." });
        return;
      }
      const effectiveUserId = targetUserId || actorAuth.actorId;

      if (liveUser && effectiveUserId) {
        await vacateUserInRoom(io, liveUser, effectiveUserId, {
          targetRoom,
          allowHostSeatClear: data?.keepSeat !== true,
        });
      } else if (effectiveUserId && data?.liveStreamingId) {
        await LiveView.deleteMany({ userId: effectiveUserId, liveStreamingId: data.liveStreamingId });
      }

      const activeViews = getActiveViews(liveUser);

      if (liveStreamingHistory) {
        liveStreamingHistory.userView = activeViews.length;
        liveStreamingHistory.endTime = new Date().toLocaleString();
        await liveStreamingHistory.save();
      }

      // Close abandoned isHostOffline rooms when 0 admins, 0 active viewers, and 0 non-host seated users remain
      if (liveUser && liveUser.isHostOffline === true) {
        const hostIdStr = liveUser.userId ? liveUser.userId.toString() : "";
        const remainingAdmins = getActiveNonHostAdminsInRoom(liveUser, io, data?.userId);
        const hasNonHostSeatedUsers =
          Array.isArray(liveUser.seats) &&
          liveUser.seats.some((s) => s && s.userId && s.userId.toString() !== hostIdStr);
        if (remainingAdmins.length > 0) {
          if (!remainingAdmins.includes(liveUser.adminId?.toString())) {
            liveUser.adminId = remainingAdmins[0];
            await liveUser.save();
          }
        } else if (
          !liveUser.isPermanentAdminRoom &&
          !liveUser.isFamilyRoom &&
          activeViews.length === 0 &&
          !hasNonHostSeatedUsers
        ) {
          clearGiftPkTimer(liveUser._id);
          roomMediaState.delete(liveUser._id.toString());
          const streamIdForCleanup = liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : targetRoom;
          if (streamIdForCleanup) {
            await LiveView.deleteMany({ liveStreamingId: streamIdForCleanup }).catch(() => {});
          }
          await closeAndDeleteRoom(liveUser, {
            io,
            extraRoomId: targetRoom,
            message: "The room has been ended.",
          });
        }
      }
    } catch (e) {
      console.error("lessView error:", e);
    }
  });

  socket.on("pkBattleRequest", (data) => {
    console.log("========= pkBattleRequest =========", data);
    io.in(liveRoom).emit("pkBattleRequest", data);
  });

  socket.on("pkBattleAccept", (data) => {
    console.log("========= pkBattleAccept =========", data);
    io.in(liveRoom).emit("pkBattleAccept", data);
  });

  socket.on("pkBattleStart", (data) => {
    console.log("========= pkBattleStart =========", data);
    io.in(liveRoom).emit("pkBattleStart", data);
  });

  socket.on("kickUser", async (data) => {
    try {
      console.log("========= kickUser =========", data);
      const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser) {
        socket.emit("kickDenied", { message: "Room not found or unauthorized." });
        return;
      }
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("kickDenied", { message: "Only Host or Room Admins can kick users!" });
        return;
      }

      // Protect Room Owner from EVER being kicked
      if (liveUser && data?.userId && liveUser.userId && liveUser.userId.toString() === data.userId.toString()) {
        socket.emit("kickDenied", { message: "Room owner cannot be kicked!" });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, targetRoom);
      emitToRoomKeys(io, "kickUser", data, roomKeys);
      emitToRoomKeys(io, "kickedFromRoom", data, roomKeys);
      if (data?.userId) {
        io.to(data.userId.toString()).emit("kickUser", data);
        io.to(data.userId.toString()).emit("kickedFromRoom", {
          ...data,
          message: "You have been kicked from the room by the host.",
        });
        if (liveUser) {
          if (!Array.isArray(liveUser.blockedUsers)) liveUser.blockedUsers = [];
          if (!liveUser.blockedUsers.includes(data.userId.toString())) {
            liveUser.blockedUsers.push(data.userId.toString());
            liveUser.markModified("blockedUsers");
          }
          if (Array.isArray(liveUser.seats)) {
            liveUser.seats.forEach((s, idx) => {
              if (s && s.userId && s.userId.toString() === data.userId.toString()) {
                liveUser.seats[idx] = makeEmptySeat(idx, s);
              }
            });
            liveUser.markModified("seats");
          }
          if (Array.isArray(liveUser.view)) {
            liveUser.view.forEach((v) => {
              if (v && v.userId && v.userId.toString() === data.userId.toString()) {
                v.isAdd = false;
              }
            });
            liveUser.markModified("view");
          }
          await liveUser.save();
          emitToRoomKeys(io, "seatUpdate", liveUser.seats, roomKeys);
          emitToRoomKeys(io, "view", getActiveViews(liveUser), roomKeys);
        }
      }
    } catch (err) {
      console.log("Error in kickUser socket:", err);
    }
  });

  socket.on("blockUserFromRoom", async (data) => {
    try {
      console.log("========= blockUserFromRoom =========", data);
      const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
      const { userId, hostId } = data || {};
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser) {
        socket.emit("kickDenied", { message: "Room not found or unauthorized." });
        return;
      }
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("kickDenied", { message: "Only Host or Room Admins can block users!" });
        return;
      }

      // Protect Room Owner from EVER being blocked
      if (liveUser && userId && liveUser.userId && liveUser.userId.toString() === userId.toString()) {
        socket.emit("kickDenied", { message: "Room owner cannot be blocked!" });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, targetRoom);
      emitToRoomKeys(io, "blockUserFromRoom", data, roomKeys);
      emitToRoomKeys(io, "blockedFromRoom", data, roomKeys);
      emitToRoomKeys(io, "blockUser", data, roomKeys);
      if (userId) {
        io.to(userId.toString()).emit("blockUserFromRoom", data);
        io.to(userId.toString()).emit("blockedFromRoom", {
          ...data,
          message: "You have been blocked from this room by the host.",
        });
        io.to(userId.toString()).emit("blockUser", data);

        // Vacate seat, remove from active views, and add to room block list in DB
        try {
          if (liveUser) {
            if (Array.isArray(liveUser.seats)) {
              let seatChanged = false;
              liveUser.seats.forEach((s, idx) => {
                if (s && s.userId && s.userId.toString() === userId.toString()) {
                  liveUser.seats[idx] = makeEmptySeat(idx, s);
                  seatChanged = true;
                }
              });
              if (seatChanged) {
                liveUser.markModified("seats");
              }
            }
            if (Array.isArray(liveUser.view)) {
              liveUser.view.forEach((v) => {
                if (v && v.userId && v.userId.toString() === userId.toString()) {
                  v.isAdd = false;
                }
              });
              liveUser.markModified("view");
            }
            if (!liveUser.blockedUsers) liveUser.blockedUsers = [];
            if (!liveUser.blockedUsers.includes(userId.toString())) {
              liveUser.blockedUsers.push(userId.toString());
              liveUser.markModified("blockedUsers");
            }
            await liveUser.save();
            emitToRoomKeys(io, "seatUpdate", liveUser.seats, roomKeys);
            emitToRoomKeys(io, "view", getActiveViews(liveUser), roomKeys);
          }
          const blockActorId = liveUser?.userId ? liveUser.userId.toString() : auth.actorId;
          if (blockActorId && userId) {
            const existingBlock = await Block.findOne({ from: blockActorId, to: userId });
            if (!existingBlock) {
              await Block.create({ from: blockActorId, to: userId });
            }
          }
        } catch (e) {
          console.log("Error in blockUserFromRoom db processing:", e.message);
        }
      }
    } catch (err) {
      console.log("Error in blockUserFromRoom socket:", err);
    }
  });

  socket.on("inviteRoom", async (data) => {
    try {
      console.log("========= inviteRoom =========", data);
      const { userId, room, liveRoomId, hostName, roomTitle } = data;
      if (userId && io) {
        io.to(userId.toString()).emit("roomInvitation", {
          room: room || liveRoomId,
          hostName: hostName || "Host",
          roomTitle: roomTitle || "Live Room",
          invitedAt: new Date().toISOString()
        });
      }
    } catch (e) {
      console.log("Error in inviteRoom socket:", e.message);
    }
  });

  socket.on("assignRoomAdmin", async (data) => {
    try {
      console.log("========= assignRoomAdmin =========", data);
      const { liveStreamingId, hostId, targetUserId, action } = data;
      const targetRoom = (liveStreamingId || liveRoom || "").toString();
      if (!targetRoom || !targetUserId) return;

      let liveUser = await LiveUser.findOne({
        $or: [
          { liveStreamingId: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
          { _id: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
        ].filter(Boolean),
      });

      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        const isAuthorized = auth.isHost || auth.isAppAdmin;
        if (!isAuthorized) {
          socket.emit("actionDenied", { action: "assignRoomAdmin", message: "Only Host or App Admin can manage room admins." });
          return;
        }

        if (!Array.isArray(liveUser.admins)) {
          liveUser.admins = liveUser.userId ? [liveUser.userId.toString()] : [];
        }
        const targetStr = targetUserId.toString();
        if (action === "add" || action === "assign") {
          if (
            (!liveUser.userId || targetStr !== liveUser.userId.toString()) &&
            !liveUser.admins.map((a) => a.toString()).includes(targetStr)
          ) {
            const hostOwnerUser = liveUser.userId
              ? await User.findById(liveUser.userId).select("vipLevel isVip").lean()
              : null;
            const hostVipLevel = effectiveVipLevel(hostOwnerUser);
            const maxAdmins = liveUser.isPermanentAdminRoom ? 50 : getMaxRoomAdminsForVip(hostVipLevel);
            const currentNonHostCount = liveUser.admins.filter(
              (a) => !liveUser.userId || a.toString() !== liveUser.userId.toString()
            ).length;
            if (currentNonHostCount >= maxAdmins) {
              socket.emit("actionDenied", {
                action: "assignRoomAdmin",
                message: `Admin limit reached (${currentNonHostCount}/${maxAdmins}). Upgrade VIP to unlock more admin slots!`,
                maxAdmins,
              });
              return;
            }
            liveUser.admins.push(targetStr);
          }
        } else if (action === "remove" || action === "revoke") {
          if (!liveUser.userId || targetStr !== liveUser.userId.toString()) {
            liveUser.admins = liveUser.admins.filter((a) => a.toString() !== targetStr);
          }
        }
        liveUser.markModified("admins");
        await liveUser.save();

        const roomKeys = getRoomKeys(liveUser, targetRoom);
        for (const rk of roomKeys) {
          io.in(rk).emit("roomAdminsUpdated", {
            liveStreamingId: targetRoom,
            mongoId: liveUser._id.toString(),
            admins: liveUser.admins,
            targetUserId: targetStr,
            action: action,
          });
        }
        io.to(targetStr).emit("roomAdminRoleUpdated", {
          liveStreamingId: liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : targetRoom,
          mongoId: liveUser._id.toString(),
          roomName: liveUser.roomName || liveUser.roomTitle || "Party Room",
          action,
          isAdmin: action === "add" || action === "assign",
        });
      }
    } catch (e) {
      console.log("Error in assignRoomAdmin socket:", e.message);
    }
  });

  // Gift PK Battle Start Handler
  socket.on("startGiftPK", async (data) => {
    try {
      console.log("========= startGiftPK =========", data);
      const { liveStreamingId, user1, user2, duration } = data || {};
      const targetRoom = liveStreamingId || data?.liveRoom || liveRoom;
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser) return;
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "startGiftPK", message: "Only Host or Room Admins can start Gift PK." });
        return;
      }

      const rawDur = Number(duration);
      const battleDuration = Number.isFinite(rawDur) && rawDur > 0 ? Math.min(3600, rawDur) : 60;
      const now = new Date();
      const endTime = new Date(now.getTime() + Math.round(battleDuration * 1000));
      const pkState = {
        isActive: true,
        user1: user1 || { name: "Player 1", profileImage: "", userId: "" },
        user2: user2 || { name: "Player 2", profileImage: "", userId: "" },
        score1: 0,
        score2: 0,
        duration: battleDuration,
        remainingTime: battleDuration,
        startTime: now,
        endTime: endTime,
        isMinimized: false,
        winner: null,
      };

      liveUser.pkState = pkState;
      liveUser.markModified("pkState");
      await liveUser.save();

      scheduleGiftPkTimer(io, liveUser, battleDuration, targetRoom);
      emitToRoomKeys(io, "pkStarted", pkState, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.log("Error in startGiftPK socket:", e.message);
    }
  });

  // Support PK Contender
  socket.on("supportPK", async (data) => {
    try {
      console.log("========= supportPK =========", data);
      const { liveStreamingId, contender, amount } = data || {};
      const targetRoom = liveStreamingId || data?.liveRoom || liveRoom;
      if (!targetRoom) return;

      const actorId = getSocketActorId(socket);
      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
        socket.emit("actionDenied", { action: "supportPK", message: "Authentication required." });
        return;
      }
      const parsedAmount = Number(amount);
      if (!Number.isInteger(parsedAmount) || parsedAmount <= 0 || parsedAmount > 100) {
        socket.emit("actionDenied", { action: "supportPK", message: "Support amount must be an integer between 1 and 100." });
        return;
      }
      const cNum = Number(contender);
      if (cNum !== 1 && cNum !== 2) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser && liveUser.pkState && liveUser.pkState.isActive) {
        const rem = computeLivePkRemainingTime(liveUser.pkState);
        if (rem <= 0) {
          await finalizeGiftPk(io, liveUser._id, targetRoom);
          return;
        }
        const addScore = parsedAmount;
        const debitedUser = await User.findOneAndUpdate(
          { _id: actorId, coin: { $gte: addScore } },
          { $inc: { coin: -addScore, spentCoin: addScore } },
          { new: true }
        );
        if (!debitedUser) {
          socket.emit("actionDenied", { action: "supportPK", message: `Insufficient coins (need ${addScore}) to support PK.` });
          return;
        }

        const scoreField = cNum === 1 ? "pkState.score1" : "pkState.score2";
        const updatedLive = await LiveUser.findOneAndUpdate(
          { _id: liveUser._id, "pkState.isActive": true },
          { $inc: { [scoreField]: addScore }, $set: { "pkState.remainingTime": rem } },
          { new: true }
        );
        if (!updatedLive) {
          // PK ended concurrently — refund debited coins
          await User.findByIdAndUpdate(actorId, { $inc: { coin: addScore, spentCoin: -addScore } });
          socket.emit("actionDenied", { action: "supportPK", message: "PK battle is no longer active." });
          return;
        }

        const walletPayload = {
          userId: actorId,
          diamond: debitedUser.diamond || 0,
          coin: debitedUser.coin || 0,
          vipCoinBalance: debitedUser.vipCoinBalance || 0,
          starBalance: debitedUser.starBalance || 0,
        };
        socket.emit("walletUpdate", walletPayload);
        global.io.to(actorId).emit("walletUpdate", walletPayload);

        emitToRoomKeys(io, "pkScoreUpdated", updatedLive.pkState, getRoomKeys(updatedLive, targetRoom));
      }
    } catch (e) {
      console.log("Error in supportPK socket:", e.message);
    }
  });

  // Minimize / Expand PK View
  socket.on("minimizePK", async (data) => {
    try {
      const { liveStreamingId, isMinimized } = data || {};
      const targetRoom = liveStreamingId || data?.liveRoom || liveRoom;
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "minimizePK", message: "Unauthorized." });
          return;
        }
      }
      emitToRoomKeys(io, "pkMinimized", { isMinimized: isMinimized !== false }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.log("Error in minimizePK socket:", e.message);
    }
  });

  // End Gift PK Battle
  socket.on("endGiftPK", async (data) => {
    try {
      const { liveStreamingId } = data || {};
      const targetRoom = liveStreamingId || data?.liveRoom || liveRoom;
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser) return;
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "endGiftPK", message: "Only Host or Room Admins can end Gift PK." });
        return;
      }

      if (liveUser.pkState) {
        clearGiftPkTimer(liveUser._id);
        let winner = "tie";
        if ((liveUser.pkState.score1 || 0) > (liveUser.pkState.score2 || 0)) winner = "user1";
        else if ((liveUser.pkState.score2 || 0) > (liveUser.pkState.score1 || 0)) winner = "user2";

        liveUser.pkState.isActive = false;
        liveUser.pkState.remainingTime = 0;
        liveUser.pkState.winner = winner;
        liveUser.markModified("pkState");
        await liveUser.save();

        emitToRoomKeys(
          io,
          "pkEnded",
          { pkState: liveUser.pkState, winner: winner },
          getRoomKeys(liveUser, targetRoom)
        );
      }
    } catch (e) {
      console.log("Error in endGiftPK socket:", e.message);
    }
  });

  // Send Direct Room Invitation to User
  socket.on("sendRoomInvite", async (data) => {
    try {
      console.log("========= sendRoomInvite =========", data);
      const { targetUserId, senderName, senderImage, roomName, liveStreamingId } = data;
      if (!targetUserId) return;

      // Deliver to target user's private socket room
      global.io.in(targetUserId.toString()).emit("roomInviteReceived", {
        senderName: senderName || "Friend",
        senderImage: senderImage || "",
        roomName: roomName || "Live Room",
        liveStreamingId: liveStreamingId || "",
        date: new Date().toISOString(),
      });
    } catch (e) {
      console.log("Error in sendRoomInvite socket:", e.message);
    }
  });

  // Add Room EXP & check Level Up (privileged / server-triggered only)
  socket.on("addRoomExp", async (data) => {
    try {
      const { liveStreamingId, expAmount, userName } = data || {};
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser) return;

      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isAppAdmin) {
        socket.emit("actionDenied", { action: "addRoomExp", message: "Unauthorized to add room EXP directly." });
        return;
      }

      const rawExp = Number(expAmount);
      if (!Number.isInteger(rawExp) || rawExp <= 0 || rawExp > 5000) {
        socket.emit("actionDenied", { action: "addRoomExp", message: "expAmount must be a positive integer (1..5000)." });
        return;
      }

      let updatedLive = await LiveUser.findByIdAndUpdate(
        liveUser._id,
        { $inc: { roomExp: rawExp } },
        { new: true }
      );
      if (!updatedLive) return;

      let didLevelUp = false;
      let roomExp = updatedLive.roomExp || 0;
      let roomLevel = updatedLive.roomLevel || 1;
      let roomTargetExp = updatedLive.roomTargetExp || 5250;
      while (roomExp >= roomTargetExp) {
        roomExp -= roomTargetExp;
        roomLevel += 1;
        roomTargetExp = Math.round(roomTargetExp * 1.5);
        didLevelUp = true;
      }
      if (didLevelUp) {
        updatedLive = await LiveUser.findByIdAndUpdate(
          liveUser._id,
          { $set: { roomExp, roomLevel, roomTargetExp } },
          { new: true }
        );
      }

      await syncUserRoomProgress(updatedLive.userId, updatedLive);

      emitToRoomKeys(
        io,
        "roomExpUpdated",
        {
          roomExp: updatedLive.roomExp,
          roomTargetExp: updatedLive.roomTargetExp,
          roomLevel: updatedLive.roomLevel,
        },
        getRoomKeys(updatedLive, targetRoom)
      );

      if (didLevelUp) {
        emitToRoomKeys(
          io,
          "fanLevelUp",
          {
            userName: userName || "Fan",
            hostName: updatedLive.roomName || updatedLive.name || "Host",
            newLevel: updatedLive.roomLevel,
          },
          getRoomKeys(updatedLive, targetRoom)
        );
      }
    } catch (e) {
      console.log("Error in addRoomExp socket:", e.message);
    }
  });

  socket.on("comment", async (data) => {
    try {
      const targetRoom = (data && (data.liveStreamingId || data.liveRoom)
        ? (data.liveStreamingId || data.liveRoom)
        : liveRoom || "").toString();
      if (!targetRoom && !data?.mongoId) return;

      const dedupSender = (data?.userID || data?.userId || showUserRoom || socket.id || "").toString();
      const dedupMsg = (data?.message || "").toString().trim();
      const nowMs = Date.now();
      if (data?.msgId) {
        if (!socket._seenCommentIds) socket._seenCommentIds = new Set();
        if (socket._seenCommentIds.has(data.msgId.toString())) return;
        socket._seenCommentIds.add(data.msgId.toString());
        if (socket._seenCommentIds.size > 100) socket._seenCommentIds.clear();
      }
      if (dedupMsg && socket._lastCommentKey === `${dedupSender}:${dedupMsg}` && (nowMs - (socket._lastCommentTs || 0)) < 1200) {
        return;
      }
      socket._lastCommentKey = `${dedupSender}:${dedupMsg}`;
      socket._lastCommentTs = nowMs;

      let liveUser = null;
      if (data?.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId)) {
        liveUser = await LiveUser.findById(data.mongoId).lean();
      }
      if (!liveUser && targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
        liveUser = await LiveUser.findOne({
          $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }],
        }).lean();
      }

      const senderUid = (data?.userID || data?.userId || socket.data.boundUserId || showUserRoom || "").toString().trim();
      if (liveUser) {
        const gateResult = await checkRoomEntryGate(liveUser, senderUid, {
          socket,
          password: data?.password,
          lockPassword: data?.lockPassword,
        });
        if (!gateResult.allowed) {
          socket.emit("roomAccessDenied", {
            reason: gateResult.reason,
            message: gateResult.message,
            liveStreamingId: targetRoom,
            mongoId: liveUser._id?.toString() || "",
          });
          return;
        }
      }

      const historyId = liveUser?.liveStreamingId
        ? liveUser.liveStreamingId.toString()
        : (mongoose.Types.ObjectId.isValid(targetRoom) ? targetRoom : null);

      if (historyId && mongoose.Types.ObjectId.isValid(historyId)) {
        await LiveStreamingHistory.findByIdAndUpdate(historyId, { $inc: { comment: 1 } }).catch(() => {});
      }

      let senderDoc = null;
      if (senderUid && mongoose.Types.ObjectId.isValid(senderUid)) {
        senderDoc = await User.findById(senderUid)
          .select("name idName profileImage uniqueId level vipLevel isVip totalViews chatBubble currentFrame")
          .lean()
          .catch(() => null);
      }

      const roomKeys = new Set([
        targetRoom,
        data?.liveStreamingId?.toString(),
        data?.liveRoom?.toString(),
        data?.mongoId?.toString(),
        liveRoom?.toString(),
        liveUser?.liveStreamingId?.toString(),
        liveUser?._id?.toString(),
      ].filter(Boolean));

      for (const rk of roomKeys) socket.join(rk);

      const resolvedBubble = (senderDoc?.chatBubble || data?.chatBubble || "").toString();
      const resolvedName = (data?.user && data.user.toString().trim().toLowerCase() !== "user"
        ? data.user.toString().trim()
        : (senderDoc?.name || data?.user || "User")).toString().trim();

      const payload = {
        ...data,
        msgId: data?.msgId || data?.clientMsgId || new mongoose.Types.ObjectId().toString(),
        liveStreamingId: historyId || targetRoom,
        liveRoom: liveUser?._id?.toString() || data?.liveRoom || targetRoom,
        userID: senderUid,
        user: resolvedName,
        image: (data?.image && data.image.toString().trim().length > 0
          ? data.image
          : (senderDoc?.profileImage || data?.image || "")).toString(),
        uniqueId: senderDoc?.uniqueId ? senderDoc.uniqueId.toString() : (data?.uniqueId || ""),
        level: Number(senderDoc?.level || data?.level || 1),
        vipLevel: Number(senderDoc?.vipLevel || (senderDoc?.isVip ? 1 : 0) || data?.vipLevel || 0),
        totalViews: Number(senderDoc?.totalViews || data?.totalViews || 0),
        chatBubble: resolvedBubble,
      };

      const targetRoomsArr = Array.from(roomKeys);
      if (targetRoomsArr.length > 0) {
        io.to(targetRoomsArr).emit("comment", payload);
      }
    } catch (e) {
      console.error("comment error:", e);
    }
  });

  socket.on("cleanChat", async (data) => {
    try {
      const targetRoom = (data && (data.liveStreamingId || data.liveRoom)
        ? (data.liveStreamingId || data.liveRoom)
        : liveRoom || "").toString();
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser && !targetRoom) return;

      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "cleanChat", message: "Only Host or Room Admins can clear room chat." });
        return;
      }

      const clearedAt = new Date().toISOString();
      if (liveUser) {
        await persistRoomMediaState(liveUser, { chatClearedAt: clearedAt });
      }
      const roomKeys = getRoomKeys(liveUser, targetRoom);
      emitToRoomKeys(
        io,
        "chatCleared",
        {
          liveStreamingId: liveUser?.liveStreamingId ? liveUser.liveStreamingId.toString() : targetRoom,
          mongoId: liveUser?._id ? liveUser._id.toString() : (data?.mongoId || ""),
          clearedBy: auth.actorId,
          clearedAt,
          chatClearedAt: clearedAt,
        },
        roomKeys
      );
    } catch (e) {
      console.error("cleanChat error:", e);
    }
  });

  socket.on("pkChallengeRequest", (data) => {
    console.log("========= pkChallengeRequest In LiveRoom =========", liveRoom, data);
    if (!data) return;
    const actorId = getSocketActorId(socket);
    const claimedCallerId = (data.challengerId || data.hostAId || data.callerId || "").toString().trim();
    if (actorId && (!claimedCallerId || actorId !== claimedCallerId) && socket.data?.isAdmin !== true) {
      socket.emit("actionDenied", { action: "pkChallengeRequest", message: "Forbidden: challenger does not match authenticated user." });
      return;
    }
    // Broadcast to target user's direct socket room and target room
    if (data.targetId) {
      global.io.to(data.targetId.toString()).emit("pkChallengeRequest", data);
    }
    if (data.targetRoomId) {
      global.io.in(data.targetRoomId.toString()).emit("pkChallengeRequest", data);
    }
    io.in(liveRoom).emit("pkChallengeRequest", data);
  });

  socket.on("pkChallengeResponse", async (data) => {
    try {
      console.log("========= pkChallengeResponse =========", data);
      const { battleId, accepted, challengerId, targetId, challengerRoomId, targetRoomId, durationSeconds } = data || {};
      const auth = await resolveActorAuth(socket, null);
      if (!auth.isAuthenticated || !targetId || auth.actorId !== targetId.toString()) {
        socket.emit("actionDenied", { action: "pkChallengeResponse", message: "Only the challenged target can respond." });
        return;
      }

      // Mark battle active in DB only if target matches
      const PKBattle = require("./server/pkBattle/pkBattle.model");
      if (battleId && mongoose.Types.ObjectId.isValid(battleId)) {
        const battleDoc = await PKBattle.findById(battleId).select("hostB.userId").lean();
        if (battleDoc && battleDoc.hostB?.userId && battleDoc.hostB.userId.toString() !== auth.actorId) {
          socket.emit("actionDenied", { action: "pkChallengeResponse", message: "Forbidden: not the defender for this PK battle." });
          return;
        }
        if (accepted && battleDoc) {
          await PKBattle.findByIdAndUpdate(battleId, {
            status: "active",
            startedAt: new Date(),
          });
        }
      }

      if (!accepted) {
        if (challengerId) {
          global.io.to(challengerId.toString()).emit("pkChallengeDeclined", {
            message: `${data.targetName || 'Opponent'} declined the PK challenge.`,
          });
        }
        return;
      }

      const startPayload = {
        battleId: battleId || "",
        p1Id: challengerId,
        p1Name: data.challengerName || "Challenger",
        p1Image: data.challengerImage || "",
        p1RoomId: challengerRoomId || liveRoom,
        p2Id: targetId,
        p2Name: data.targetName || "Defender",
        p2Image: data.targetImage || "",
        p2RoomId: targetRoomId || liveRoom,
        durationSeconds: durationSeconds || 180,
      };

      // Broadcast to both live rooms and hosts
      if (challengerRoomId) io.in(challengerRoomId.toString()).emit("pkBattleStarted", startPayload);
      if (targetRoomId && targetRoomId !== challengerRoomId) io.in(targetRoomId.toString()).emit("pkBattleStarted", startPayload);
      if (liveRoom) io.in(liveRoom).emit("pkBattleStarted", startPayload);
      if (challengerId) global.io.to(challengerId.toString()).emit("pkBattleStarted", startPayload);
      if (targetId) global.io.to(targetId.toString()).emit("pkBattleStarted", startPayload);
    } catch (err) {
      console.error("Error in pkChallengeResponse:", err);
    }
  });

  socket.on("pkBattleStarted", async (data) => {
    console.log("========= pkBattleStarted In LiveRoom =========", liveRoom, data);
    const liveUser = await findLiveUserByPayload(data, liveRoom);
    const auth = await resolveActorAuth(socket, liveUser);
    if (!auth.isAuthenticated) return;
    emitToRoomKeys(io, "pkBattleStarted", data, [
      liveRoom,
      ...(liveUser ? getRoomKeys(liveUser) : []),
      data?.p1RoomId,
      data?.p2RoomId,
    ]);
  });

  socket.on("pkScoreUpdate", async (data) => {
    try {
      console.log("========= pkScoreUpdate =========", data);
      if (!data) return;
      const numericChecks = [data.points, data.score1, data.score2, data.hostAScore, data.hostBScore];
      for (const val of numericChecks) {
        if (val !== undefined && val !== null && (!Number.isFinite(Number(val)) || Number(val) < 0)) {
          socket.emit("actionDenied", { action: "pkScoreUpdate", message: "Invalid negative PK score." });
          return;
        }
      }
      if (data.points !== undefined && Number(data.points) <= 0) {
        socket.emit("actionDenied", { action: "pkScoreUpdate", message: "PK points must be positive." });
        return;
      }

      const liveUser = await findLiveUserByPayload(data, liveRoom || data.p1RoomId || data.p2RoomId);
      const auth = await resolveActorAuth(socket, liveUser);
      let isBattleHost = false;
      if (data.battleId && mongoose.Types.ObjectId.isValid(data.battleId) && auth.actorId) {
        const b = await PKBattle.findById(data.battleId).select("hostA.userId hostB.userId").lean();
        if (b && (b.hostA?.userId?.toString() === auth.actorId || b.hostB?.userId?.toString() === auth.actorId)) {
          isBattleHost = true;
        }
      }
      if (!auth.isPrivileged && !isBattleHost) {
        socket.emit("actionDenied", { action: "pkScoreUpdate", message: "Unauthorized PK score update." });
        return;
      }

      const s1 = data.score1 ?? data.hostAScore;
      const s2 = data.score2 ?? data.hostBScore;
      const alignedPayload = {
        ...data,
        ...(s1 !== undefined ? { score1: Number(s1), hostAScore: Number(s1) } : {}),
        ...(s2 !== undefined ? { score2: Number(s2), hostBScore: Number(s2) } : {}),
      };
      emitToRoomKeys(io, "pkScoreUpdate", alignedPayload, [
        liveRoom,
        ...(liveUser ? getRoomKeys(liveUser) : []),
        data.p1RoomId,
        data.p2RoomId,
      ]);
    } catch (err) {
      console.error("pkScoreUpdate error:", err);
    }
  });

  socket.on("pkSelectPunishment", async (data) => {
    try {
      console.log("========= pkSelectPunishment =========", data);
      if (!data) return;
      const liveUser = await findLiveUserByPayload(data, liveRoom || data.roomId || data.p1RoomId);
      const auth = await resolveActorAuth(socket, liveUser);
      let isBattleHost = false;
      if (data.battleId && mongoose.Types.ObjectId.isValid(data.battleId) && auth.actorId) {
        const b = await PKBattle.findById(data.battleId).select("hostA.userId hostB.userId").lean();
        if (b && (b.hostA?.userId?.toString() === auth.actorId || b.hostB?.userId?.toString() === auth.actorId)) {
          isBattleHost = true;
        }
      }
      if (!auth.isPrivileged && !isBattleHost) {
        socket.emit("actionDenied", { action: "pkSelectPunishment", message: "Unauthorized." });
        return;
      }
      const dare = (data.punishment || data.dareText || "").toString();
      const alignedPayload = {
        ...data,
        punishment: dare,
        dareText: dare,
      };
      emitToRoomKeys(io, "pkPunishmentAssigned", alignedPayload, [
        liveRoom,
        data.roomId,
        ...(liveUser ? getRoomKeys(liveUser) : []),
        data.p1RoomId,
        data.p2RoomId,
      ]);
    } catch (err) {
      console.error("pkSelectPunishment error:", err);
    }
  });

  socket.on("pkBattleEnded", async (data) => {
    try {
      console.log("========= pkBattleEnded =========", data);
      if (!data) return;
      const liveUser = await findLiveUserByPayload(data, liveRoom || data.p1RoomId);
      const auth = await resolveActorAuth(socket, liveUser);
      let isBattleHost = false;
      if (data.battleId && mongoose.Types.ObjectId.isValid(data.battleId) && auth.actorId) {
        const b = await PKBattle.findById(data.battleId).select("hostA.userId hostB.userId").lean();
        if (b && (b.hostA?.userId?.toString() === auth.actorId || b.hostB?.userId?.toString() === auth.actorId)) {
          isBattleHost = true;
        }
      }
      if (!auth.isPrivileged && !isBattleHost) {
        socket.emit("actionDenied", { action: "pkBattleEnded", message: "Unauthorized." });
        return;
      }
      const s1 = data.score1 ?? data.hostAScore;
      const s2 = data.score2 ?? data.hostBScore;
      const alignedPayload = {
        ...data,
        ...(s1 !== undefined ? { score1: Number(s1), hostAScore: Number(s1) } : {}),
        ...(s2 !== undefined ? { score2: Number(s2), hostBScore: Number(s2) } : {}),
      };
      emitToRoomKeys(io, "pkBattleEnded", alignedPayload, [
        liveRoom,
        ...(liveUser ? getRoomKeys(liveUser) : []),
        data.p1RoomId,
        data.p2RoomId,
      ]);
    } catch (err) {
      console.error("pkBattleEnded error:", err);
    }
  });

  socket.on("intimacyEventStarted", (data) => {
    console.log("========= intimacyEventStarted In LiveRoom =========", liveRoom, data);
    io.in(liveRoom).emit("intimacyEventStarted", data);
  });

  socket.on("ClaimPKReward", async (data) => {
    try {
      console.log("========= Claim PK Reward =========", data);
      const actorId = getSocketActorId(socket);
      const requestedUserId = data?.userId ? data.userId.toString().trim() : "";
      const chestType = (data?.chestType || "").toString().trim();

      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
        socket.emit("ClaimPKRewardError", { message: "Authentication required to claim PK rewards." });
        return;
      }
      if (requestedUserId && requestedUserId !== actorId) {
        socket.emit("ClaimPKRewardError", { message: "Cannot claim PK rewards for another user." });
        return;
      }

      const PK_CHEST_TIERS = {
        Copper: { diamonds: 570, minWins: 1, minScore: 100 },
        Silver: { diamonds: 1300, minWins: 2, minScore: 500 },
        Gold: { diamonds: 5320, minWins: 3, minScore: 1500 },
        Diamond: { diamonds: 5320, minWins: 5, minScore: 3000 },
      };
      const tier = PK_CHEST_TIERS[chestType];
      if (!tier) {
        socket.emit("ClaimPKRewardError", { message: "Invalid PK chest type." });
        return;
      }

      const user = await User.findById(actorId);
      if (!user) {
        socket.emit("ClaimPKRewardError", { message: "User not found." });
        return;
      }

      let claimKey = "";
      const battleId = data?.battleId ? data.battleId.toString().trim() : "";
      if (battleId) {
        if (!mongoose.Types.ObjectId.isValid(battleId)) {
          socket.emit("ClaimPKRewardError", { message: "Invalid battleId." });
          return;
        }
        const battle = await PKBattle.findById(battleId).lean();
        if (!battle || !["ended", "forfeit"].includes(battle.status)) {
          socket.emit("ClaimPKRewardError", { message: "PK battle is not completed." });
          return;
        }
        if (!battle.winnerId || battle.winnerId.toString() !== actorId) {
          socket.emit("ClaimPKRewardError", { message: "Only the verified PK battle winner can claim this chest." });
          return;
        }
        const isHostA = battle.hostA?.userId?.toString() === actorId;
        const winnerScore = Number(isHostA ? battle.hostA?.score : battle.hostB?.score) || 0;
        if (winnerScore < tier.minScore) {
          socket.emit("ClaimPKRewardError", { message: `Need at least ${tier.minScore} PK score to claim ${chestType} chest.` });
          return;
        }
        claimKey = `pk_chest_${battle._id.toString()}`;
      } else {
        const pkWins = Number(user.pkWins || 0);
        if (pkWins < tier.minWins) {
          socket.emit("ClaimPKRewardError", { message: `Need at least ${tier.minWins} verified PK wins to claim ${chestType} chest.` });
          return;
        }
        const hasWonBattle = await PKBattle.exists({
          winnerId: actorId,
          status: { $in: ["ended", "forfeit"] },
        });
        if (!hasWonBattle) {
          socket.emit("ClaimPKRewardError", { message: "No verified PK victory found." });
          return;
        }
        claimKey = `pk_chest_milestone_${chestType}`;
      }

      const existingClaims = Array.isArray(user.pkChestsClaimed) ? user.pkChestsClaimed : [];
      if (existingClaims.includes(claimKey)) {
        socket.emit("ClaimPKRewardError", { chestType, message: "PK chest reward already claimed." });
        return;
      }

      const updatedUser = await User.findOneAndUpdate(
        { _id: actorId, pkChestsClaimed: { $ne: claimKey } },
        {
          $inc: { diamond: tier.diamonds },
          $addToSet: { pkChestsClaimed: claimKey },
        },
        { new: true }
      );
      if (!updatedUser) {
        socket.emit("ClaimPKRewardError", { chestType, message: "PK chest reward already claimed." });
        return;
      }

      console.log(`User ${updatedUser.name} claimed ${chestType} PK chest, received ${tier.diamonds} diamonds.`);
      socket.emit("ClaimPKRewardSuccess", {
        chestType,
        diamondReward: tier.diamonds,
        totalDiamonds: updatedUser.diamond,
      });
    } catch (error) {
      console.log("Error in ClaimPKReward:", error);
    }
  });

  socket.on("UserGift", async (data) => {
    try {
      console.log("========= User Gift In Data =========", data);

      // Standardize IDs
      const actorId = getSocketActorId(socket);
      const rawSenderId = data?.senderId || data?.senderUserId || data?.userId || data?.mongoId || data?.userID;
      const senderId = rawSenderId || actorId;
      const receiverId = data?.receiverId || data?.receiverUserId;
      const giftData = data?.gift;
      const rawCount = data?.count !== undefined ? Number(data.count) : 1;
      const targetLiveRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;

      if (!Number.isInteger(rawCount) || rawCount <= 0 || rawCount > 9999) {
        socket.emit("giftRejected", { message: "Gift count must be a positive integer." });
        socket.emit("gift", [null, "Gift count must be a positive integer."]);
        return;
      }
      const count = rawCount;

      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
        socket.emit("giftRejected", { message: "Authentication required to send gifts." });
        socket.emit("gift", [null, "Authentication required to send gifts."]);
        return;
      }
      if (socket.data?.boundUserId && senderId && senderId.toString() !== socket.data.boundUserId) {
        socket.emit("giftRejected", { message: "Unauthorized gift sender." });
        socket.emit("gift", [null, "Unauthorized gift sender."]);
        return;
      }

      let giftFromDb = null;
      if (giftData) {
        if (typeof giftData === "string" && mongoose.Types.ObjectId.isValid(giftData)) {
          giftFromDb = await Gift.findById(giftData);
        } else if (giftData._id && mongoose.Types.ObjectId.isValid(giftData._id)) {
          giftFromDb = await Gift.findById(giftData._id);
        }
        if (!giftFromDb && giftData.name) {
          giftFromDb = await Gift.findOne({ name: giftData.name });
        }
      }
      if (!giftFromDb || giftFromDb.isActive === false) {
        const msg = "Gift not found or inactive.";
        socket.emit("giftRejected", { message: msg });
        socket.emit("gift", [null, msg]);
        return;
      }
      const gift = giftFromDb;

      const {
        clampGiftDiamondPrice,
        computeGiftCost,
        splitGiftPoolExact,
        awardGiftIntimacy,
      } = require("./server/gift/giftEconomy.helper");

      // Read isFree and price solely from DB Gift document (never trust client fields)
      const isGiftFree = Boolean(gift.isFree === true || Number(gift.coin) === 0);
      const unitDiamondPrice = clampGiftDiamondPrice(gift.coin, isGiftFree);
      const requestedCurrency = data?.currencyType || (data?.isDiamond === true ? "diamond" : "coin");
      const cost = computeGiftCost(unitDiamondPrice, count, requestedCurrency, isGiftFree);

      console.log(`UserGift standard IDs - sender: ${senderId}, receiver: ${receiverId}, gift: ${gift.name}, unitD: ${unitDiamondPrice}, currency: ${cost.currencyType}, targetRoom: ${targetLiveRoom}`);

      if (!senderId || !receiverId) {
        console.log("CRITICAL: Missing required entities for UserGift", { senderId, receiverId });
        return;
      }

      let liveUserDoc = null;
      try {
        if (data?.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId)) {
          liveUserDoc = await LiveUser.findById(data.mongoId);
        }
        if (!liveUserDoc && targetLiveRoom) {
          const roomQ = mongoose.Types.ObjectId.isValid(targetLiveRoom)
            ? { $or: [{ liveStreamingId: new mongoose.Types.ObjectId(targetLiveRoom) }, { _id: new mongoose.Types.ObjectId(targetLiveRoom) }, { channel: targetLiveRoom }] }
            : { channel: targetLiveRoom };
          liveUserDoc = await LiveUser.findOne(roomQ);
        }
      } catch (_) {}
      const giftRoomKeys = getRoomKeys(liveUserDoc, targetLiveRoom);

      const isAllStage = receiverId.toString() === "ALL_STAGE";
      if (!mongoose.Types.ObjectId.isValid(senderId.toString())) {
        console.log("Invalid senderId for UserGift:", senderId);
        return;
      }
      const senderPreCheck = await User.findById(senderId);
      if (!senderPreCheck) {
        console.log("CRITICAL: Sender not found for UserGift");
        return;
      }

      const senderIdStr = senderPreCheck._id.toString();
      let stageRecipients = [];
      let receiverUser = null;
      if (isAllStage) {
        const seatUserIds = new Set();
        if (liveUserDoc?.userId && mongoose.Types.ObjectId.isValid(liveUserDoc.userId.toString())) {
          seatUserIds.add(liveUserDoc.userId.toString());
        }
        if (Array.isArray(liveUserDoc?.seats)) {
          for (const s of liveUserDoc.seats) {
            if (s && s.userId && mongoose.Types.ObjectId.isValid(s.userId.toString())) {
              seatUserIds.add(s.userId.toString());
            }
          }
        }
        seatUserIds.delete(senderIdStr);
        if (seatUserIds.size > 0) {
          stageRecipients = await User.find({ _id: { $in: Array.from(seatUserIds) } });
        }
        if (stageRecipients.length === 0) {
          const msg = "No other seated users on stage to receive this gift!";
          socket.emit("giftRejected", {
            message: msg,
            coin: senderPreCheck.coin || 0,
            diamond: senderPreCheck.diamond || 0,
            vipCoinBalance: senderPreCheck.vipCoinBalance || 0,
            starBalance: senderPreCheck.starBalance || 0,
          });
          socket.emit("gift", [null, msg]);
          return;
        }
        receiverUser = stageRecipients[0];
      } else {
        if (senderIdStr === receiverId.toString()) {
          const msg = "You cannot send a gift to yourself!";
          socket.emit("giftRejected", {
            message: msg,
            coin: senderPreCheck.coin || 0,
            diamond: senderPreCheck.diamond || 0,
            vipCoinBalance: senderPreCheck.vipCoinBalance || 0,
            starBalance: senderPreCheck.starBalance || 0,
          });
          socket.emit("gift", [null, msg]);
          return;
        }
        if (mongoose.Types.ObjectId.isValid(receiverId.toString())) {
          receiverUser = await User.findById(receiverId);
        } else if (/^\d+$/.test(receiverId.toString())) {
          receiverUser = await User.findOne({ uniqueId: Number(receiverId.toString()) });
        }
        if (receiverUser && receiverUser._id.toString() === senderIdStr) {
          const msg = "You cannot send a gift to yourself!";
          socket.emit("giftRejected", {
            message: msg,
            coin: senderPreCheck.coin || 0,
            diamond: senderPreCheck.diamond || 0,
            vipCoinBalance: senderPreCheck.vipCoinBalance || 0,
            starBalance: senderPreCheck.starBalance || 0,
          });
          socket.emit("gift", [null, msg]);
          return;
        }
      }

      if (!receiverUser) {
        console.log("CRITICAL: Receiver not found for UserGift");
        return;
      }

      const requiredLevel = Number(gift.unlockLevel || 1);
      if (
        requiredLevel > 1 &&
        !senderPreCheck.isAppAdmin &&
        !senderPreCheck.isAdmin &&
        Number(senderPreCheck.level || 1) < requiredLevel
      ) {
        const msg = `Requires User Level ${requiredLevel} to send this gift`;
        socket.emit("giftRejected", {
          message: msg,
          coin: senderPreCheck.coin || 0,
          diamond: senderPreCheck.diamond || 0,
          vipCoinBalance: senderPreCheck.vipCoinBalance || 0,
          starBalance: senderPreCheck.starBalance || 0,
        });
        socket.emit("gift", [null, msg]);
        return;
      }

      const { calculateLevel, calculateVipLevel } = require("./util/levelConfig");
      const vipLv = effectiveVipLevel(senderPreCheck);
      if (!isGiftFree && (cost.currencyType === "vipCoin" || cost.currencyType === "vipStar") && vipLv <= 0) {
        const msg = "Only VIP users can gift using VIP Coins or VIP Stars!";
        socket.emit("giftRejected", {
          message: msg,
          coin: senderPreCheck.coin || 0,
          diamond: senderPreCheck.diamond || 0,
          vipCoinBalance: senderPreCheck.vipCoinBalance || 0,
          starBalance: senderPreCheck.starBalance || 0,
        });
        socket.emit("gift", [null, msg]);
        return;
      }

      // Atomic sender debit ($gte + $inc) — prevents concurrent double-spend!
      let senderUser = senderPreCheck;
      if (!isGiftFree && cost.unitsNeeded > 0) {
        const balanceField =
          cost.currencyType === "vipStar"
            ? "starBalance"
            : cost.currencyType === "vipCoin"
              ? "vipCoinBalance"
              : cost.currencyType === "coin"
                ? "coin"
                : "diamond";
        const expGain = count / 10.0;
        const debited = await User.findOneAndUpdate(
          { _id: senderPreCheck._id, [balanceField]: { $gte: cost.unitsNeeded } },
          {
            $inc: {
              [balanceField]: -cost.unitsNeeded,
              spentCoin: cost.diamondEquivalent,
              vipExp: expGain,
            },
          },
          { new: true }
        );
        if (!debited) {
          const fresh = await User.findById(senderPreCheck._id).select("coin diamond vipCoinBalance starBalance").lean();
          const label =
            cost.currencyType === "vipStar"
              ? "VIP Stars"
              : cost.currencyType === "vipCoin"
                ? "VIP Coins"
                : cost.currencyType === "coin"
                  ? "Coins"
                  : "Diamonds";
          const msg = `Insufficient ${label} (need ${cost.unitsNeeded})`;
          socket.emit("giftRejected", {
            message: msg,
            coin: fresh?.coin || 0,
            diamond: fresh?.diamond || 0,
            vipCoinBalance: fresh?.vipCoinBalance || 0,
            starBalance: fresh?.starBalance || 0,
          });
          socket.emit("gift", [null, msg]);
          return;
        }
        senderUser = debited;

        // Atomic level / VIP level upgrade (never regresses)
        const newSenderLevel = calculateLevel(senderUser.spentCoin);
        const newVipLevel = calculateVipLevel(senderUser.vipExp || 0);
        const maxPatch = {};
        if (newSenderLevel > (senderUser.level || 1)) maxPatch.level = newSenderLevel;
        if (newVipLevel > (senderUser.vipLevel || 0)) maxPatch.vipLevel = newVipLevel;
        if (Object.keys(maxPatch).length > 0) {
          const leveled = await User.findByIdAndUpdate(senderUser._id, { $max: maxPatch }, { new: true });
          if (leveled) senderUser = leveled;
        }
      }

      const coin = cost.diamondEquivalent; // PK, EXP & Intimacy always calculated in Diamonds!
      const actualIsDiamond = cost.currencyType !== "coin";
      const paymentResult = cost;

      // Atomically credit receiver(s) with $inc
      const expTargetUsers = (isAllStage && stageRecipients.length > 0 ? stageRecipients : [receiverUser])
        .filter((u) => u && u._id && u._id.toString() !== senderIdStr);
      const recipientShares = splitGiftPoolExact(coin, expTargetUsers.length);
      for (let i = 0; i < expTargetUsers.length; i++) {
        const recUser = expTargetUsers[i];
        const share = recipientShares[i] || 0;
        const recInc = { receivedGiftCount: count };
        if (share > 0) {
          if (actualIsDiamond) recInc.receivedGiftDiamonds = share;
          else recInc.receivedGiftCoins = share;
          recInc.totalGiftEarnings = share;
          recInc.exp = share;
        }
        const updatedRec = await User.findByIdAndUpdate(recUser._id, { $inc: recInc }, { new: true });
        if (updatedRec) {
          const newRecLevel = calculateLevel(Math.max(Number(updatedRec.spentCoin || 0), Number(updatedRec.exp || 0)));
          if (newRecLevel > (updatedRec.level || 1)) {
            await User.findByIdAndUpdate(updatedRec._id, { $max: { level: newRecLevel } });
          }
          expTargetUsers[i] = updatedRec;
        }
      }
      if (!isAllStage && expTargetUsers.length > 0) receiverUser = expTargetUsers[0];

      // Award 1 intimacy point per 10 Diamonds value
      const intimacyGain = coin > 0
        ? await awardGiftIntimacy(
            senderUser._id,
            expTargetUsers.map((u) => u._id),
            coin
          )
        : 0;

      // Keep sender's own wallet synced across all currencies
      const walletPayload = {
        userId: senderIdStr,
        diamond: senderUser.diamond || 0,
        coin: senderUser.coin || 0,
        vipCoinBalance: senderUser.vipCoinBalance || 0,
        starBalance: senderUser.starBalance || 0,
      };
      global.io.to(senderIdStr).emit("walletUpdate", walletPayload);
      global.io.to(senderIdStr).emit("balanceUpdated", walletPayload);
      socket.emit("walletUpdate", walletPayload);
      socket.emit("balanceUpdated", walletPayload);

      const broadcastData = {
        liveStreamingId: targetLiveRoom,
        senderUserId: senderIdStr,
        senderUserName: senderUser.name,
        senderUserImage: senderUser.profileImage,
        receiverUserId: isAllStage ? "ALL_STAGE" : receiverUser._id.toString(),
        receiverUserName: isAllStage ? "All on Stage" : receiverUser.name,
        receiverUserImage: isAllStage ? "" : receiverUser.profileImage,
        gift: {
          _id: gift._id,
          name: gift.name,
          image: gift.image,
          animation: gift.animation || (giftData && giftData.animation) || "",
          animationType: gift.animationType || (giftData && giftData.animationType) || "none",
          animationStyle: gift.animationStyle || (giftData && giftData.animationStyle) || "pulse_aura",
          coin: unitDiamondPrice,
        },
        coin: coin,
        diamondEquivalent: coin,
        currencyType: paymentResult.currencyType,
        unitsCharged: paymentResult.unitsNeeded,
        intimacyGain,
        count: count,
        isDiamond: actualIsDiamond,
        date: new Date().toISOString()
      };

      // Emit results to everyone in the room across all room keys
      if (giftRoomKeys.length > 0) {
        emitToRoomKeys(io, "gift", [broadcastData, senderUser, receiverUser], giftRoomKeys);
        emitToRoomKeys(io, "liveGift", broadcastData, giftRoomKeys);

        // Also emit as a comment so it shows up identically in all users' chat list
        const giftMessage = {
          userID: senderUser._id,
          user: senderUser.name,
          image: senderUser.profileImage,
          message: `sent ${gift.name} x${count} to ${isAllStage ? "All on Stage" : receiverUser.name} 🎁💎`,
          type: "GIFT",
          liveStreamingId: targetLiveRoom
        };
        emitToRoomKeys(io, "comment", giftMessage, giftRoomKeys);
      }

      // Real-time PK Battle score update if any non-sender recipient is in an active PK
      try {
        const recipientIds = expTargetUsers.map((u) => u._id);
        const activeBattle = recipientIds.length > 0
          ? await PKBattle.findOne({
              status: "active",
              $or: [
                { "hostA.userId": { $in: recipientIds } },
                { "hostB.userId": { $in: recipientIds } },
              ],
            })
          : null;

        if (activeBattle) {
          let deltaA = 0;
          let deltaB = 0;
          const hostAIdStr = activeBattle.hostA?.userId?.toString() || "";
          const hostBIdStr = activeBattle.hostB?.userId?.toString() || "";
          for (let i = 0; i < expTargetUsers.length; i++) {
            const rid = expTargetUsers[i]._id.toString();
            const share = recipientShares[i] || 0;
            if (rid === hostAIdStr) deltaA += share;
            if (rid === hostBIdStr) deltaB += share;
          }

          if (deltaA > 0 || deltaB > 0) {
            const pkInc = {};
            if (deltaA > 0) pkInc["hostA.score"] = deltaA;
            if (deltaB > 0) pkInc["hostB.score"] = deltaB;
            const updatedBattle = await PKBattle.findOneAndUpdate(
              { _id: activeBattle._id, status: "active" },
              { $inc: pkInc },
              { new: true }
            );
            if (updatedBattle) {
              const scoreUpdatePayload = {
                battleId: updatedBattle._id.toString(),
                score1: updatedBattle.hostA.score,
                score2: updatedBattle.hostB.score,
                hostAScore: updatedBattle.hostA.score,
                hostBScore: updatedBattle.hostB.score,
                lastGifter: senderUser.name,
                giftName: gift.name,
                points: deltaA + deltaB,
                receiverId: isAllStage ? "ALL_STAGE" : receiverUser._id.toString(),
              };

              const pkRooms = new Set(
                [
                  updatedBattle.hostA?.liveRoomId?.toString(),
                  updatedBattle.hostA?.liveUserId?.toString(),
                  updatedBattle.hostB?.liveRoomId?.toString(),
                  updatedBattle.hostB?.liveUserId?.toString(),
                  targetLiveRoom?.toString(),
                  ...giftRoomKeys,
                ].filter(Boolean)
              );
              emitToRoomKeys(io, "pkScoreUpdate", scoreUpdatePayload, Array.from(pkRooms));
            }
          }
        }
      } catch (pkErr) {
        console.error("Error updating PK battle score on gift:", pkErr);
      }

      // Update in-room Gift PK State & Room EXP
      try {
        if (liveUserDoc) {
          // Check in-room PK
          if (liveUserDoc.pkState && liveUserDoc.pkState.isActive) {
            const rem = computeLivePkRemainingTime(liveUserDoc.pkState);
            if (rem <= 0) {
              await finalizeGiftPk(io, liveUserDoc._id, targetLiveRoom);
            } else {
              const u1Id = liveUserDoc.pkState.user1?.userId?.toString() || "";
              const u2Id = liveUserDoc.pkState.user2?.userId?.toString() || "";
              let d1 = 0;
              let d2 = 0;
              for (let i = 0; i < expTargetUsers.length; i++) {
                const recId = expTargetUsers[i]._id.toString();
                const share = recipientShares[i] || 0;
                if (recId === u1Id) d1 += share;
                if (recId === u2Id) d2 += share;
              }
              if (d1 > 0 || d2 > 0) {
                const livePkInc = {};
                if (d1 > 0) livePkInc["pkState.score1"] = d1;
                if (d2 > 0) livePkInc["pkState.score2"] = d2;
                const updatedPkLive = await LiveUser.findOneAndUpdate(
                  { _id: liveUserDoc._id, "pkState.isActive": true },
                  { $inc: livePkInc, $set: { "pkState.remainingTime": rem } },
                  { new: true }
                );
                if (updatedPkLive) {
                  emitToRoomKeys(io, "pkScoreUpdated", updatedPkLive.pkState, giftRoomKeys);
                }
              }
            }
          }

          // Add room EXP atomically (skip for free gifts)
          if (coin > 0) {
            const expGained = Math.max(10, Math.round(coin * 2));
            let updatedExpLive = await LiveUser.findByIdAndUpdate(
              liveUserDoc._id,
              { $inc: { roomExp: expGained } },
              { new: true }
            );
            if (updatedExpLive) {
              let leveledUp = false;
              let rExp = updatedExpLive.roomExp || 0;
              let rLevel = updatedExpLive.roomLevel || 1;
              let rTarget = updatedExpLive.roomTargetExp || 5250;
              while (rExp >= rTarget) {
                rExp -= rTarget;
                rLevel += 1;
                rTarget = Math.round(rTarget * 1.5);
                leveledUp = true;
              }
              if (leveledUp) {
                updatedExpLive = await LiveUser.findByIdAndUpdate(
                  liveUserDoc._id,
                  { $set: { roomExp: rExp, roomLevel: rLevel, roomTargetExp: rTarget } },
                  { new: true }
                );
              }
              await syncUserRoomProgress(updatedExpLive.userId, updatedExpLive);

              emitToRoomKeys(io, "roomExpUpdated", {
                roomExp: updatedExpLive.roomExp,
                roomTargetExp: updatedExpLive.roomTargetExp,
                roomLevel: updatedExpLive.roomLevel,
              }, giftRoomKeys);

              if (leveledUp) {
                emitToRoomKeys(io, "fanLevelUp", {
                  userName: receiverUser.name || "Fan",
                  hostName: updatedExpLive.roomName || updatedExpLive.name || "Host",
                  newLevel: updatedExpLive.roomLevel,
                }, giftRoomKeys);
              }
            }
          }
        }
      } catch (roomExpErr) {
        console.error("Error updating room EXP / in-room PK on gift:", roomExpErr);
      }

      // Save in-app Gift Notification & send FCM + Socket Notification to all recipients
      for (let i = 0; i < expTargetUsers.length; i++) {
        const recUser = expTargetUsers[i];
        const share = recipientShares[i] || 0;
        if (!recUser || !recUser._id) continue;
        const notifMsg = `🎁 ${senderUser.name} sent you ${gift.name || 'Gift'} x${count}!`;
        try {
          await Notification.create({
            receiverId: recUser._id,
            userId: senderUser._id,
            type: 2,
            giftImage: gift.image || gift.animation || "",
            title: "You received a Gift!",
            message: notifMsg,
            image: senderUser.profileImage || "",
          });
        } catch (nErr) {
          console.log("Gift notification DB save warning:", nErr.message);
        }

        if (recUser._id.toString() !== senderIdStr) {
          global.io.to(recUser._id.toString()).emit("giftNotification", {
            senderId: senderIdStr,
            senderName: senderUser.name || "User",
            senderImage: senderUser.profileImage || "",
            recipientId: recUser._id.toString(),
            giftName: gift.name || "Gift",
            giftImage: gift.image || "",
            count,
            coin: share,
            liveStreamingId: targetLiveRoom ? targetLiveRoom.toString() : "",
            message: notifMsg,
          });
        }

        if (!recUser.isBlock && recUser.fcm_token) {
          try {
            const adminPromise = await admin;
            const payload = {
              token: recUser.fcm_token,
              notification: {
                body: notifMsg,
                title: "You received a Gift!",
              },
              data: {
                senderProfileImage: senderUser.profileImage ? senderUser.profileImage.toString() : "",
                senderName: senderUser.name ? senderUser.name.toString() : "",
                senderId: senderIdStr,
                giftName: gift.name ? gift.name.toString() : "Gift",
                type: "GIFT",
              },
            };
            adminPromise.messaging().send(payload)
              .then((response) => console.log("Successfully sent Gift FCM: ", response))
              .catch((error) => console.log("Error sending Gift FCM: ", error));
          } catch (fcmErr) {
            console.log("FCM Error (Gift):", fcmErr);
          }
        }
      }

      // History Records (accurate per-recipient income rows for ALL_STAGE)
      console.log("[USERGIFT] Creating History records...");
      try {
        const dateStr = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        const userSpend = new History();
        userSpend.userId = senderUser._id;
        if (actualIsDiamond) {
          userSpend.diamond = coin;
          userSpend.coin = 0;
        } else {
          userSpend.coin = coin;
          userSpend.diamond = 0;
        }
        userSpend.type = 0;
        userSpend.isIncome = false;
        userSpend.receiverId = isAllStage ? null : receiverUser._id;
        userSpend.giftId = gift._id;
        userSpend.date = dateStr;
        await userSpend.save();
        console.log(`[USERGIFT] userSpend saved successfully for user: ${senderUser._id}`);

        for (let i = 0; i < expTargetUsers.length; i++) {
          const recUser = expTargetUsers[i];
          const share = recipientShares[i] || 0;
          const userEarn = new History();
          userEarn.receiverId = recUser._id;
          userEarn.diamond = 0; // EXP only, no spendable diamonds added
          userEarn.coin = 0;
          userEarn.giftValue = share;
          userEarn.type = 0;
          userEarn.isIncome = true;
          userEarn.userId = senderUser._id;
          userEarn.giftId = gift._id;
          userEarn.date = dateStr;
          await userEarn.save();
          console.log(`[USERGIFT] userEarn saved successfully for user: ${recUser._id} (share: ${share})`);
        }
      } catch (historyErr) {
        console.error("[USERGIFT] ERROR SAVING HISTORY:", historyErr);
      }

      // Update LiveUser diamond counter atomically if exists
      if (liveUserDoc) {
        await LiveUser.updateOne({ _id: liveUserDoc._id }, { $inc: { diamond: coin } });
      } else if (!isAllStage) {
        await LiveUser.updateOne({ userId: receiverUser._id }, { $inc: { diamond: coin } });
      }

      // Update LiveStreaming History atomically
      const liveStreamingId = data?.liveStreamingId || data?.liveStreamingHistoryId;
      if (liveStreamingId && mongoose.Types.ObjectId.isValid(liveStreamingId)) {
        await LiveStreamingHistory.updateOne(
          { _id: liveStreamingId },
          { $inc: { diamond: coin, gift: 1 } }
        );
      }
    } catch (error) {
      console.error("CRITICAL ERROR IN USERGIFT SOCKET:", error);
    }
  });

  socket.on("getUserProfile", async (data) => {
    console.log("=========  Get User Profile In Data =========", data);

    const user = await User.findById(data.userId);
    io.in(liveRoom).emit("getUserProfile", user);
  });

  socket.on("reaction", (data) => {
    console.log("========= reaction In Data =========", data);
    if (!data) return;
    const nowMs = Date.now();
    if (data.msgId) {
      if (!socket._seenReactionIds) socket._seenReactionIds = new Set();
      if (socket._seenReactionIds.has(data.msgId.toString())) return;
      socket._seenReactionIds.add(data.msgId.toString());
      if (socket._seenReactionIds.size > 100) socket._seenReactionIds.clear();
    }
    const targetRoom = data.liveRoom || data.liveStreamingId || liveRoom;
    if (targetRoom) {
      const payload = {
        ...data,
        msgId: data.msgId || `emoji_${data.userID || data.userId || socket.id}_${nowMs}`,
      };
      if (data.clientRendered === true) {
        socket.to(targetRoom.toString()).emit("reaction", payload);
      } else {
        io.in(targetRoom.toString()).emit("reaction", payload);
      }
    } else {
      console.log("ERROR: No target room found for reaction");
    }
  });

  //Chat Socket event
  socket.on("chat", async (data) => {
    try {
      console.log("========= Chat In Data =========", data);

      let receiverId = data?.receiverId || data?.receiverUserId;
      const actorId = getSocketActorId(socket);
      const senderId = (data?.senderId || data?.senderUserId || actorId || "").toString().trim();
      const topicId = (data?.topicId || data?.chatTopic || "").toString().trim();
      const messageType = data?.messageType;
      const clientMsgId = data?.clientMsgId ? String(data.clientMsgId) : "";

      if (!topicId || !senderId) {
        console.log("CRITICAL: Missing required IDs for chat event");
        return;
      }
      if (!mongoose.Types.ObjectId.isValid(topicId) || !mongoose.Types.ObjectId.isValid(senderId)) {
        socket.emit("chat", null, "Invalid topicId or senderId.");
        return;
      }
      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId) || (socket.data?.boundUserId && senderId !== socket.data.boundUserId)) {
        socket.emit("chat", null, "Unauthorized chat sender.");
        return;
      }

      // Fetch entities
      let [senderUser, chatTopic] = await Promise.all([
        User.findById(senderId),
        ChatTopic.findById(topicId).populate("senderId receiverId")
      ]);

      console.log(`Initial lookup - sender: ${!!senderUser}, topic: ${!!chatTopic}`);

      if (!chatTopic || !senderUser) {
        console.log(`CRITICAL: ChatTopic or Sender not found. TopicId: ${topicId}, SenderId: ${senderId}`);
        return;
      }

      // Enforce topic membership
      const topicSenderId = chatTopic.senderId?._id ? chatTopic.senderId._id.toString() : (chatTopic.senderId ? chatTopic.senderId.toString() : "");
      const topicReceiverId = chatTopic.receiverId?._id ? chatTopic.receiverId._id.toString() : (chatTopic.receiverId ? chatTopic.receiverId.toString() : "");
      if (senderId !== topicSenderId && senderId !== topicReceiverId) {
        socket.emit("chat", null, "Forbidden: you are not a member of this chat topic.");
        return;
      }

      // Resolve receiver from topic (never trust spoofed receiverId outside topic)
      receiverId = senderId === topicSenderId ? topicReceiverId : topicSenderId;

      // Enforce bidirectional Block check
      if (receiverId && mongoose.Types.ObjectId.isValid(receiverId)) {
        const isBlocked = await Block.exists({
          $or: [
            { from: senderId, to: receiverId },
            { from: receiverId, to: senderId },
          ],
        });
        if (isBlocked) {
          socket.emit("chat", null, "Cannot send message: user is blocked.");
          return;
        }
      }

      // Scoped dedup key by topicId:senderId:clientMsgId (AFTER auth/membership/block checks)
      if (clientMsgId) {
        global.__recentChatMsgIds = global.__recentChatMsgIds || new Map();
        const dedupKey = `${topicId}:${senderId}:${clientMsgId}`;
        const nowTs = Date.now();
        if (global.__recentChatMsgIds.has(dedupKey)) {
          console.log("Duplicate chat clientMsgId ignored:", dedupKey);
          return;
        }
        global.__recentChatMsgIds.set(dedupKey, nowTs);
        if (global.__recentChatMsgIds.size > 500) {
          for (const [k, ts] of global.__recentChatMsgIds) {
            if (nowTs - ts > 60000) global.__recentChatMsgIds.delete(k);
          }
        }
      }

      const receiverUser = receiverId ? await User.findById(receiverId) : null;
      console.log(`Receiver resolution - ID: ${receiverId}, user found: ${!!receiverUser}`);

      // 1. Process Logic based on MessageType
      let chat = new Chat();
      chat.senderId = senderId;
      chat.messageType = messageType;
      chat.message = data.message;
      chat.topicId = chatTopic._id;
      chat.chatBubble = (senderUser.chatBubble || data.chatBubble || "").toString();
      chat.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

      console.log(`Prepared Chat object: ${JSON.stringify(chat)}`);

      let dmIntimacyGain = 0;
      if (messageType == 0) {
        // Regular Text Message
        chat.image = null;
        chat.audio = null;
        chat.video = null;
      } else if (messageType == 1) {
        // Gift Message
        const {
          clampGiftDiamondPrice,
          computeGiftCost,
          awardGiftIntimacy,
        } = require("./server/gift/giftEconomy.helper");

        const giftData = data.gift;
        let gift = null;
        if (giftData) {
          const gid = typeof giftData === "string" ? giftData : (giftData._id || giftData.id);
          if (gid && mongoose.Types.ObjectId.isValid(gid)) {
            gift = await Gift.findById(gid);
          }
          if (!gift && giftData.name) {
            gift = await Gift.findOne({ name: giftData.name });
          }
        }

        if (!gift || gift.isActive === false) {
          return socket.emit("chat", null, "Gift not found or inactive.");
        }
        if (!receiverUser) {
          return socket.emit("chat", null, "Receiver user not found.");
        }

        const isSelfGift = senderUser._id.toString() === receiverUser._id.toString();
        if (isSelfGift) {
          return socket.emit("chat", null, "You cannot send a gift to yourself!");
        }

        const rawCount = data.count !== undefined ? Number(data.count) : 1;
        if (!Number.isInteger(rawCount) || rawCount <= 0 || rawCount > 9999) {
          return socket.emit("chat", null, "Gift count must be a positive integer.");
        }
        const count = rawCount;

        // Read isFree and price solely from DB Gift document
        const isGiftFree = Boolean(gift.isFree === true || Number(gift.coin) === 0);
        const unitD = clampGiftDiamondPrice(gift.coin, isGiftFree);
        const requestedCurrency = data.currencyType || (data.isDiamond === true || data.isDiamonds === true ? "diamond" : "coin");
        const cost = computeGiftCost(unitD, count, requestedCurrency, isGiftFree);

        const vipLv = effectiveVipLevel(senderUser);
        if (!isGiftFree && (cost.currencyType === "vipCoin" || cost.currencyType === "vipStar") && vipLv <= 0) {
          return socket.emit("chat", null, "Only VIP users can gift using VIP Coins or VIP Stars!");
        }

        let updatedSender = senderUser;
        if (!isGiftFree && cost.unitsNeeded > 0) {
          const balanceField =
            cost.currencyType === "vipStar"
              ? "starBalance"
              : cost.currencyType === "vipCoin"
                ? "vipCoinBalance"
                : cost.currencyType === "coin"
                  ? "coin"
                  : "diamond";
          const debited = await User.findOneAndUpdate(
            { _id: senderUser._id, [balanceField]: { $gte: cost.unitsNeeded } },
            {
              $inc: {
                [balanceField]: -cost.unitsNeeded,
                spentCoin: cost.diamondEquivalent,
              },
            },
            { new: true }
          );
          if (!debited) {
            return socket.emit("chat", null, `Insufficient balance (need ${cost.unitsNeeded} ${cost.currencyType}).`);
          }
          updatedSender = debited;
        }

        const diamondValue = cost.diamondEquivalent;
        const isDiamond = cost.currencyType !== "coin";
        chat.coin = diamondValue;

        const recInc = { receivedGiftCount: count };
        if (diamondValue > 0) {
          if (isDiamond) recInc.receivedGiftDiamonds = diamondValue;
          else recInc.receivedGiftCoins = diamondValue;
          recInc.totalGiftEarnings = diamondValue;
          recInc.exp = diamondValue;
        }
        await User.findByIdAndUpdate(receiverUser._id, { $inc: recInc });

        if (diamondValue > 0) {
          dmIntimacyGain = await awardGiftIntimacy(updatedSender._id, receiverUser._id, diamondValue);
        }

        const userSpend = new History();
        userSpend.userId = updatedSender._id;
        userSpend.coin = cost.currencyType === "coin" ? cost.unitsNeeded : 0;
        userSpend.diamond = cost.currencyType === "diamond" ? cost.unitsNeeded : (cost.currencyType === "coin" ? 0 : cost.diamondEquivalent);
        userSpend.paymentGateway =
          cost.currencyType === "vipCoin" || cost.currencyType === "vipStar"
            ? `${cost.currencyType}:${cost.unitsNeeded}`
            : cost.currencyType;
        userSpend.type = 0;
        userSpend.isIncome = false;
        userSpend.receiverId = receiverUser._id;
        userSpend.giftId = gift._id;
        userSpend.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userSpend.save();

        const userEarn = new History();
        userEarn.receiverId = receiverUser._id;
        userEarn.diamond = isDiamond ? diamondValue : 0;
        userEarn.coin = !isDiamond ? diamondValue : 0;
        userEarn.paymentGateway = cost.currencyType;
        userEarn.type = 0;
        userEarn.isIncome = true;
        userEarn.userId = updatedSender._id;
        userEarn.giftId = gift._id;
        userEarn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userEarn.save();

        const walletPayload = {
          userId: updatedSender._id.toString(),
          diamond: updatedSender.diamond || 0,
          coin: updatedSender.coin || 0,
          vipCoinBalance: updatedSender.vipCoinBalance || 0,
          starBalance: updatedSender.starBalance || 0,
        };
        global.io.to(updatedSender._id.toString()).emit("walletUpdate", walletPayload);
        socket.emit("walletUpdate", walletPayload);
      } else if (messageType == 2) {
        chat.image = data.message;
      } else if (messageType == 3) {
        chat.video = data.message;
      } else if (messageType == 4) {
        chat.audio = data.message;
      }

      // Check if receiver is currently active inside this chatRoom
      let receiverInRoom = false;
      if (receiverId) {
        try {
          const roomSockets = await global.io.in(topicId.toString()).fetchSockets();
          const recStr = receiverId.toString();
          receiverInRoom = roomSockets.some(
            (s) => s.id !== socket.id && getSocketActorId(s) === recStr
          );
        } catch (_) {}
      }
      if (receiverInRoom) {
        chat.isRead = true;
        chat.seenAt = new Date();
      }

      // 2. Save Chat and Update Topic
      chatTopic.chat = chat._id;
      console.log(`[CHAT] Attempting to save message type ${messageType} to topic ${topicId}...`);
      try {
        await chat.save();
        if (dmIntimacyGain > 0) {
          const freshTopic = await ChatTopic.findById(chatTopic._id).select("intimacyLevel");
          if (freshTopic) chatTopic.intimacyLevel = freshTopic.intimacyLevel;
        }
        await chatTopic.save();
      } catch (saveErr) {
        console.error("[CHAT] ERROR SAVING CHAT OR TOPIC:", saveErr);
        throw saveErr;
      }

      const emitPayload = chat.toObject ? chat.toObject() : Object.assign({}, chat);
      if (clientMsgId) emitPayload.clientMsgId = clientMsgId;
      if (dmIntimacyGain > 0) emitPayload.intimacyLevel = chatTopic.intimacyLevel;
      const roomIdStr = topicId.toString();
      global.io.in(roomIdStr).emit("chat", emitPayload);
      // Also notify sender & receiver globalRooms (excluding sockets already in chatRoom) so Chatlist updates live
      const userRooms = [receiverId, senderId].filter(Boolean).map((id) => id.toString());
      for (const uid of [...new Set(userRooms)]) {
        global.io.to(uid).except(roomIdStr).emit("chat", emitPayload);
      }
      console.log("[CHAT] Emission complete");

      // 4. Send FCM Notification to Receiver
      if (receiverUser && !receiverUser.isBlock && receiverUser.fcm_token) {
        const adminPromise = await admin;
        let bodyText = "New message";
        if (messageType == 0) bodyText = chat.message;
        else if (messageType == 1) bodyText = "🎁 Gift";
        else if (messageType == 2) bodyText = "📸 Image";
        else if (messageType == 3) bodyText = "🎥 Video";
        else if (messageType == 4) bodyText = "🎤 Audio";

        const payload = {
          token: receiverUser.fcm_token,
          notification: {
            body: bodyText,
            title: senderUser.name ? `Message from ${senderUser.name}` : "New Message",
          },
          data: {
            senderProfileImage: senderUser.profileImage ? senderUser.profileImage.toString() : "",
            senderName: senderUser.name ? senderUser.name.toString() : "",
            senderId: senderUser._id.toString(),
            chatRoom: topicId ? topicId.toString() : "",
            type: "CHAT",
          },
        };

        adminPromise
          .messaging()
          .send(payload)
          .then((response) => console.log("Successfully sent FCM: ", response))
          .catch((error) => console.log("Error sending FCM (non-fatal): ", error));
      }
      
      console.log(`[CHAT LOG] Message sent successfully to topic: ${topicId}`);
    } catch (error) {
      console.error("CRITICAL ERROR IN CHAT SOCKET HANDLER:", error);
    }
  });

  // Explicit chatRoom join (avoids handshake async race and supports room switching)
  socket.on("joinChatRoom", async (data) => {
    try {
      const topicId = (data?.topicId || data?.chatRoom || "").toString().trim();
      if (!topicId || !mongoose.Types.ObjectId.isValid(topicId)) return;
      const actorId = getSocketActorId(socket) || (!strictClientAuth ? (data?.userId || "").toString().trim() : "");
      if (!actorId && socket.data?.isAdmin !== true) return;
      const topic = await ChatTopic.findById(topicId).select("senderId receiverId").lean();
      if (!topic) return;
      const isParticipant =
        socket.data?.isAdmin === true ||
        String(topic.senderId) === actorId ||
        String(topic.receiverId) === actorId;
      if (!isParticipant) return;
      socket.join(topicId);
      socket.emit("chatRoomJoined", { topicId });
    } catch (err) {
      console.error("joinChatRoom error:", err.message);
    }
  });

  // WhatsApp-style Seen Receipts
  socket.on("markChatRead", async (data) => {
    try {
      const topicId = (data?.topicId || data?.chatRoom || "").toString().trim();
      if (!topicId || !mongoose.Types.ObjectId.isValid(topicId)) return;
      const actorId = getSocketActorId(socket) || (!strictClientAuth ? (data?.userId || "").toString().trim() : "");
      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) return;

      const topic = await ChatTopic.findById(topicId).select("senderId receiverId").lean();
      if (!topic) return;
      const topicSenderId = String(topic.senderId || "");
      const topicReceiverId = String(topic.receiverId || "");
      if (actorId !== topicSenderId && actorId !== topicReceiverId) return;

      const seenAt = new Date();
      const updateRes = await Chat.updateMany(
        { topicId, senderId: { $ne: actorId }, isRead: false },
        { $set: { isRead: true, seenAt } }
      );

      if (updateRes?.modifiedCount > 0) {
        const peerId = actorId === topicSenderId ? topicReceiverId : topicSenderId;
        const seenPayload = {
          topicId,
          seenBy: actorId,
          seenAt: seenAt.toISOString(),
        };
        global.io.in(topicId).emit("chatSeen", seenPayload);
        if (peerId) {
          global.io.to(peerId).except(topicId).emit("chatSeen", seenPayload);
        }
      }
    } catch (err) {
      console.error("markChatRead error:", err.message);
    }
  });

  // ===================== callRequest Socket (After API) =====================
  socket.on("callRequest", (data) => {
    try {
      console.log("========= callRequest In Data =========", data);
      if (!data || !data.receiverId) return;
      const actorId = getSocketActorId(socket);
      if (actorId && data.callerId && String(data.callerId) !== actorId && socket.data?.isAdmin !== true) {
        socket.emit("actionDenied", { action: "callRequest", message: "Forbidden: callerId does not match authenticated user." });
        return;
      }
      io.in(data.receiverId.toString()).emit("callRequest", data);
    } catch (err) {
      console.error("callRequest error:", err);
    }
  });

  // ===================== callConfirmed Socket (Receiver In Ringing) =====================
  socket.on("callConfirmed", async (data) => {
    try {
      console.log("========= callConfirmed In Data =========", data);
      if (!data || !data.callerId || !data.receiverId) return;
      if (!mongoose.Types.ObjectId.isValid(data.callerId) || !mongoose.Types.ObjectId.isValid(data.receiverId)) return;

      const actorId = getSocketActorId(socket);
      if (actorId && actorId !== String(data.callerId) && actorId !== String(data.receiverId) && socket.data?.isAdmin !== true) {
        socket.emit("actionDenied", { action: "callConfirmed", message: "Forbidden: actor is not a call participant." });
        return;
      }

      const [sender, receiver] = await Promise.all([
        User.findById(data.callerId),
        User.findById(data.receiverId),
      ]);
      if (!sender || !receiver) return;

      const chatTopic = await ChatTopic.findOne({
        $or: [
          {
            $and: [{ senderId: sender._id }, { receiverId: receiver._id }],
          },
          {
            $and: [{ senderId: receiver._id }, { receiverId: sender._id }],
          },
        ],
      });

      const chat = new Chat();

      if (chatTopic) {
        chatTopic.chat = chat._id;
        chatTopic.senderId = sender._id;
        chatTopic.receiverId = receiver._id;

        await chatTopic.save();
        chat.topicId = chatTopic._id;
      } else {
        const newChatTopic = new ChatTopic();

        newChatTopic.chat = chat._id;
        newChatTopic.senderId = sender._id;
        newChatTopic.receiverId = receiver._id;

        await newChatTopic.save();
        chat.topicId = newChatTopic._id;
      }
      chat.senderId = data.callerId;
      chat.callType = 1;
      chat.messageType = 5;
      chat.message = "📽 Video Call";
      chat.callId = callRoom; //historyId to be stored in callId of chat collection
      chat.audio = null;
      chat.video = null;
      chat.date = new Date().toLocaleString("en-US", {
        timeZone: "Asia/Kolkata",
      });

      await chat.save();

      sender.isBusy = true;
      await sender.save();
      console.log("=======sender busy in call Confirm=======", sender.isBusy);

      receiver.isBusy = true;
      await receiver.save();
      console.log("=======receiver busy in call Confirm =======", receiver.isBusy);

      console.log("=======callRoom in call Confirm=======", callRoom);

      if (callRoom) {
        io.in(callRoom).emit("callConfirmed", data);
      }
    } catch (err) {
      console.error("callConfirmed error:", err);
    }
  });

  // ===================== callAnswer Socket (Accept Call) =====================
  socket.on("callAnswer", async (data) => {
    try {
      console.log("========= callAnswer In Data =========", data);
      console.log("========= callAnswer In callRoom =========", callRoom);
      console.log("========= callAnswer In videoCallRoom =========", videoCallRoom);
      if (!data) return;

      const actorId = getSocketActorId(socket);
      const callDetail = callRoom && mongoose.Types.ObjectId.isValid(callRoom)
        ? await History.findById(callRoom)
        : null;

      if (callDetail && actorId) {
        const callerStr = callDetail.userId ? String(callDetail.userId) : "";
        const receiverStr = callDetail.receiverId ? String(callDetail.receiverId) : "";
        if (actorId !== callerStr && actorId !== receiverStr && socket.data?.isAdmin !== true) {
          socket.emit("actionDenied", { action: "callAnswer", message: "Forbidden: actor is not a call participant." });
          return;
        }
      } else if (actorId && (data.callerId || data.receiverId) && socket.data?.isAdmin !== true) {
        if (actorId !== String(data.callerId || "") && actorId !== String(data.receiverId || "")) {
          socket.emit("actionDenied", { action: "callAnswer", message: "Forbidden: actor is not a call participant." });
          return;
        }
      }

      const chat = callRoom ? await Chat.findOne({ callId: callRoom }) : null; //historyId

      if (!data.accept && callDetail) {
        if (callDetail.receiverId) {
          const receiver = await User.findById(callDetail.receiverId);
          if (receiver) {
            receiver.isBusy = false;
            receiver.isConnect = false;
            await receiver.save();
          }
        }

        if (callDetail.userId) {
          const user = await User.findById(callDetail.userId);
          if (user) {
            user.isBusy = false;
            await user.save();
            console.log("############### user busy in call Answer -----", user.isBusy);
          }
        }
        if (chat) {
          chat.callType = 2; // 2. decline
          chat.isRead = true;
          chat.messageType = 5;
          await chat.save();
        }
      }

      if (callRoom) {
        io.in(callRoom).emit("callAnswer", data);
      }
    } catch (err) {
      console.error("callAnswer error:", err);
    }
  });

  // ===================== callReceive Socket (Connect Call) =====================
  socket.on("callReceive", async (data) => {
    try {
      console.log("========= callReceive In Data =========", data);
      console.log("========= callReceive In videoCallRoom =========", videoCallRoom);

      const actorId = getSocketActorId(socket);
      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
        socket.emit("callReceiveError", { message: "Authentication required." });
        return;
      }

      if (!data?.callId || !mongoose.Types.ObjectId.isValid(data.callId.toString())) {
        socket.emit("callReceiveError", { message: "Valid callId is required." });
        return;
      }

      // Reject explicitly non-positive client coin values
      if (data.coin !== undefined && data.coin !== null && data.coin !== "") {
        const clientCoin = Number(data.coin);
        if (!Number.isFinite(clientCoin) || clientCoin <= 0) {
          socket.emit("callReceiveError", { message: "Call coin amount must be positive." });
          return;
        }
      }

      const callDetail = await History.findById(data.callId);
      if (!callDetail) {
        socket.emit("callReceiveError", { message: "Call record not found." });
        return;
      }

      const callerIdStr = callDetail.userId ? callDetail.userId.toString() : "";
      const receiverIdStr = callDetail.receiverId ? callDetail.receiverId.toString() : "";
      if (actorId !== callerIdStr && actorId !== receiverIdStr && socket.data?.isAdmin !== true) {
        socket.emit("callReceiveError", { message: "Forbidden: not a participant in this call." });
        return;
      }

      // Derive call rate strictly server-side from Setting
      let serverSetting = global.settingJSON;
      if (!serverSetting || serverSetting.videoCallCharge === undefined) {
        serverSetting = await Setting.findOne().sort({ createdAt: -1 }).select("videoCallCharge").lean();
      }
      const coin = Number(serverSetting?.videoCallCharge);
      if (!Number.isFinite(coin) || coin <= 0) {
        socket.emit("callReceiveError", { message: "Invalid server call rate." });
        return;
      }
      const diamondGain = coin;

      // Atomic debit from caller with $gte guard
      const sender = await User.findOneAndUpdate(
        { _id: callDetail.userId, coin: { $gte: coin } },
        { $inc: { coin: -coin, spentCoin: coin } },
        { new: true }
      );
      if (!sender) {
        socket.emit("callReceiveError", { message: `Insufficient coins (need ${coin}).` });
        return;
      }

      // Atomic credit to receiver
      const receiver = await User.findByIdAndUpdate(
        callDetail.receiverId,
        { $inc: { diamond: diamondGain } },
        { new: true }
      );

      // Call History
      await History.updateMany(
        { callUniqueId: data.callId.toString(), callConnect: false },
        {
          $set: {
            callConnect: true,
            callStartTime: new Date().toISOString(),
          },
        }
      );

      // Sender History
      await History.updateOne(
        { callUniqueId: data.callId.toString(), isIncome: false },
        { $inc: { coin: coin } }
      );

      // Receiver History
      await History.updateOne(
        { callUniqueId: data.callId.toString(), isIncome: true },
        { $inc: { diamond: diamondGain } }
      );

      if (videoCallRoom) {
        io.in(videoCallRoom).emit("callReceive", sender, receiver);
      } else if (data.videoCallRoom) {
        io.in(data.videoCallRoom).emit("callReceive", sender, receiver);
      }

      const chat = await Chat.findOne({ callId: videoCallRoom || data.callId.toString() });
      if (chat) {
        chat.callType = 1; //1. receive , 2. decline , 3. missCall
        chat.isRead = true;
        await chat.save();
      }
    } catch (err) {
      console.error("callReceive error:", err);
      socket.emit("callReceiveError", { message: "Failed to process call connect." });
    }
  });

  // ===================== callCancel Socket (Sender Cut Call) =====================
  socket.on("callCancel", async (data) => {
    try {
      console.log("========= callCancel In Data =========", data);
      console.log("========= callCancel In callRoom =========", callRoom);

      if (!callRoom) return;

      const actorId = getSocketActorId(socket);
      const history = mongoose.Types.ObjectId.isValid(callRoom)
        ? await History.findById(callRoom)
        : null;

      if (history && actorId) {
        const callerStr = history.userId ? String(history.userId) : "";
        const receiverStr = history.receiverId ? String(history.receiverId) : "";
        if (actorId !== callerStr && actorId !== receiverStr && socket.data?.isAdmin !== true) {
          socket.emit("actionDenied", { action: "callCancel", message: "Forbidden: actor is not a call participant." });
          return;
        }
      } else if (actorId && (data?.callerId || data?.receiverId) && socket.data?.isAdmin !== true) {
        if (actorId !== String(data?.callerId || "") && actorId !== String(data?.receiverId || "")) {
          socket.emit("actionDenied", { action: "callCancel", message: "Forbidden: actor is not a call participant." });
          return;
        }
      }

      console.log(" ================= callCancel emit =================");
      io.in(callRoom).emit("callCancel", data);

      const receiver = history?.receiverId ? await User.findById(history.receiverId) : null;
      const sender = history?.userId ? await User.findById(history.userId) : null;
      if (history) {
        if (receiver) {
          receiver.isBusy = false;
          await receiver.save();
          console.log("receiver busy false in call Cancel", receiver.isBusy);
        }

        if (sender) {
          sender.isBusy = false;
          await sender.save();
          console.log("sender busy false in call Cancel", sender.isBusy);
        }
      }
      const chatTopic = (sender && receiver)
        ? await ChatTopic.findOne({
            $or: [
              {
                $and: [{ senderId: sender._id }, { receiverId: receiver._id }],
              },
              {
                $and: [{ senderId: receiver._id }, { receiverId: sender._id }],
              },
            ],
          })
        : null;
      var newChatTopic;
      if (!chatTopic && sender && receiver) {
        newChatTopic = new ChatTopic();
      }
      const chat = await Chat.findOne({ callId: callRoom });

      if (chat && history) {
        console.log("SENDER &&&&&&&&&&&&&&&&&&&&", history.userId);
        chat.senderId = history.userId;
        chat.callType = 3; //3.missCall
        chat.isRead = true;
        await chat.save();

        const fcmSender = data?.callerId && mongoose.Types.ObjectId.isValid(data.callerId)
          ? await User.findById(data.callerId)
          : sender;
        const fcmReceiver = data?.receiverId && mongoose.Types.ObjectId.isValid(data.receiverId)
          ? await User.findById(data.receiverId)
          : receiver;

        if (fcmReceiver && fcmReceiver.fcm_token && fcmSender) {
          const adminPromise = await admin;

          const payload = {
            token: fcmReceiver.fcm_token,
            notification: {
              body: "Miscall you",
              title: fcmSender.name,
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
      }
    } catch (err) {
      console.error("callCancel error:", err);
    }
  });

  // ===================== callDisconnect Socket (Receiver Cut Call) =====================

  socket.on("callDisconnect", async (data) => {
    try {
      console.log("========= callDisconnect In Data =========", data);
      console.log("========= callDisconnect In callRoom =========", callRoom);

      let callQuery = "";
      if (callRoom) {
        callQuery = callRoom;
      } else if (videoCallRoom) {
        callQuery = videoCallRoom;
      } else if (data?.callId) {
        callQuery = data.callId.toString();
      }

      const callIdStr = (data?.callId || callQuery || "").toString();
      const endMs = Date.now();
      const endIso = new Date(endMs).toISOString();

      if (callQuery && mongoose.Types.ObjectId.isValid(callQuery)) {
        const history = await History.findById(callQuery);

        if (history) {
          const startMs = history.callStartTime ? new Date(history.callStartTime).getTime() : NaN;
          const durationSec = Number.isFinite(startMs) ? Math.max(0, Math.round((endMs - startMs) / 1000)) : 0;

          if (callIdStr) {
            const matchIds = mongoose.Types.ObjectId.isValid(callIdStr)
              ? [callIdStr, new mongoose.Types.ObjectId(callIdStr)]
              : [callIdStr];
            await History.updateMany(
              { callUniqueId: { $in: matchIds } },
              {
                $set: {
                  callEndTime: endIso,
                  duration: durationSec,
                },
              }
            );
          }

          const chat = await Chat.findOne({ callId: callQuery });
          if (chat) {
            chat.callDuration = moment.utc(durationSec * 1000).format("HH:mm:ss");
            chat.callType = 1; // 1. receive
            chat.isRead = true;
            chat.messageType = 5;
            await chat.save();
          }

          // Ensure both participants' isBusy cleared even if callHistory lookup is empty
          await Promise.all([
            history.receiverId ? User.findByIdAndUpdate(history.receiverId, { isBusy: false }) : null,
            history.userId ? User.findByIdAndUpdate(history.userId, { isBusy: false }) : null,
          ]);
        }
      }

      if (callIdStr) {
        const matchIds = mongoose.Types.ObjectId.isValid(callIdStr)
          ? [callIdStr, new mongoose.Types.ObjectId(callIdStr)]
          : [callIdStr];
        const callHistory = await History.find({ callUniqueId: { $in: matchIds } });

        if (callHistory.length > 0) {
          const receiver = callHistory[0].receiverId ? await User.findById(callHistory[0].receiverId) : null;
          if (receiver) {
            receiver.isBusy = false;
            await receiver.save();
            console.log("receiver busy in callDisconnect", receiver.isBusy);
          }

          const user = callHistory[0].userId ? await User.findById(callHistory[0].userId) : null;
          if (user) {
            user.isBusy = false;
            await user.save();
            console.log("user busy in callDisconnect---------", user.isBusy);
          }
        }
      }
    } catch (err) {
      console.error("callDisconnect error:", err);
    }
  });

  // ===================== Multi-Host / 5-Seat Hosting Events =====================

  const emitToUniqueRooms = (event, payload, roomIds) => emitToRoomKeys(io, event, payload, roomIds);

  const resolveSeatRoomKeys = async (data) => {
    const keys = new Set();
    const candidates = [data?.mongoId, data?.liveStreamingId, data?.liveRoom, liveRoom, mongoRoomId]
      .filter((v) => v && mongoose.Types.ObjectId.isValid(v.toString()));
    for (const c of candidates) keys.add(c.toString());

    let doc = null;
    if (candidates.length > 0) {
      try {
        doc = await LiveUser.findOne({
          $or: candidates.flatMap((cid) => [{ _id: cid }, { liveStreamingId: cid }]),
        }).select("_id liveStreamingId userId admins adminId").lean();
      } catch (_) {}
    }
    if (doc) {
      for (const rk of getRoomKeys(doc)) keys.add(rk);
      if (doc.userId) keys.add(doc.userId.toString());
      if (Array.isArray(doc.admins)) {
        for (const adm of doc.admins) {
          if (adm) keys.add(adm.toString());
        }
      }
      if (doc.adminId) keys.add(doc.adminId.toString());
    }
    return {
      doc,
      keys: Array.from(keys).filter(Boolean),
      hostId: doc?.userId ? doc.userId.toString() : null,
      admins: Array.isArray(doc?.admins) ? doc.admins.map((a) => a.toString()) : [],
    };
  };

  // Audience member requests to join a seat / stage / video call
  socket.on("requestSeat", async (data) => {
    console.log("========= requestSeat In Data =========", data);
    const actorId = getSocketActorId(socket);
    if (socket.data?.boundUserId && data?.userId && data.userId.toString() !== socket.data.boundUserId) {
      socket.emit("seatDenied", { reason: "unauthorized", message: "Identity mismatch." });
      return;
    }
    if (!actorId && !data?.userId) return;
    const targetHost = data?.liveUserRoom || data?.liveHostId || data?.liveUserId || liveUserRoom;
    const resolved = await resolveSeatRoomKeys(data);
    emitToUniqueRooms("requestSeat", data, [targetHost, resolved.hostId, ...resolved.admins, ...resolved.keys]);
  });

  // Host invites an audience member to a seat / stage
  socket.on("inviteSeat", async (data) => {
    console.log("========= inviteSeat In Data =========", data);
    const liveUser = await findLiveUserByPayload(data, liveRoom || mongoRoomId);
    const auth = await resolveActorAuth(socket, liveUser);
    if (!auth.isPrivileged) {
      socket.emit("seatDenied", { reason: "unauthorized", message: "Only Host or Room Admins can invite users to a seat." });
      return;
    }
    if (data?.seatIndex !== undefined && data?.seatIndex !== null && data?.seatIndex !== "") {
      const sIdx = Number(data.seatIndex);
      if (!Number.isInteger(sIdx) || sIdx < 0 || (liveUser && Array.isArray(liveUser.seats) && sIdx >= liveUser.seats.length)) {
        socket.emit("seatDenied", { reason: "invalid_seat", seatIndex: data.seatIndex, message: "Invalid seat index." });
        return;
      }
    }
    const resolved = await resolveSeatRoomKeys(data);
    if (data?.userId) {
      grantSeatApproval(resolved.keys, data.userId, data?.seatIndex);
      io.to(data.userId.toString()).emit("inviteSeat", data);
    }
  });

  // Host accepts a seat request
  socket.on("acceptSeat", async (data) => {
    console.log("========= acceptSeat In Data =========", data);
    const liveUser = await findLiveUserByPayload(data, liveRoom || mongoRoomId);
    const auth = await resolveActorAuth(socket, liveUser);
    if (!auth.isPrivileged) {
      socket.emit("seatDenied", { reason: "unauthorized", message: "Only Host or Room Admins can accept seat requests." });
      return;
    }
    const targetRoom = data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom;
    const resolved = await resolveSeatRoomKeys(data);
    if (data?.userId) {
      grantSeatApproval(resolved.keys, data.userId, data?.seatIndex);
    }
    emitToUniqueRooms("acceptSeat", data, [data && data.userId, targetRoom, ...resolved.keys]);
  });

  // Host declines a seat request (or invitee declines)
  socket.on("declineSeat", async (data) => {
    console.log("========= declineSeat In Data =========", data);
    const liveUser = await findLiveUserByPayload(data, liveRoom || mongoRoomId);
    const auth = await resolveActorAuth(socket, liveUser);
    const isSelfDecline = Boolean(auth.actorId && data?.userId && data.userId.toString() === auth.actorId);
    if (!auth.isPrivileged && !isSelfDecline) {
      socket.emit("seatDenied", { reason: "unauthorized", message: "Unauthorized to decline seat." });
      return;
    }
    const resolved = await resolveSeatRoomKeys(data);
    if (data?.userId) {
      revokeSeatApproval(resolved.keys, data.userId, data?.seatIndex);
    }
    emitToUniqueRooms("declineSeat", data, [data && data.userId, ...resolved.keys]);
  });

  // User successfully joins a seat
  socket.on("joinSeat", async (data) => {
    console.log("========= joinSeat In Data =========", data);
    const { mongoId, userId, agoraUID, name, profileImage, seatIndex, level } = data || {};

    let liveUser = null;
    if (mongoId && mongoose.Types.ObjectId.isValid(mongoId)) {
      try {
        liveUser = await LiveUser.findById(mongoId);
      } catch (err) {
        console.log("joinSeat findById error:", err.message);
      }
    }
    const lookupStreamId = data?.liveStreamingId || data?.liveRoom || liveRoom;
    if (!liveUser && lookupStreamId && mongoose.Types.ObjectId.isValid(lookupStreamId)) {
      liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: lookupStreamId }, { _id: lookupStreamId }] });
    }

    if (liveUser) {
      const joinActorId = (socket.data.boundUserId || userId || "").toString().trim();
      const gateResult = await checkRoomEntryGate(liveUser, joinActorId, {
        socket,
        password: data?.password,
        lockPassword: data?.lockPassword,
      });
      if (!gateResult.allowed) {
        socket.emit("seatDenied", {
          reason: gateResult.reason,
          message: gateResult.message,
          seatIndex,
        });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, data?.liveRoom || data?.liveStreamingId || liveRoom);
      for (const rk of roomKeys) socket.join(rk);
      const roomLv = Math.max(1, Number(liveUser.roomLevel) || 1);

      // Resolve Host's true VIP level & Room Premium so seats 11-30 are NEVER truncated
      let hostVipLevel = 0;
      let hasPremium = false;
      if (liveUser.userId && mongoose.Types.ObjectId.isValid(liveUser.userId)) {
        try {
          const [hostDoc, premExists] = await Promise.all([
            User.findById(liveUser.userId).select("vipLevel isVip").lean(),
            RoomPremium.exists({ userId: liveUser.userId, isActive: true, endDate: { $gt: new Date() } }),
          ]);
          hostVipLevel = effectiveVipLevel(hostDoc);
          hasPremium = Boolean(premExists);
        } catch (_) {}
      }

      const maxAllowed = liveUser.isPermanentAdminRoom
        ? MAX_SEATS_CAP
        : getMaxMicsForPolicy({ vipLevel: hostVipLevel, roomLevel: roomLv, hasRoomPremium: hasPremium });
      const currentMicTarget = Math.max(
        Number(liveUser.micCount) || 0,
        Array.isArray(liveUser.seats) ? liveUser.seats.length : 0,
        Math.min(10, maxAllowed)
      );
      const effectiveMics = liveUser.isPermanentAdminRoom
        ? Math.min(MAX_SEATS_CAP, Math.max(1, currentMicTarget))
        : normalizeMicCount(currentMicTarget, roomLv, hostVipLevel, hasPremium);
      liveUser.micCount = effectiveMics;
      liveUser.seats = resizeSeatsArray(liveUser.seats, effectiveMics);

      let idx = 1;
      if (seatIndex !== undefined && seatIndex !== null && seatIndex !== "") {
        const parsedIdx = Number(seatIndex);
        if (!Number.isInteger(parsedIdx) || parsedIdx < 0 || parsedIdx >= liveUser.seats.length) {
          socket.emit("seatDenied", {
            reason: "invalid_seat",
            seatIndex,
            message: `Invalid seat index ${seatIndex}.`,
          });
          return;
        }
        idx = parsedIdx;
      }

      const actorAuth = await resolveActorAuth(socket, liveUser);
      const hostIdStr = liveUser.userId ? liveUser.userId.toString() : "";
      const adminIds = Array.isArray(liveUser.admins) ? liveUser.admins.map((a) => a.toString()) : [];

      if (!actorAuth.isPrivileged && userId) {
        if (!actorAuth.actorId || actorAuth.actorId !== userId.toString()) {
          socket.emit("seatDenied", { reason: "unauthorized", seatIndex: idx, message: "Cannot join seat for another user." });
          return;
        }
      }

      // Resolve privileged status (target user or privileged actor placing an accepted user)
      let isPrivileged = actorAuth.isPrivileged;
      if (!isPrivileged && userId) {
        isPrivileged = userId.toString() === hostIdStr || adminIds.includes(userId.toString());
        if (!isPrivileged && mongoose.Types.ObjectId.isValid(userId)) {
          try {
            const uPriv = await User.findById(userId).select("isAppAdmin isAdmin");
            if (uPriv && (uPriv.isAppAdmin || uPriv.isAdmin)) isPrivileged = true;
          } catch (_) {}
        }
      }

      if (userId) {
        const targetSeat = liveUser.seats[idx];
        if (!isPrivileged && targetSeat && targetSeat.isLocked === true) {
          socket.emit("seatDenied", { reason: "locked", seatIndex: idx, message: "This seat is locked by the host/admin." });
          return;
        }
        if (!isPrivileged && targetSeat && targetSeat.userId && targetSeat.userId.toString() !== userId.toString()) {
          socket.emit("seatDenied", { reason: "occupied", seatIndex: idx, message: "This seat is already occupied." });
          return;
        }

        if (!isPrivileged) {
          const micPerm = (liveUser.micPermission || "Everyone").toString().trim().toLowerCase();
          if (micPerm === "admin & host only") {
            socket.emit("seatDenied", { reason: "admin_only", message: "Only Host & Room Admins can take a mic seat." });
            return;
          }
          if (micPerm === "followers only" && mongoose.Types.ObjectId.isValid(userId) && mongoose.Types.ObjectId.isValid(hostIdStr)) {
            const isFollower = await Follow.exists({ from: userId, to: hostIdStr });
            if (!isFollower) {
              socket.emit("seatDenied", { reason: "followers_only", message: "Follow the host first to take a mic seat." });
              return;
            }
          }
          if (micPerm === "invite only") {
            const approved = consumeSeatApproval(roomKeys, userId, idx);
            if (!approved) {
              socket.emit("seatDenied", { reason: "invite_only", seatIndex: idx, message: "Host approval / invite for this seat is required." });
              return;
            }
          }
        }
      }

      if (userId) {
        socket.data = socket.data || {};
        if (!socket.data.activeUserId) socket.data.activeUserId = userId.toString();
        if (!socket.data.activeRoomIds) socket.data.activeRoomIds = new Set();
        socket.data.activeRoomIds.add(liveUser._id.toString());
        if (liveUser.liveStreamingId) socket.data.activeRoomIds.add(liveUser.liveStreamingId.toString());
        await clearUserFromOtherRooms(io, userId, [
          liveUser._id.toString(),
          liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : "",
          ...roomKeys,
        ]);
      }

      // Preserve mute state across in-room seat swaps
      let preservedMuted = false;
      let preservedVideoMuted = false;
      if (userId) {
        const existingUserSeat = liveUser.seats.find(
          (seat) => seat && seat.userId && seat.userId.toString() === userId.toString()
        );
        if (existingUserSeat) {
          preservedMuted = Boolean(existingUserSeat.isMuted);
          preservedVideoMuted = Boolean(existingUserSeat.isVideoMuted);
        }
      }

      // Ensure one user can join one seat only: clear any previous seat for this userId in this room
      liveUser.seats.forEach((seat, i) => {
        if (seat && seat.userId && seat.userId.toString() === (userId || "").toString() && i !== idx) {
          liveUser.seats[i] = makeEmptySeat(i, seat);
        }
      });
      let userFrame = data.currentFrame || data.frame || "";
      let userVip = data.vipLevel || 0;
      let userUniqueId = data.uniqueId ? data.uniqueId.toString().trim() : "";
      let resolvedSeatName = (name || "").toString().trim();
      let resolvedSeatImage = (profileImage || "").toString().trim();
      let resolvedLevel = Number(level) || 1;
      if (userId && mongoose.Types.ObjectId.isValid(userId)) {
        try {
          const u = await User.findById(userId).select("name idName profileImage currentFrame vipLevel isVip uniqueId level");
          if (u) {
            // Only display a frame if the user has explicitly equipped one; never auto-force vip_badge frames
            userFrame = (u.currentFrame || "").toString();
            userVip = userVip || u.vipLevel || (u.isVip ? 1 : 0);
            if (u.uniqueId) {
              userUniqueId = u.uniqueId.toString();
            }
            if (!resolvedSeatName || resolvedSeatName === "User") {
              resolvedSeatName = (u.name || u.idName || "User").toString().trim();
            }
            if (!resolvedSeatImage) {
              resolvedSeatImage = (u.profileImage || "").toString();
            }
            if (u.level && resolvedLevel <= 1) {
              resolvedLevel = Number(u.level) || 1;
            }
          }
        } catch (_) {}
      }
      if (!resolvedSeatName) resolvedSeatName = "User";
      if (!userUniqueId && userId) {
        userUniqueId = userId.toString().substring(0, 8);
      }

      // Ensure occupant is also marked active in liveUser.view AND synced in LiveView so counts never drift
      const streamKeyStr = liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : (data.liveStreamingId || "");
      if (userId) {
        if (!Array.isArray(liveUser.view)) liveUser.view = [];
        const vIdx = liveUser.view.findIndex((v) => v && v.userId && v.userId.toString() === userId.toString());
        if (vIdx >= 0) {
          liveUser.view[vIdx].isAdd = true;
          liveUser.view[vIdx].name = resolvedSeatName;
          liveUser.view[vIdx].uniqueId = userUniqueId;
          if (resolvedSeatImage) liveUser.view[vIdx].profileImage = resolvedSeatImage;
        } else {
          liveUser.view.push({
            userId,
            uniqueId: userUniqueId,
            name: resolvedSeatName,
            profileImage: resolvedSeatImage,
            liveStreamingId: streamKeyStr,
            isAdd: true,
          });
        }
        liveUser.markModified("view");

        const liveViewStreamId = liveUser.liveStreamingId || (mongoose.Types.ObjectId.isValid(streamKeyStr) ? streamKeyStr : null);
        if (liveViewStreamId && mongoose.Types.ObjectId.isValid(userId) && mongoose.Types.ObjectId.isValid(liveViewStreamId)) {
          await LiveView.updateOne(
            { userId, liveStreamingId: liveViewStreamId },
            {
              $set: {
                userId,
                name: resolvedSeatName,
                profileImage: resolvedSeatImage,
                liveStreamingId: liveViewStreamId,
              },
            },
            { upsert: true }
          ).catch(() => {});
          await LiveStreamingHistory.findByIdAndUpdate(liveViewStreamId, {
            userView: getActiveViews(liveUser).length,
          }).catch(() => {});
        }
      }

      liveUser.seats[idx] = {
        userId,
        uniqueId: userUniqueId,
        agoraUID,
        name: resolvedSeatName,
        profileImage: resolvedSeatImage,
        isMuted: preservedMuted,
        isVideoMuted: preservedVideoMuted,
        isLocked: Boolean(liveUser.seats[idx] && liveUser.seats[idx].isLocked === true),
        level: resolvedLevel,
        currentFrame: userFrame,
        vipLevel: userVip,
        seatIndex: idx,
      };
      liveUser.markModified("seats");
      await liveUser.save();

      // Notify everyone in the room about the new seat occupant and active views across all room keys
      emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
      emitToUniqueRooms("view", getActiveViews(liveUser), roomKeys);
    }
  });

  // User leaves a seat
  socket.on("leaveSeat", async (data) => {
    console.log("========= leaveSeat In Data =========", data);
    const { mongoId, seatIndex, userId } = data || {};

    let liveUser = null;
    if (mongoId && mongoose.Types.ObjectId.isValid(mongoId)) {
      try {
        liveUser = await LiveUser.findById(mongoId);
      } catch (err) {
        console.log("leaveSeat findById error:", err.message);
      }
    }
    const streamId = data?.liveStreamingId || data?.liveRoom || liveRoom;
    if (!liveUser && streamId && mongoose.Types.ObjectId.isValid(streamId)) {
      liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: streamId }, { _id: streamId }] });
    }

    if (liveUser && liveUser.seats && Array.isArray(liveUser.seats)) {
      const auth = await resolveActorAuth(socket, liveUser);
      const roomKeys = getRoomKeys(liveUser, data?.liveRoom || data?.liveStreamingId || liveRoom);
      let changed = false;

      if (seatIndex !== undefined && seatIndex >= 0 && seatIndex < liveUser.seats.length && liveUser.seats[seatIndex]) {
        const prev = liveUser.seats[seatIndex];
        const prevUid = prev.userId ? prev.userId.toString() : "";
        if (auth.isPrivileged || (auth.actorId && prevUid === auth.actorId)) {
          liveUser.seats[seatIndex] = makeEmptySeat(seatIndex, prev);
          changed = true;
        }
      }
      const targetUid = userId ? userId.toString() : auth.actorId;
      if (targetUid && (auth.isPrivileged || (auth.actorId && targetUid === auth.actorId))) {
        liveUser.seats.forEach((seat, idx) => {
          if (seat && seat.userId && seat.userId.toString() === targetUid) {
            liveUser.seats[idx] = makeEmptySeat(idx, seat);
            changed = true;
          }
        });
      }

      if (changed) {
        liveUser.markModified("seats");
        await liveUser.save();
        emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
      }
    }
  });

  // Host removes an occupant from a seat (protect host from being removed)
  socket.on("removeSeat", async (data) => {
    try {
      console.log("========= removeSeat In Data =========", data);
      const { mongoId, liveStreamingId, seatIndex } = data || {};
      const lookupId = (mongoId || liveStreamingId || liveRoom || "").toString().trim();

      if (lookupId && mongoose.Types.ObjectId.isValid(lookupId)) {
        const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
        if (!liveUser) return;
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("seatDenied", { reason: "unauthorized", message: "Only Host or Room Admins can remove someone from a seat." });
          return;
        }
        const idx = Number(seatIndex);
        if (!Number.isInteger(idx) || idx < 0 || !Array.isArray(liveUser.seats) || !liveUser.seats[idx]) {
          socket.emit("seatDenied", { reason: "invalid_seat", seatIndex, message: "Invalid seat index." });
          return;
        }
        const removedUserId = liveUser.seats[idx].userId;
        if (removedUserId && liveUser.userId && removedUserId.toString() === liveUser.userId.toString()) {
          socket.emit("kickDenied", { message: "Room owner cannot be removed from stage!" });
          return;
        }
        liveUser.seats[idx] = makeEmptySeat(idx, liveUser.seats[idx]);
        liveUser.markModified("seats");
        await liveUser.save();

        emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, data?.liveRoom || liveRoom));
        if (removedUserId) {
          io.to(removedUserId.toString()).emit("removedFromSeat", { seatIndex: idx, userId: removedUserId.toString() });
        }
      }
    } catch (err) {
      console.error("removeSeat Error:", err);
    }
  });

  // Host/Admin mutes/unmutes an occupant (or occupant mutes/unmutes self)
  socket.on("muteSeat", async (data) => {
    try {
      console.log("========= muteSeat In Data =========", data);
      const { mongoId, liveStreamingId, seatIndex, mute } = data || {};
      const lookupId = (mongoId || liveStreamingId || data?.liveRoom || liveRoom || "").toString().trim();

      if (lookupId && mongoose.Types.ObjectId.isValid(lookupId)) {
        const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
        if (!liveUser) return;
        const idx = Number(seatIndex);
        if (!Number.isInteger(idx) || idx < 0 || !Array.isArray(liveUser.seats) || !liveUser.seats[idx]) {
          socket.emit("seatDenied", { reason: "invalid_seat", seatIndex, message: "Invalid seat index." });
          return;
        }
        const occupantId = liveUser.seats[idx].userId ? liveUser.seats[idx].userId.toString() : "";
        const auth = await resolveActorAuth(socket, liveUser);
        const isSelfMute = Boolean(auth.actorId && occupantId && auth.actorId === occupantId);
        if (!auth.isPrivileged && !isSelfMute) {
          socket.emit("seatDenied", { reason: "unauthorized", message: "Only Host, Room Admins, or the seat occupant can mute/unmute." });
          return;
        }
        liveUser.seats[idx].isMuted = Boolean(mute);
        liveUser.markModified("seats");
        await liveUser.save();

        emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, data?.liveRoom || liveRoom));
        if (occupantId) {
          io.to(occupantId).emit("muteUpdate", { mute: Boolean(mute), seatIndex: idx, userId: occupantId });
        }
      }
    } catch (err) {
      console.error("muteSeat Error:", err);
    }
  });

  // Toggle seat lock status
  socket.on("lockSeat", async (data) => {
    try {
      console.log("========= lockSeat In Data =========", data);
      const { liveStreamingId, mongoId, seatIndex, lock } = data || {};
      const lookupId = (mongoId || liveStreamingId || data?.liveRoom || liveRoom || "").toString().trim();
      if (!mongoose.Types.ObjectId.isValid(lookupId)) return;

      const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
      if (!liveUser) return;
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("seatDenied", { reason: "unauthorized", message: "Only Host or Room Admins can lock/unlock seats." });
        return;
      }
      const idx = Number(seatIndex);
      if (!Number.isInteger(idx) || idx < 0 || !Array.isArray(liveUser.seats) || !liveUser.seats[idx]) {
        socket.emit("seatDenied", { reason: "invalid_seat", seatIndex, message: "Invalid seat index." });
        return;
      }
      liveUser.seats[idx].isLocked = Boolean(lock);
      liveUser.markModified("seats");
      await liveUser.save();

      emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, data?.liveRoom || liveRoom));
    } catch (err) {
      console.error("lockSeat Error:", err);
    }
  });

  // Update participant camera status
  socket.on("updateSeatVideo", async (data) => {
    try {
      console.log("========= updateSeatVideo In Data =========", data);
      const { mongoId, liveStreamingId, seatIndex, isVideoMuted } = data || {};
      const lookupId = (mongoId || liveStreamingId || data?.liveRoom || liveRoom || "").toString().trim();
      if (!lookupId || !mongoose.Types.ObjectId.isValid(lookupId)) return;

      const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
      if (!liveUser) return;
      const idx = Number(seatIndex);
      if (!Number.isInteger(idx) || idx < 0 || !Array.isArray(liveUser.seats) || !liveUser.seats[idx]) return;
      const occupantId = liveUser.seats[idx].userId ? liveUser.seats[idx].userId.toString() : "";
      const auth = await resolveActorAuth(socket, liveUser);
      const isSelf = Boolean(auth.actorId && occupantId && auth.actorId === occupantId);
      if (!auth.isPrivileged && !isSelf) {
        socket.emit("seatDenied", { reason: "unauthorized", message: "Unauthorized to update seat video." });
        return;
      }
      liveUser.seats[idx].isVideoMuted = Boolean(isVideoMuted);
      liveUser.markModified("seats");
      await liveUser.save();

      const rKeys = getRoomKeys(liveUser, data?.liveRoom || liveRoom);
      emitToUniqueRooms("seatUpdate", liveUser.seats, rKeys);
      emitToUniqueRooms("updateSeatVideo", data, rKeys);
    } catch (err) {
      console.error("updateSeatVideo Error:", err);
    }
  });

  // PK BATTLE EVENTS
  socket.on("sendPKChallenge", async (data) => {
    console.log("========= sendPKChallenge =========", data);
    if (data.hostBId) {
      io.in(data.hostBId).emit("receivePKChallenge", data);
    }
  });

  socket.on("acceptPKChallenge", async (data) => {
    console.log("========= acceptPKChallenge =========", data);
    if (data.hostAId) io.in(data.hostAId).emit("pkChallengeAccepted", data);
    if (data.hostBId) io.in(data.hostBId).emit("pkChallengeAccepted", data);
  });

  socket.on("declinePKChallenge", async (data) => {
    console.log("========= declinePKChallenge =========", data);
    if (data.hostAId) io.in(data.hostAId).emit("pkChallengeDeclined", data);
  });

  socket.on("endRoom", async (data) => {
    try {
      const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
      const mongoId = data?.mongoId;
      const hostUserId = data?.userId || data?.hostUserId;

      let lu = null;
      if (mongoId && mongoose.Types.ObjectId.isValid(mongoId)) {
        lu = await LiveUser.findById(mongoId);
      }
      if (!lu && targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
        lu = await LiveUser.findOne({
          $or: [
            { liveStreamingId: new mongoose.Types.ObjectId(targetRoom) },
            { _id: new mongoose.Types.ObjectId(targetRoom) },
          ],
        });
      }
      const actorAuth = await resolveActorAuth(socket, lu);
      if (!actorAuth.isAuthenticated) {
        socket.emit("actionDenied", { action: "endRoom", message: "Authentication required." });
        return;
      }
      const callerId = actorAuth.actorId;
      if (!lu && callerId && mongoose.Types.ObjectId.isValid(callerId)) {
        lu = await LiveUser.findOne({ userId: new mongoose.Types.ObjectId(callerId) });
      }
      const auth = lu ? await resolveActorAuth(socket, lu) : actorAuth;
      const isAppAdminForce =
        auth.isAppAdmin &&
        (data?.forceEnd === true || data?.closedByAdmin === true || (data?.isAdminClose === true && data?.isHostExit !== true));

      if (lu) {
        if (lu.isPermanentAdminRoom === true || lu.isFamilyRoom === true) {
          if (callerId && Array.isArray(lu.view)) {
            for (const v of lu.view) {
              if (v && v.userId && v.userId.toString() === callerId) v.isAdd = false;
            }
            lu.markModified("view");
          }
          if (callerId && Array.isArray(lu.seats)) {
            for (let i = 0; i < lu.seats.length; i++) {
              const s = lu.seats[i];
              if (s && s.userId && s.userId.toString() === callerId) {
                lu.seats[i] = makeEmptySeat(i, s);
              }
            }
            lu.markModified("seats");
          }
          if (auth.isHost || auth.isAppAdmin) {
            lu.isHostOffline = true;
          }
          await lu.save();
          const activeViews = getActiveViews(lu);
          for (const key of getRoomKeys(lu, targetRoom)) {
            io.in(key).emit("view", activeViews);
            io.in(key).emit("seatUpdate", lu.seats);
          }
          return;
        }
        const isHostLeaving = auth.isHost;
        const activeAdmins = getActiveNonHostAdminsInRoom(lu, io, callerId);

        if (!isAppAdminForce && isHostLeaving && activeAdmins.length > 0) {
          console.log(`[Socket endRoom] Host ${lu.userId} left room ${lu._id}, keeping live under admins:`, activeAdmins);
          await markHostOfflineKeepRoom(lu, {
            activeAdmins,
            io,
            extraRoomId: targetRoom,
          });
          return;
        }

        if (!isAppAdminForce && !isHostLeaving) {
          if (callerId && Array.isArray(lu.view)) {
            for (const v of lu.view) {
              if (v && v.userId && v.userId.toString() === callerId) v.isAdd = false;
            }
            lu.markModified("view");
          }
          if (callerId && Array.isArray(lu.seats)) {
            for (let i = 0; i < lu.seats.length; i++) {
              const s = lu.seats[i];
              if (s && s.userId && s.userId.toString() === callerId) {
                lu.seats[i] = makeEmptySeat(i, s);
              }
            }
            lu.markModified("seats");
          }
          await lu.save();
          const activeViews = getActiveViews(lu);
          for (const key of getRoomKeys(lu, targetRoom)) {
            io.in(key).emit("view", activeViews);
            io.in(key).emit("seatUpdate", lu.seats);
          }
          return;
        }

        await closeAndDeleteRoom(lu, {
          io,
          extraRoomId: targetRoom,
          message: "The room has been ended.",
        });
        console.log(`[Socket] endRoom closed LiveUser ${lu._id}`);
        return;
      }

      if (hostUserId && mongoose.Types.ObjectId.isValid(hostUserId) && isAppAdminForce) {
        await LiveUser.deleteMany({
          userId: new mongoose.Types.ObjectId(hostUserId),
          isPermanentAdminRoom: { $ne: true },
          isFamilyRoom: { $ne: true },
        });
        await User.findByIdAndUpdate(hostUserId, { isLive: false, isBusy: false });
      }

      if (targetRoom && isAppAdminForce) {
        console.log(`[Socket] Room ${targetRoom} ended by admin`);
        io.in(targetRoom.toString()).emit("roomEnded", {
          liveStreamingId: targetRoom.toString(),
          message: "The room has been closed.",
        });
        io.emit("roomClosedGlobally", {
          liveStreamingId: targetRoom.toString(),
        });
      }
    } catch (err) {
      console.error("[Socket] endRoom error:", err);
    }
  });

  // Admin explicit close room
  socket.on("adminCloseRoom", async (data) => {
    console.log("========= adminCloseRoom =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId;
    if (targetRoom || data?.mongoId) {
      try {
        const lu = await findLiveUserByPayload(data, targetRoom);
        const auth = await resolveActorAuth(socket, lu);
        const canClose = auth.isAppAdmin || (lu && auth.isHost);
        if (!canClose) {
          socket.emit("adminActionDenied", { action: "adminCloseRoom", message: "Unauthorized: only App Admin or Room Owner can close this room." });
          return;
        }
        const roomKeys = getRoomKeys(lu, targetRoom);
        if (lu) {
          if (lu.isPermanentAdminRoom === true || lu.isFamilyRoom === true) {
            return;
          }
          clearGiftPkTimer(lu._id);
          roomMediaState.delete(lu._id.toString());
          await User.findByIdAndUpdate(lu.userId, { isLive: false, isBusy: false });
          if (lu.liveStreamingId) {
            await LiveView.deleteMany({ liveStreamingId: lu.liveStreamingId }).catch(() => {});
          }
          await lu.deleteOne();
        }
        emitToUniqueRooms(
          "roomEnded",
          {
            liveStreamingId: (lu?.liveStreamingId || targetRoom || "").toString(),
            message: "The room has been closed by an Admin.",
          },
          roomKeys
        );
        for (const rk of roomKeys) {
          io.emit("roomClosedGlobally", { liveStreamingId: rk });
        }
      } catch (e) {
        console.error("adminCloseRoom error:", e);
      }
    }
  });

  // Admin update room title, skin, announcement
  socket.on("adminUpdateRoom", async (data) => {
    console.log("========= adminUpdateRoom =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId;
    if (targetRoom || data?.mongoId) {
      try {
        const lu = await findLiveUserByPayload(data, targetRoom);
        if (!lu) return;
        const auth = await resolveActorAuth(socket, lu);
        if (!auth.isPrivileged) {
          socket.emit("adminActionDenied", { action: "adminUpdateRoom", message: "Unauthorized: only App Admin, Host, or Room Admin can update room details." });
          return;
        }
        const userUpdate = {};
        const reqRoomName = data.roomName !== undefined ? data.roomName : data.roomTitle;
        if (reqRoomName && reqRoomName.toString().trim().length > 0) {
          const trimmed = reqRoomName.toString().trim();
          lu.roomTitle = trimmed;
          lu.roomName = trimmed;
          if (lu.isPermanentAdminRoom) {
            lu.name = trimmed;
            userUpdate.name = trimmed;
          }
          userUpdate.roomName = trimmed;
        }
        const reqImg = data.roomImage !== undefined ? data.roomImage : (data.coverImage !== undefined ? data.coverImage : data.profileImage);
        if (reqImg !== undefined) {
          lu.roomImage = reqImg;
          userUpdate.roomImage = reqImg;
          if (data.coverImage !== undefined || lu.isPermanentAdminRoom) lu.coverImage = reqImg;
          if (data.profileImage !== undefined || lu.isPermanentAdminRoom) {
            lu.profileImage = reqImg;
            lu.adminImage = reqImg;
            userUpdate.profileImage = reqImg;
          }
        }
        if (data.roomSkin) {
          lu.roomSkin = data.roomSkin;
          lu.theme = data.theme || data.roomSkin;
          userUpdate.roomSkin = data.roomSkin;
        } else if (data.theme) {
          lu.theme = data.theme;
        }
        if (data.roomTopic) {
          lu.roomTopic = data.roomTopic;
          userUpdate.roomTopic = data.roomTopic;
        }
        if (data.announcement !== undefined) {
          lu.announcement = data.announcement;
          userUpdate.roomAnnouncement = data.announcement;
        }
        if (data.roomPresentation !== undefined) {
          lu.roomPresentation = data.roomPresentation.toString().trim();
          userUpdate.roomPresentation = lu.roomPresentation;
        }
        if (Object.keys(userUpdate).length > 0 && lu.userId && lu.isPermanentAdminRoom) {
          await User.findByIdAndUpdate(lu.userId, userUpdate).catch(() => {});
        }
        await lu.save();

        const roomKeys = getRoomKeys(lu, targetRoom);
        emitToUniqueRooms(
          "roomDetailsUpdated",
          {
            liveStreamingId: (lu.liveStreamingId || targetRoom || lu._id).toString(),
            mongoId: lu._id.toString(),
            roomTitle: lu.roomTitle,
            roomName: lu.roomName,
            roomSkin: lu.roomSkin,
            roomTopic: lu.roomTopic,
            coverImage: lu.coverImage,
            roomImage: lu.roomImage,
          },
          roomKeys
        );
        emitToUniqueRooms(
          "roomProfileUpdate",
          {
            liveRoom: (lu.liveStreamingId || targetRoom || lu._id).toString(),
            roomName: lu.roomName,
            roomTitle: lu.roomTitle,
            roomImage: lu.roomImage,
          },
          roomKeys
        );
      } catch (e) {
        console.error("adminUpdateRoom error:", e);
      }
    }
  });

  // Admin kick user from room (Room Owner cannot be kicked)
  socket.on("adminKickUser", async (data) => {
    console.log("========= adminKickUser =========", data);
    const { targetRoom, kickedUserId } = data || {};
    if (targetRoom && kickedUserId) {
      try {
        const liveUser = await findLiveUserByPayload(data, targetRoom);
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("adminActionDenied", { action: "adminKickUser", message: "Unauthorized to kick user." });
          return;
        }
        if (liveUser && liveUser.userId && liveUser.userId.toString() === kickedUserId.toString()) {
          socket.emit("kickDenied", { message: "Room owner cannot be kicked!" });
          return;
        }
        if (liveUser) {
          if (!Array.isArray(liveUser.blockedUsers)) liveUser.blockedUsers = [];
          if (!liveUser.blockedUsers.includes(kickedUserId.toString())) {
            liveUser.blockedUsers.push(kickedUserId.toString());
            liveUser.markModified("blockedUsers");
          }
          if (Array.isArray(liveUser.seats)) {
            liveUser.seats.forEach((s, idx) => {
              if (s && s.userId && s.userId.toString() === kickedUserId.toString()) {
                liveUser.seats[idx] = makeEmptySeat(idx, s);
              }
            });
            liveUser.markModified("seats");
          }
          if (Array.isArray(liveUser.view)) {
            liveUser.view.forEach((v) => {
              if (v && v.userId && v.userId.toString() === kickedUserId.toString()) {
                v.isAdd = false;
              }
            });
            liveUser.markModified("view");
          }
          await liveUser.save();
          const roomKeys = getRoomKeys(liveUser, targetRoom);
          emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
          emitToUniqueRooms("view", getActiveViews(liveUser), roomKeys);
        }
        io.in(kickedUserId.toString()).emit("userKickedByAdmin", {
          targetRoom,
          message: "You have been removed from this room by the Admin.",
        });
      } catch (e) {
        console.error("adminKickUser error:", e);
      }
    }
  });

  // ONLY Room Owner can restore a kicked/blocked user from the room
  socket.on("unblockUserFromRoom", async (data) => {
    try {
      const targetRoom = (data?.liveStreamingId || data?.liveRoom || "").toString();
      const targetUserId = (data?.userId || "").toString();
      if (!targetRoom || !targetUserId) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (!liveUser || !liveUser.userId) return;
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isHost && !auth.isAppAdmin) {
        socket.emit("kickDenied", { message: "Only the Room Owner can remove a kicked user!" });
        return;
      }
      liveUser.blockedUsers = (liveUser.blockedUsers || []).filter((id) => id.toString() !== targetUserId);
      liveUser.markModified("blockedUsers");
      await liveUser.save();
      emitToUniqueRooms("userUnkickedFromRoom", { liveStreamingId: targetRoom, userId: targetUserId }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.error("unblockUserFromRoom error:", e);
    }
  });

  // TRUTH & DARE EVENTS
  socket.on("truthDareJoin", async (data) => {
    console.log("========= truthDareJoin =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
    const actorId = getSocketActorId(socket);
    if (socket.data?.boundUserId && data?.userId && data.userId.toString() !== socket.data.boundUserId) {
      return;
    }
    if (!actorId && !data?.userId) return;
    const liveUser = await findLiveUserByPayload(data, targetRoom);
    emitToUniqueRooms("truthDareJoin", data, getRoomKeys(liveUser, targetRoom));
  });

  socket.on("truthDareLeaveSeat", async (data) => {
    console.log("========= truthDareLeaveSeat =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
    const liveUser = await findLiveUserByPayload(data, targetRoom);
    const auth = await resolveActorAuth(socket, liveUser);
    if (!auth.isPrivileged && data?.userId && auth.actorId !== data.userId.toString()) {
      return;
    }
    emitToUniqueRooms("truthDareLeaveSeat", data, getRoomKeys(liveUser, targetRoom));
  });

  socket.on("truthDareStartSpin", async (data) => {
    console.log("========= truthDareStartSpin =========", data);
    const { occupiedSeats } = data || {};
    const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
    if (!targetRoom) return;

    const liveUser = await findLiveUserByPayload(data, targetRoom);
    if (liveUser) {
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "truthDareStartSpin", message: "Only Host or Room Admins can spin the Truth & Dare wheel." });
        return;
      }
    } else if (!getSocketActorId(socket)) {
      socket.emit("actionDenied", { action: "truthDareStartSpin", message: "Unauthorized." });
      return;
    }

    const roomKeys = getRoomKeys(liveUser, targetRoom);
    emitToUniqueRooms("truthDareStartSpin", data, roomKeys);

    // Select random occupied seat after 3 seconds (simulating turntable rotation)
    const spinTimer = setTimeout(() => {
      let pool = (Array.isArray(occupiedSeats) && occupiedSeats.length > 0)
        ? occupiedSeats
        : [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

      let seat1 = pool[Math.floor(Math.random() * pool.length)];
      let poolRemaining = pool.filter((s) => s !== seat1);
      let seat2 = poolRemaining.length > 0
        ? poolRemaining[Math.floor(Math.random() * poolRemaining.length)]
        : (seat1 + 1) % 10;

      console.log(`========= truthDareResult ========= liveRoom: ${targetRoom} seat1: ${seat1} seat2: ${seat2}`);
      emitToUniqueRooms("truthDareResult", { seat1, seat2 }, roomKeys);
    }, 3000);
    if (typeof spinTimer.unref === "function") spinTimer.unref();
  });

  socket.on("truthDareCompleteDare", async (data) => {
    try {
      console.log("========= truthDareCompleteDare =========", data);
      const { userId, userName, giftImage } = data || {};
      const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const actorId = getSocketActorId(socket);
      if (!actorId || !mongoose.Types.ObjectId.isValid(actorId)) {
        socket.emit("actionDenied", { action: "truthDareCompleteDare", message: "Authentication required." });
        return;
      }
      if (userId && userId.toString() !== actorId) {
        socket.emit("actionDenied", { action: "truthDareCompleteDare", message: "User mismatch." });
        return;
      }

      const [liveUser, actorDoc] = await Promise.all([
        findLiveUserByPayload(data, targetRoom),
        User.findById(actorId).select("name profileImage").lean().catch(() => null),
      ]);
      const resolvedName = (actorDoc?.name || userName || "Player").toString();
      const resolvedImage = (actorDoc?.profileImage || "").toString();
      const resolvedGiftImage = (giftImage || "Images/IconsImage/gift.png").toString();
      const roomKeys = getRoomKeys(liveUser, targetRoom);

      emitToUniqueRooms(
        "truthDareCompleteDare",
        {
          liveRoom: targetRoom,
          userId: actorId,
          userName: resolvedName,
          diamonds: 0,
          completed: true,
        },
        roomKeys
      );

      // Emit standard [giftPayload, senderSummary, receiverSummary] array expected by all room screens
      const dareGiftPayload = {
        liveStreamingId: targetRoom,
        senderUserId: actorId,
        senderUserName: resolvedName,
        senderUserImage: resolvedImage,
        receiverUserId: actorId,
        receiverUserName: resolvedName,
        receiverUserImage: resolvedImage,
        gift: {
          _id: "truth_dare_celebration",
          name: "Truth & Dare Completion",
          image: resolvedGiftImage,
          animation: "",
          animationType: "none",
          animationStyle: "pulse_aura",
          coin: 0,
        },
        coin: 0,
        count: 1,
        isDiamond: false,
        isDareReward: true,
        date: new Date().toISOString(),
      };
      emitToUniqueRooms(
        "gift",
        [
          dareGiftPayload,
          { _id: actorId, name: resolvedName, profileImage: resolvedImage },
          { _id: actorId, name: resolvedName, profileImage: resolvedImage, coin: 0 },
        ],
        roomKeys
      );
      emitToUniqueRooms(
        "comment",
        {
          liveStreamingId: targetRoom,
          message: `🎭 ${resolvedName} successfully completed the Dare!`,
          user: "System",
          image: "",
          userID: "system",
        },
        roomKeys
      );
    } catch (err) {
      console.error("truthDareCompleteDare error:", err);
    }
  });

  // --- VIDEO ROOM SYNC EVENTS (registered synchronously at connection scope) ---
  socket.on("playVideo", async (data) => {
    try {
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom || "").toString();
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "playVideo", message: "Only Host or Room Admins can control video playback." });
          return;
        }
        await persistRoomMediaState(liveUser, { isPlaying: true });
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "playVideo", message: "Unauthorized." });
        return;
      }
      emitToUniqueRooms("onPlayVideo", { ...data, liveRoom: targetRoom }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.error("playVideo error:", e);
    }
  });

  socket.on("pauseVideo", async (data) => {
    try {
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom || "").toString();
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "pauseVideo", message: "Only Host or Room Admins can control video playback." });
          return;
        }
        await persistRoomMediaState(liveUser, { isPlaying: false });
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "pauseVideo", message: "Unauthorized." });
        return;
      }
      emitToUniqueRooms("onPauseVideo", { ...data, liveRoom: targetRoom }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.error("pauseVideo error:", e);
    }
  });

  socket.on("seekVideo", async (data) => {
    try {
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom || "").toString();
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "seekVideo", message: "Only Host or Room Admins can control video playback." });
          return;
        }
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "seekVideo", message: "Unauthorized." });
        return;
      }
      emitToUniqueRooms("onSeekVideo", { ...data, liveRoom: targetRoom }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.error("seekVideo error:", e);
    }
  });

  socket.on("changeVideo", async (data) => {
    try {
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom || "").toString();
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "changeVideo", message: "Only Host or Room Admins can change room video." });
          return;
        }
        if (data?.videoUrl) {
          await persistRoomMediaState(liveUser, { videoUrl: data.videoUrl.toString() });
        }
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "changeVideo", message: "Unauthorized." });
        return;
      }
      emitToUniqueRooms("onChangeVideo", { ...data, liveRoom: targetRoom }, getRoomKeys(liveUser, targetRoom));
    } catch (e) {
      console.error("changeVideo error:", e);
    }
  });

  socket.on("disconnect", async () => {
    const hasOtherSocketForUser = (uid, roomCheck = null) => {
      if (!uid) return false;
      const uidStr = uid.toString();
      const checkSet = roomCheck
        ? new Set(
            (Array.isArray(roomCheck) ? roomCheck : [roomCheck])
              .filter(Boolean)
              .map((v) => v.toString())
          )
        : null;
      for (const [sid, s] of io.sockets.sockets) {
        if (sid === socket.id || !s.connected) continue;
        try {
          const qGlobal = s.handshake?.query?.globalRoom?.toString();
          if (!checkSet && qGlobal === uidStr) return true;
          if (s.data && s.data.activeUserId === uidStr) {
            if (!checkSet) return true;
            if (s.data.activeRoomIds) {
              for (const rc of checkSet) {
                if (s.data.activeRoomIds.has(rc)) return true;
              }
            }
          }
          if (s.handshake?.query?.obj) {
            const o = JSON.parse(s.handshake.query.obj);
            const sShow = (o?.showUserRoom || "").toString();
            const sHost = (o?.liveUserRoom || "").toString();
            const sLive = (o?.liveRoom || "").toString();
            const sMongo = (o?.mongoId || "").toString();
            if (sShow === uidStr || sHost === uidStr) {
              if (!checkSet) return true;
              if ((sLive && checkSet.has(sLive)) || (sMongo && checkSet.has(sMongo))) {
                return true;
              }
            }
          }
        } catch (_) {}
      }
      return false;
    };

    try {
      // Only mark offline globally if user has no remaining connected sockets & no active live room
      if (globalRoom) {
        console.log("check In globalRoom Disconnect +++++++++++++++++++++", globalRoom);
        const stillConnected = hasOtherSocketForUser(globalRoom);
        if (!stillConnected) {
          const activeHostedRoom = mongoose.Types.ObjectId.isValid(globalRoom)
            ? await LiveUser.exists({ userId: globalRoom })
            : null;
          const user = mongoose.Types.ObjectId.isValid(globalRoom) ? await User.findById(globalRoom) : null;
          if (user) {
            user.isOnline = false;
            if (!activeHostedRoom) {
              user.isBusy = false;
              user.isLive = false;
            }
            await user.save();
          }
        }
      }

      const trackedViewerUid = (socket.data?.activeUserId || showUserRoom || "").toString();
      const disconnectingUid = (trackedViewerUid || liveUserRoom || "").toString();
      const targetRoomId = liveRoom || mongoRoomId;
      const trackedRoomIds = new Set(socket.data?.activeRoomIds ? Array.from(socket.data.activeRoomIds) : []);
      if (targetRoomId) trackedRoomIds.add(targetRoomId.toString());

      // Host socket disconnect protection: do NOT immediately auto-close room on transient network drops
      const isHostSocket =
        (showUserRoom && liveUserRoom && showUserRoom.toString() === liveUserRoom.toString()) ||
        (!showUserRoom && liveUserRoom && (!trackedViewerUid || trackedViewerUid === liveUserRoom.toString()));

      // Viewer / participant disconnect cleanup: vacate view + any seat occupied by disconnecting user across tracked/occupied rooms (grace 6s)
      if (trackedViewerUid && mongoose.Types.ObjectId.isValid(trackedViewerUid)) {
        try {
          const discUserStr = trackedViewerUid.toString();
          setTimeout(async () => {
            try {
              if (hasOtherSocketForUser(discUserStr)) return;
              const roomDocs = await LiveUser.find({
                $or: [
                  { "seats.userId": discUserStr },
                  { "seats.userId": new mongoose.Types.ObjectId(discUserStr) },
                  { view: { $elemMatch: { userId: discUserStr, isAdd: true } } },
                  ...(Array.from(trackedRoomIds)
                    .filter((id) => mongoose.Types.ObjectId.isValid(id))
                    .flatMap((id) => [{ _id: id }, { liveStreamingId: id }])),
                ],
              });
              for (const roomDoc of roomDocs) {
                if (!roomDoc) continue;
                const docId = roomDoc._id.toString();
                const streamId = roomDoc.liveStreamingId ? roomDoc.liveStreamingId.toString() : docId;
                if (hasOtherSocketForUser(discUserStr, docId) || hasOtherSocketForUser(discUserStr, streamId)) continue;
                // User-created room hosts have dedicated host disconnect protection below
                const isRegularHost = !roomDoc.isPermanentAdminRoom && !roomDoc.isFamilyRoom && roomDoc.userId && roomDoc.userId.toString() === discUserStr;
                if (isRegularHost) continue;
                await vacateUserInRoom(io, roomDoc, discUserStr, {
                  targetRoom: streamId,
                  allowHostSeatClear: true,
                });
              }
            } catch (timerErr) {
              console.log("viewer disconnect grace timer error:", timerErr.message);
            }
          }, 6000);
        } catch (viewerDiscErr) {
          console.log("viewer disconnect cleanup error:", viewerDiscErr.message);
        }
      }

      if (isHostSocket && disconnectingUid) {
        let hostRoomDoc = null;
        if (mongoRoomId && mongoose.Types.ObjectId.isValid(mongoRoomId)) {
          hostRoomDoc = await LiveUser.findById(mongoRoomId);
        }
        if (!hostRoomDoc && targetRoomId && mongoose.Types.ObjectId.isValid(targetRoomId)) {
          hostRoomDoc = await LiveUser.findOne({
            $or: [{ liveStreamingId: targetRoomId }, { _id: targetRoomId }],
          });
        }
        if (!hostRoomDoc && mongoose.Types.ObjectId.isValid(disconnectingUid)) {
          hostRoomDoc = await LiveUser.findOne({ userId: disconnectingUid });
        }

        // Only act on this host's own room if host doesn't already have a new active socket
        if (
          hostRoomDoc &&
          hostRoomDoc.userId &&
          hostRoomDoc.userId.toString() === disconnectingUid &&
          !hasOtherSocketForUser(disconnectingUid, [
            hostRoomDoc.liveStreamingId,
            hostRoomDoc._id,
          ])
        ) {
          const trackedDocId = hostRoomDoc._id.toString();
          const trackedStreamId = hostRoomDoc.liveStreamingId ? hostRoomDoc.liveStreamingId.toString() : null;
          // If this socket was explicitly bound to a different room ID, do not touch a newer room
          if (
            targetRoomId &&
            targetRoomId.toString() !== trackedDocId &&
            targetRoomId.toString() !== trackedStreamId
          ) {
            return;
          }

          // Grace window (120 seconds): allow network/app-switch reconnects without killing active room
          setTimeout(async () => {
            try {
              const latestDoc = await LiveUser.findById(trackedDocId);
              if (!latestDoc) return;
              // If host reconnected via another socket in the meantime, do nothing!
              if (hasOtherSocketForUser(disconnectingUid, [trackedStreamId, trackedDocId])) {
                return;
              }
              const activeAdmins = getActiveNonHostAdminsInRoom(latestDoc, io, disconnectingUid);
              const activeViewers = getActiveViews(latestDoc);
              const hasNonHostViewer = activeViewers.some(
                (v) => v && v.userId && v.userId.toString() !== disconnectingUid
              );
              let hasConnectedRoomSocket = false;
              try {
                const keys = getRoomKeys(latestDoc, trackedStreamId || liveRoom);
                for (const key of keys) {
                  const sids = io?.sockets?.adapter?.rooms?.get(key);
                  if (sids && sids.size > 0) {
                    hasConnectedRoomSocket = true;
                    break;
                  }
                }
              } catch (_) {}

              if (activeAdmins.length > 0) {
                await markHostOfflineKeepRoom(latestDoc, {
                  activeAdmins,
                  io,
                  extraRoomId: trackedStreamId || liveRoom,
                });
                console.log("[disconnect grace] Host offline; keeping room alive under Admin supervision.");
              } else if (latestDoc.isPermanentAdminRoom === true || latestDoc.isFamilyRoom === true) {
                await markHostOfflineKeepRoom(latestDoc, {
                  activeAdmins: [],
                  io,
                  extraRoomId: trackedStreamId || liveRoom,
                });
              } else if (hasNonHostViewer || activeViewers.length > 1 || hasConnectedRoomSocket) {
                // Viewers or connected room sockets are still active; preserve room instead of kicking users out
                await markHostOfflineKeepRoom(latestDoc, {
                  activeAdmins: [],
                  io,
                  extraRoomId: trackedStreamId || liveRoom,
                });
                console.log("[disconnect grace] Active viewers/sockets remain; preserving room instead of closing.");
              } else {
                // Truly abandoned room with no host reconnect, no admins, no viewers, and no sockets after 2 minutes
                await closeAndDeleteRoom(latestDoc, { io, extraRoomId: trackedStreamId || liveRoom });
                console.log("[disconnect grace] Cleaned up abandoned LiveUser:", trackedDocId);
              }
            } catch (graceErr) {
              console.log("disconnect grace timer error:", graceErr.message);
            }
          }, 120000);
        }
      }
    } catch (discErr) {
      console.error("socket disconnect handler error:", discErr);
    }

    if ((videoCallRoom && !callRoom) || (callRoom && !videoCallRoom)) {
      try {
        let callQuery = "";
        if (callRoom) {
          callQuery = callRoom;
        } else if (videoCallRoom) {
          callQuery = videoCallRoom;
        }

        if (callQuery && mongoose.Types.ObjectId.isValid(callQuery)) {
          const history = await History.findById(callQuery);
          const endMs = Date.now();
          const endIso = new Date(endMs).toISOString();

          if (history) {
            const startMs = history.callStartTime ? new Date(history.callStartTime).getTime() : NaN;
            const durationSec = Number.isFinite(startMs) ? Math.max(0, Math.round((endMs - startMs) / 1000)) : 0;
            const matchIds = [callQuery.toString(), new mongoose.Types.ObjectId(callQuery)];

            await History.updateMany(
              { callUniqueId: { $in: matchIds } },
              {
                $set: {
                  callEndTime: endIso,
                  duration: durationSec,
                },
              }
            );

            const chat = await Chat.findOne({ callId: callQuery });
            if (chat) {
              chat.callDuration = moment.utc(durationSec * 1000).format("HH:mm:ss");
              chat.callType = 1; // 1. receive
              chat.isRead = true;
              chat.messageType = 5;
              await chat.save();
            }

            await Promise.all([
              history.userId ? User.findByIdAndUpdate(history.userId, { isBusy: false }) : null,
              history.receiverId ? User.findByIdAndUpdate(history.receiverId, { isBusy: false }) : null,
            ]);
          }

          // Set Call StartTime To EndTime Duration In Chat List
          if (callRoom && history) {
            const startMs = history.callStartTime ? new Date(history.callStartTime).getTime() : NaN;
            const durationSec = Number.isFinite(startMs) ? Math.max(0, Math.round((endMs - startMs) / 1000)) : 0;
            const chat = await Chat.findOne({ callId: callRoom });
            if (chat) {
              chat.callDuration = moment.utc(durationSec * 1000).format("HH:mm:ss");
              chat.callType = 1; // 1. receive
              chat.isRead = true;
              chat.messageType = 5;
              await chat.save();
            }
          }
        }
      } catch (callDiscErr) {
        console.error("disconnect call cleanup error:", callDiscErr);
      }
    }
  });

  socket.on("changeRoomMode", async (data) => {
    try {
      console.log("========= changeRoomMode =========", data);
      const { liveRoom: reqRoom, mode, videoUrl, trackName, isPlaying } = data || {};
      const targetRoom = (reqRoom || data?.liveStreamingId || liveRoom || "").toString();
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "changeRoomMode", message: "Only Host or Room Admins can change room mode." });
          return;
        }
        if (mode) {
          liveUser.mode = mode.toString().trim();
          await liveUser.save();
        }
        const mediaPatch = {};
        if (videoUrl !== undefined) mediaPatch.videoUrl = (videoUrl || "").toString();
        if (trackName !== undefined) mediaPatch.trackName = (trackName || "").toString();
        if (isPlaying !== undefined) mediaPatch.isPlaying = Boolean(isPlaying);
        if (Object.keys(mediaPatch).length > 0) {
          await persistRoomMediaState(liveUser, mediaPatch);
        }
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "changeRoomMode", message: "Unauthorized." });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, targetRoom);
      emitToUniqueRooms(
        "roomModeChanged",
        {
          liveRoom: targetRoom,
          mode,
          videoUrl: videoUrl || "",
          trackName: trackName || "",
          isPlaying: Boolean(isPlaying),
        },
        roomKeys
      );
      emitToUniqueRooms("roomSettingsUpdate", { mode }, roomKeys);
    } catch (err) {
      console.log("changeRoomMode DB sync error:", err.message);
    }
  });

  socket.on("roomMusicState", async (data) => {
    try {
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || liveRoom || "").toString();
      if (!targetRoom) return;
      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "roomMusicState", message: "Only Host or Room Admins can control room music." });
          return;
        }
        await persistRoomMediaState(liveUser, {
          trackName: (data?.trackName || "").toString(),
          isPlaying: Boolean(data?.isPlaying),
        });
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "roomMusicState", message: "Unauthorized." });
        return;
      }
      emitToUniqueRooms(
        "roomMusicState",
        {
          liveRoom: targetRoom,
          trackName: data?.trackName || "",
          isPlaying: Boolean(data?.isPlaying),
        },
        getRoomKeys(liveUser, targetRoom)
      );
    } catch (err) {
      console.log("roomMusicState error:", err.message);
    }
  });

  socket.on("requestRoomEntry", (data) => {
    const targetHost = data?.hostId || data?.liveUserRoom || liveUserRoom;
    const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
    emitToUniqueRooms("requestRoomEntry", data, [targetHost, targetRoom]);
  });

  socket.on("approveRoomEntry", async (data) => {
    try {
      const liveUser = await findLiveUserByPayload(data, liveRoom || mongoRoomId);
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "approveRoomEntry", message: "Only Host or Room Admins can approve room entry." });
        return;
      }
      if (data?.userId) {
        grantApprovedRoomEntry(liveUser || data?.liveRoom || data?.liveStreamingId || liveRoom, data.userId);
        io.to(data.userId.toString()).emit("roomEntryApproved", data);
      }
    } catch (err) {
      console.log("approveRoomEntry error:", err.message);
    }
  });

  socket.on("declineRoomEntry", async (data) => {
    try {
      const liveUser = await findLiveUserByPayload(data, liveRoom || mongoRoomId);
      const auth = await resolveActorAuth(socket, liveUser);
      if (!auth.isPrivileged) {
        socket.emit("actionDenied", { action: "declineRoomEntry", message: "Only Host or Room Admins can decline room entry." });
        return;
      }
      if (data?.userId) {
        io.to(data.userId.toString()).emit("roomEntryDeclined", data);
      }
    } catch (err) {
      console.log("declineRoomEntry error:", err.message);
    }
  });

  socket.on("changeVideoUrl", async (data) => {
    try {
      console.log("========= changeVideoUrl =========", data);
      const { videoUrl, youtubeVideoId, title, thumbnail } = data || {};
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || liveRoom || "").toString();
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "changeVideoUrl", message: "Only Host or Room Admins can change video URL." });
          return;
        }
        await persistRoomMediaState(liveUser, {
          videoUrl: (videoUrl || "").toString(),
          youtubeVideoId: (youtubeVideoId || "").toString(),
          mediaTitle: (title || "").toString(),
          mediaThumbnail: (thumbnail || "").toString(),
          isPlaying: true,
        });
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "changeVideoUrl", message: "Unauthorized." });
        return;
      }

      emitToUniqueRooms(
        "videoUrlChanged",
        {
          liveRoom: targetRoom,
          videoUrl,
          youtubeVideoId,
          title,
          thumbnail,
        },
        getRoomKeys(liveUser, targetRoom)
      );
    } catch (err) {
      console.log("changeVideoUrl error:", err.message);
    }
  });

  socket.on("updateVideoUrl", async (data) => {
    try {
      console.log("========= updateVideoUrl =========", data);
      const { videoUrl, youtubeVideoId, title, thumbnail } = data || {};
      const targetRoom = (data?.liveRoom || data?.liveStreamingId || liveRoom || "").toString();
      if (!targetRoom) return;

      const liveUser = await findLiveUserByPayload(data, targetRoom);
      if (liveUser) {
        const auth = await resolveActorAuth(socket, liveUser);
        if (!auth.isPrivileged) {
          socket.emit("actionDenied", { action: "updateVideoUrl", message: "Only Host or Room Admins can update video URL." });
          return;
        }
        await persistRoomMediaState(liveUser, {
          videoUrl: (videoUrl || "").toString(),
          youtubeVideoId: (youtubeVideoId || "").toString(),
          mediaTitle: (title || "").toString(),
          mediaThumbnail: (thumbnail || "").toString(),
          isPlaying: true,
        });
      } else if (!getSocketActorId(socket)) {
        socket.emit("actionDenied", { action: "updateVideoUrl", message: "Unauthorized." });
        return;
      }

      emitToUniqueRooms(
        "videoUrlChanged",
        {
          liveRoom: targetRoom,
          videoUrl,
          youtubeVideoId,
          title,
          thumbnail,
        },
        getRoomKeys(liveUser, targetRoom)
      );
    } catch (err) {
      console.log("updateVideoUrl error:", err.message);
    }
  });

  // Sync fresh room state (seats, active views, admins, persisted media & PK timer) without overwriting active occupants
  socket.on("syncRoomState", async (data) => {
    try {
      const targetId = (data?.mongoId || data?.liveStreamingId || liveRoom || mongoRoomId || "").toString().trim();
      if (!targetId || !mongoose.Types.ObjectId.isValid(targetId)) return;
      const lu = await LiveUser.findOne({ $or: [{ _id: targetId }, { liveStreamingId: targetId }] });
      if (!lu) return;

      const syncActorId = (socket.data.boundUserId || data?.userId || "").toString().trim();
      const gateResult = await checkRoomEntryGate(lu, syncActorId, {
        socket,
        password: data?.password,
        lockPassword: data?.lockPassword,
      });
      if (!gateResult.allowed) {
        socket.emit("roomAccessDenied", {
          reason: gateResult.reason,
          message: gateResult.message,
          liveStreamingId: lu.liveStreamingId ? lu.liveStreamingId.toString() : targetId,
          mongoId: lu._id.toString(),
        });
        return;
      }

      for (const rk of getRoomKeys(lu, targetId)) socket.join(rk);

      // Hydrate any seat missing name/uniqueId cleanly from User DB
      let seatsDirty = false;
      if (Array.isArray(lu.seats)) {
        for (let i = 0; i < lu.seats.length; i++) {
          const s = lu.seats[i];
          if (s && s.userId && (!s.name || s.name.toString().trim() === "" || !s.uniqueId || s.uniqueId.toString().trim() === "")) {
            try {
              if (mongoose.Types.ObjectId.isValid(s.userId)) {
                const u = await User.findById(s.userId).select("name idName uniqueId profileImage currentFrame vipLevel level").lean();
                if (u) {
                  if (!s.name || s.name.toString().trim() === "") s.name = u.name || u.idName || "User";
                  if (!s.uniqueId || s.uniqueId.toString().trim() === "") s.uniqueId = u.uniqueId ? u.uniqueId.toString() : u._id.toString().substring(0, 8);
                  if (!s.profileImage && u.profileImage) s.profileImage = u.profileImage;
                  if (!s.currentFrame && u.currentFrame) s.currentFrame = u.currentFrame;
                  seatsDirty = true;
                }
              }
            } catch (_) {}
          }
        }
      }
      if (seatsDirty) {
        lu.markModified("seats");
        await lu.save();
      }

      const media = getRoomMediaSnapshot(lu);
      let pkState = lu.pkState ? { ...lu.pkState } : { isActive: false };
      if (pkState.isActive) {
        const rem = computeLivePkRemainingTime(pkState);
        if (rem <= 0) {
          pkState = (await finalizeGiftPk(io, lu._id, targetId)) || { ...pkState, isActive: false, remainingTime: 0 };
        } else {
          pkState.remainingTime = rem;
        }
      }

      socket.emit("roomStateSynced", {
        liveStreamingId: lu.liveStreamingId ? lu.liveStreamingId.toString() : lu._id.toString(),
        mongoId: lu._id.toString(),
        seats: lu.seats || [],
        view: getActiveViews(lu),
        admins: lu.admins || [],
        micCount: lu.micCount || (lu.seats ? lu.seats.length : 10),
        roomLevel: lu.roomLevel || 1,
        mode: lu.mode || "chat",
        videoUrl: media.videoUrl || "",
        youtubeVideoId: media.youtubeVideoId || "",
        mediaTitle: media.mediaTitle || "",
        mediaThumbnail: media.mediaThumbnail || "",
        trackName: media.trackName || "",
        isPlaying: Boolean(media.isPlaying),
        chatClearedAt: media.chatClearedAt || null,
        pkState,
      });
    } catch (err) {
      console.warn("syncRoomState warn:", err.message);
    }
  });

  // Deferred async DB status updates & ownership-checked room joins after all socket.on listeners are synchronously registered
  void (async () => {
    try {
      if (canJoinGlobalRoom && validGlobalRoom && mongoose.Types.ObjectId.isValid(validGlobalRoom)) {
        console.log("check In globalRoom Connect ==================>", validGlobalRoom);
        const user = await User.findById(validGlobalRoom);
        if (user) {
          user.isOnline = true;
          await user.save();
        }
      }
      if (validChatRoom) {
        if (mongoose.Types.ObjectId.isValid(validChatRoom)) {
          const topic = await ChatTopic.findById(validChatRoom).select("senderId receiverId").lean();
          const isParticipant = Boolean(
            topic &&
            effectiveActorId &&
            (String(topic.senderId) === effectiveActorId || String(topic.receiverId) === effectiveActorId)
          );
          if (isParticipant || socket.data.isAdmin === true) {
            socket.join(validChatRoom);
            console.log(`[SOCKET CONNECT] User ${socket.id} verified & joined chatRoom: ${validChatRoom}`);
          } else {
            console.warn(`[SOCKET CONNECT] Denied chatRoom join for ${socket.id}: ${validChatRoom}`);
          }
        }
      }
      const handshakeRoomTarget = (liveRoom || mongoRoomId || "").toString().trim();
      if (handshakeRoomTarget) {
        const lu = await findLiveUserByPayload({ liveRoom, mongoId: mongoRoomId }, handshakeRoomTarget);
        if (lu) {
          const gateResult = await checkRoomEntryGate(lu, effectiveActorId, { socket });
          if (gateResult.allowed) {
            for (const rk of getRoomKeys(lu, handshakeRoomTarget)) socket.join(rk);
            if (liveUserRoom) socket.join(liveUserRoom.toString());
          } else {
            console.warn(`[SOCKET CONNECT] Denied handshake liveRoom join for ${socket.id}: ${gateResult.reason}`);
          }
        } else if (socket.data.isAdmin === true || (!strictClientAuth && !effectiveActorId)) {
          if (liveRoom) socket.join(liveRoom.toString());
          if (mongoRoomId) socket.join(mongoRoomId.toString());
          if (liveUserRoom) socket.join(liveUserRoom.toString());
        }
      }
      if (videoCallRoom && videoCallRoom !== "undefined" && videoCallRoom !== "null" && mongoose.Types.ObjectId.isValid(videoCallRoom)) {
        const history = await History.findById(videoCallRoom);
        if (history) {
          const [caller, receiver] = await Promise.all([
            history.userId ? User.findById(history.userId) : null,
            history.hostId ? User.findById(history.hostId) : null,
          ]);
          if (caller) {
            caller.isBusy = true;
            await caller.save();
          }
          if (receiver) {
            receiver.isBusy = true;
            await receiver.save();
          }
        }
      }
    } catch (connAsyncErr) {
      console.warn("post-connect async status sync warn:", connAsyncErr.message);
    }
  })();
});

