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
const {
  MAX_SEATS_CAP,
  effectiveVipLevel,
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

const approvedSeatJoins = new Set();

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

global.io.on("connect", async (socket) => {
  console.log(`Socket Connected: ${socket.id} from ${socket.handshake.address}`);

  // Global Socket For Login User
  const { globalRoom } = socket.handshake.query;
  console.log("------globalRoom Connect------", globalRoom);

  //socket join into room
  socket.join(globalRoom);

  const setting = global.settingJSON ? global.settingJSON : null;
  console.log("setting in socket.js:  ", setting._id);

  //user Is Online
  if (globalRoom) {
    console.log("check In globalRoom Connect ==================>", globalRoom);

    const user = await User.findById(globalRoom);
    if (user) {
      user.isOnline = true;
      await user.save();
    }
  }

  const live = socket.handshake.query.obj ? JSON.parse(socket.handshake.query.obj) : null;
  console.log("------------ socket.handshake.query.obj", socket.handshake.query.obj);

  let liveRoom, liveUserRoom, showUserRoom, mongoRoomId;

  if (live !== null) {
    liveRoom = live.liveRoom;
    liveUserRoom = live.liveUserRoom;
    showUserRoom = live.showUserRoom;
    mongoRoomId = live.mongoId;
  }

  console.log("------liveRoom------", liveRoom);
  console.log("------liveUserRoom------", liveUserRoom);
  console.log("------showUserRoom------", showUserRoom);

  if (liveRoom) socket.join(liveRoom.toString()); // liveUser's LiveStreamingId
  if (mongoRoomId) socket.join(mongoRoomId.toString()); // liveUser's _id
  if (liveUserRoom) socket.join(liveUserRoom.toString()); // liveUser's userId
  if (showUserRoom) socket.join(showUserRoom.toString()); // showUserRoom's userId

  socket.on("addView", async (data) => {
    try {
      const targetRoom = (data?.liveStreamingId || liveRoom || "").toString();
      if (targetRoom) socket.join(targetRoom);
      if (data?.mongoId) socket.join(data.mongoId.toString());

      const liveStreamingHistory = (data?.liveStreamingId && mongoose.Types.ObjectId.isValid(data.liveStreamingId))
        ? await LiveStreamingHistory.findById(data.liveStreamingId)
        : null;

      let liveUser = (data?.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId))
        ? await LiveUser.findById(data.mongoId)
        : null;
      if (!liveUser && targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
        liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }] });
      }

      if (liveUser && data?.userId) {
        socket.data = socket.data || {};
        socket.data.activeUserId = data.userId.toString();
        if (!socket.data.activeRoomIds) socket.data.activeRoomIds = new Set();
        socket.data.activeRoomIds.add(liveUser._id.toString());
        if (liveUser.liveStreamingId) socket.data.activeRoomIds.add(liveUser.liveStreamingId.toString());
        let userDocForView = null;
        if (mongoose.Types.ObjectId.isValid(data.userId)) {
          try {
            userDocForView = await User.findById(data.userId).select("uniqueId name profileImage vipLevel isVip currentFrame isAppAdmin isAdmin").lean();
          } catch (_) {}
        }
        const isGlobalAdmin = Boolean(userDocForView && (userDocForView.isAppAdmin || userDocForView.isAdmin));
        if (liveUser.isFamilyRoom === true && liveUser.familyId && !isGlobalAdmin) {
          const accessMode = (liveUser.familyRoomAccess || liveUser.roomEnterPermission || "Family Only").trim().toLowerCase();
          if (accessMode === "family only") {
            const fam = await Family.findById(liveUser.familyId).select("ownerId members").lean();
            const isFamMember = Boolean(
              fam && (
                (fam.ownerId && fam.ownerId.toString() === data.userId.toString()) ||
                (Array.isArray(fam.members) && fam.members.some((m) => m.userId && m.userId.toString() === data.userId.toString()))
              )
            );
            if (!isFamMember) {
              socket.emit("roomAccessDenied", {
                reason: "family_only",
                message: "Only members of this family can enter while set to Family Only.",
              });
              return;
            }
          }
        }
        const resolvedName = (data.name && data.name !== "User" ? data.name : (userDocForView?.name || data.name || "User")).toString();
        const resolvedImage = (data.profileImage || userDocForView?.profileImage || "").toString();
        const resolvedUniqueId = userDocForView?.uniqueId ? userDocForView.uniqueId.toString() : (data.uniqueId ? data.uniqueId.toString() : "");

        // Remove any stale viewer/seat presence for this user in OTHER rooms before joining this room
        await clearUserFromOtherRooms(io, data.userId, [
          liveUser._id.toString(),
          liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : "",
          targetRoom,
        ]);

        const existingIdx = (liveUser.view || []).findIndex(
          (v) => v && v.userId && v.userId.toString() === data.userId.toString()
        );
        if (existingIdx >= 0) {
          liveUser.view[existingIdx].userId = data.userId;
          liveUser.view[existingIdx].uniqueId = resolvedUniqueId || liveUser.view[existingIdx].uniqueId || "";
          liveUser.view[existingIdx].name = resolvedName || liveUser.view[existingIdx].name || "User";
          liveUser.view[existingIdx].profileImage = resolvedImage || liveUser.view[existingIdx].profileImage || "";
          liveUser.view[existingIdx].liveStreamingId = targetRoom;
          liveUser.view[existingIdx].isAdd = true;
        } else {
          liveUser.view.push({
            userId: data.userId,
            uniqueId: resolvedUniqueId,
            name: resolvedName,
            profileImage: resolvedImage,
            liveStreamingId: targetRoom,
            isAdd: true,
          });
        }
        let hostCameBackOnline = false;
        if (liveUser.userId && liveUser.userId.toString() === data.userId.toString() && liveUser.isHostOffline === true) {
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
      }

      if (data?.userId && data?.liveStreamingId) {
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
        for (const k of roomKeys) socket.join(k);
        if (liveRoom && !roomKeys.includes(liveRoom.toString())) roomKeys.push(liveRoom.toString());

        for (const k of roomKeys) {
          io.in(k).emit("view", activeViews);
        }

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
          for (const k of roomKeys) {
            io.in(k).emit("seatUpdate", liveUser.seats);
          }
        }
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

      if (liveUser && data?.userId) {
        await vacateUserInRoom(io, liveUser, data.userId, {
          targetRoom,
          allowHostSeatClear: data?.keepSeat !== true,
        });
      } else if (data?.userId && data?.liveStreamingId) {
        await LiveView.deleteMany({ userId: data.userId, liveStreamingId: data.liveStreamingId });
      }

      const activeViews = getActiveViews(liveUser);

      if (liveStreamingHistory) {
        liveStreamingHistory.userView = activeViews.length;
        liveStreamingHistory.endTime = new Date().toLocaleString();
        await liveStreamingHistory.save();
      }

      // Keep room alive across transient socket drops; only close if host explicitly exited and no admins/viewers remain
      if (liveUser && liveUser.isHostOffline === true) {
        const remainingAdmins = getActiveNonHostAdminsInRoom(liveUser, io, data?.userId);
        if (remainingAdmins.length > 0 && !remainingAdmins.includes(liveUser.adminId?.toString())) {
          liveUser.adminId = remainingAdmins[0];
          await liveUser.save();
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
      const targetRoom = data.liveRoom || data.liveStreamingId || liveRoom;
      const LiveUser = require("./server/liveUser/liveUser.model");
      let liveUser = null;
      if (data.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId)) {
        try { liveUser = await LiveUser.findById(data.mongoId); } catch (_) {}
      }
      if (!liveUser && targetRoom) {
        const q = mongoose.Types.ObjectId.isValid(targetRoom)
          ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }, { channel: targetRoom }] }
          : { channel: targetRoom };
        liveUser = await LiveUser.findOne(q);
      }

      // Protect Room Owner from EVER being kicked
      if (liveUser && data.userId && liveUser.userId && liveUser.userId.toString() === data.userId.toString()) {
        socket.emit("kickDenied", { message: "Room owner cannot be kicked!" });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, targetRoom);
      for (const rk of roomKeys) {
        io.in(rk).emit("kickUser", data);
        io.in(rk).emit("kickedFromRoom", data);
      }
      if (data.userId) {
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
                liveUser.seats[idx] = { userId: null, uniqueId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: s.isLocked === true, level: 1 };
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
          emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
          emitToUniqueRooms("view", getActiveViews(liveUser), roomKeys);
        }
      }
    } catch (err) {
      console.log("Error in kickUser socket:", err);
    }
  });

  socket.on("blockUserFromRoom", async (data) => {
    try {
      console.log("========= blockUserFromRoom =========", data);
      const targetRoom = data.liveRoom || data.liveStreamingId || liveRoom;
      const { userId, hostId, name } = data;
      const LiveUser = require("./server/liveUser/liveUser.model");
      let liveUser = null;
      if (data.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId)) {
        try { liveUser = await LiveUser.findById(data.mongoId); } catch (_) {}
      }
      if (!liveUser && targetRoom) {
        const q = mongoose.Types.ObjectId.isValid(targetRoom)
          ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }, { channel: targetRoom }] }
          : { channel: targetRoom };
        liveUser = await LiveUser.findOne(q);
      }

      // Protect Room Owner from EVER being blocked
      if (liveUser && userId && liveUser.userId && liveUser.userId.toString() === userId.toString()) {
        socket.emit("kickDenied", { message: "Room owner cannot be blocked!" });
        return;
      }

      const roomKeys = getRoomKeys(liveUser, targetRoom);
      for (const rk of roomKeys) {
        io.in(rk).emit("blockUserFromRoom", data);
        io.in(rk).emit("blockedFromRoom", data);
        io.in(rk).emit("blockUser", data);
      }
      if (userId) {
        io.to(userId.toString()).emit("blockUserFromRoom", data);
        io.to(userId.toString()).emit("blockedFromRoom", {
          ...data,
          message: "You have been blocked from this room by the host.",
        });
        io.to(userId.toString()).emit("blockUser", data);

        // Vacate seat, remove from active views, and add to room block list in DB
        try {
          const Block = require("./server/block/block.model");
          if (liveUser) {
            if (Array.isArray(liveUser.seats)) {
              let seatChanged = false;
              liveUser.seats.forEach((s, idx) => {
                if (s && s.userId && s.userId.toString() === userId.toString()) {
                  liveUser.seats[idx] = { userId: null, uniqueId: null, agoraUID: null, name: null, profileImage: null, isMuted: false, isVideoMuted: false, isLocked: s.isLocked === true, level: 1 };
                  seatChanged = true;
                }
              });
              if (seatChanged) {
                liveUser.markModified('seats');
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
              liveUser.markModified('blockedUsers');
            }
            await liveUser.save();
            emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
            emitToUniqueRooms("view", getActiveViews(liveUser), roomKeys);
          }
          if (hostId && userId) {
            const existingBlock = await Block.findOne({ from: hostId, to: userId });
            if (!existingBlock) {
              await Block.create({ from: hostId, to: userId });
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
        const hostStr = (hostId || showUserRoom || "").toString();
        let isAuthorized = hostStr && liveUser.userId && hostStr === liveUser.userId.toString();
        if (!isAuthorized && mongoose.Types.ObjectId.isValid(hostStr)) {
          const actor = await User.findById(hostStr).select("isAppAdmin isAdmin email").lean();
          if (actor && (actor.isAppAdmin || actor.isAdmin)) isAuthorized = true;
        }
        if (!isAuthorized) return;

        if (!Array.isArray(liveUser.admins)) {
          liveUser.admins = liveUser.userId ? [liveUser.userId.toString()] : [];
        }
        const targetStr = targetUserId.toString();
        if (action === "add" || action === "assign") {
          if (!liveUser.admins.map((a) => a.toString()).includes(targetStr)) {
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
      const { liveStreamingId, user1, user2, duration } = data;
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const battleDuration = duration || 60;
      const pkState = {
        isActive: true,
        user1: user1 || { name: "Player 1", profileImage: "", userId: "" },
        user2: user2 || { name: "Player 2", profileImage: "", userId: "" },
        score1: 0,
        score2: 0,
        duration: battleDuration,
        remainingTime: battleDuration,
        startTime: new Date(),
        isMinimized: false,
        winner: null,
      };

      const LiveUser = require("./server/liveUser/liveUser.model");
      await LiveUser.updateOne(
        {
          $or: [
            { liveStreamingId: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
            { _id: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
          ].filter(Boolean),
        },
        { $set: { pkState: pkState } }
      );

      global.io.in(targetRoom.toString()).emit("pkStarted", pkState);
    } catch (e) {
      console.log("Error in startGiftPK socket:", e.message);
    }
  });

  // Support PK Contender
  socket.on("supportPK", async (data) => {
    try {
      console.log("========= supportPK =========", data);
      const { liveStreamingId, contender, amount } = data;
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const LiveUser = require("./server/liveUser/liveUser.model");
      let liveUser = await LiveUser.findOne({
        $or: [
          { liveStreamingId: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
          { _id: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
        ].filter(Boolean),
      });

      if (liveUser && liveUser.pkState && liveUser.pkState.isActive) {
        const addScore = parseInt(amount) || 1;
        if (contender === 1) {
          liveUser.pkState.score1 = (liveUser.pkState.score1 || 0) + addScore;
        } else {
          liveUser.pkState.score2 = (liveUser.pkState.score2 || 0) + addScore;
        }
        liveUser.markModified("pkState");
        await liveUser.save();

        global.io.in(targetRoom.toString()).emit("pkScoreUpdated", liveUser.pkState);
      }
    } catch (e) {
      console.log("Error in supportPK socket:", e.message);
    }
  });

  // Minimize / Expand PK View
  socket.on("minimizePK", async (data) => {
    try {
      const { liveStreamingId, isMinimized } = data;
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      global.io.in(targetRoom.toString()).emit("pkMinimized", { isMinimized: isMinimized !== false });
    } catch (e) {
      console.log("Error in minimizePK socket:", e.message);
    }
  });

  // End Gift PK Battle
  socket.on("endGiftPK", async (data) => {
    try {
      const { liveStreamingId } = data;
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const LiveUser = require("./server/liveUser/liveUser.model");
      let liveUser = await LiveUser.findOne({
        $or: [
          { liveStreamingId: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
          { _id: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
        ].filter(Boolean),
      });

      if (liveUser && liveUser.pkState) {
        let winner = "tie";
        if (liveUser.pkState.score1 > liveUser.pkState.score2) winner = "user1";
        else if (liveUser.pkState.score2 > liveUser.pkState.score1) winner = "user2";

        liveUser.pkState.isActive = false;
        liveUser.pkState.winner = winner;
        liveUser.markModified("pkState");
        await liveUser.save();

        global.io.in(targetRoom.toString()).emit("pkEnded", {
          pkState: liveUser.pkState,
          winner: winner,
        });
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

  // Add Room EXP & check Level Up
  socket.on("addRoomExp", async (data) => {
    try {
      const { liveStreamingId, expAmount, userName } = data;
      const targetRoom = liveStreamingId || liveRoom;
      if (!targetRoom) return;

      const LiveUser = require("./server/liveUser/liveUser.model");
      let liveUser = await LiveUser.findOne({
        $or: [
          { liveStreamingId: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
          { _id: mongoose.Types.ObjectId.isValid(targetRoom) ? new mongoose.Types.ObjectId(targetRoom) : null },
        ].filter(Boolean),
      });

      if (liveUser) {
        const addExp = parseInt(expAmount) || 50;
        liveUser.roomExp = (liveUser.roomExp || 0) + addExp;
        let didLevelUp = false;

        while (liveUser.roomExp >= (liveUser.roomTargetExp || 5250)) {
          liveUser.roomExp -= liveUser.roomTargetExp;
          liveUser.roomLevel = (liveUser.roomLevel || 1) + 1;
          liveUser.roomTargetExp = Math.round((liveUser.roomTargetExp || 5250) * 1.5);
          didLevelUp = true;
        }

        await liveUser.save();
        await syncUserRoomProgress(liveUser.userId, liveUser);

        global.io.in(targetRoom.toString()).emit("roomExpUpdated", {
          roomExp: liveUser.roomExp,
          roomTargetExp: liveUser.roomTargetExp,
          roomLevel: liveUser.roomLevel,
        });

        if (didLevelUp) {
          global.io.in(targetRoom.toString()).emit("fanLevelUp", {
            userName: userName || "Fan",
            hostName: liveUser.roomName || liveUser.name || "Host",
            newLevel: liveUser.roomLevel,
          });
        }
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
        liveUser = await LiveUser.findById(data.mongoId).select("_id liveStreamingId").lean();
      }
      if (!liveUser && targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
        liveUser = await LiveUser.findOne({
          $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }],
        }).select("_id liveStreamingId").lean();
      }

      const historyId = liveUser?.liveStreamingId
        ? liveUser.liveStreamingId.toString()
        : (mongoose.Types.ObjectId.isValid(targetRoom) ? targetRoom : null);

      if (historyId && mongoose.Types.ObjectId.isValid(historyId)) {
        await LiveStreamingHistory.findByIdAndUpdate(historyId, { $inc: { comment: 1 } }).catch(() => {});
      }

      const senderUid = (data?.userID || data?.userId || showUserRoom || "").toString();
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

  socket.on("cleanChat", (data) => {
    const targetRoom = (data && (data.liveStreamingId || data.liveRoom)
      ? (data.liveStreamingId || data.liveRoom)
      : liveRoom || "").toString();
    if (targetRoom) {
      io.in(targetRoom).emit("chatCleared", {
        liveStreamingId: targetRoom,
        clearedBy: data?.userId || "",
      });
    }
  });

  socket.on("pkChallengeRequest", (data) => {
    console.log("========= pkChallengeRequest In LiveRoom =========", liveRoom, data);
    // Broadcast to target user's direct socket room and target room
    if (data && data.targetId) {
      global.io.to(data.targetId.toString()).emit("pkChallengeRequest", data);
    }
    if (data && data.targetRoomId) {
      global.io.in(data.targetRoomId.toString()).emit("pkChallengeRequest", data);
    }
    io.in(liveRoom).emit("pkChallengeRequest", data);
  });

  socket.on("pkChallengeResponse", async (data) => {
    try {
      console.log("========= pkChallengeResponse =========", data);
      const { battleId, accepted, challengerId, targetId, challengerRoomId, targetRoomId, durationSeconds } = data;
      
      if (!accepted) {
        if (challengerId) {
          global.io.to(challengerId.toString()).emit("pkChallengeDeclined", {
            message: `${data.targetName || 'Opponent'} declined the PK challenge.`,
          });
        }
        return;
      }

      // Mark battle active in DB
      const PKBattle = require("./server/pkBattle/pkBattle.model");
      if (battleId && mongoose.Types.ObjectId.isValid(battleId)) {
        await PKBattle.findByIdAndUpdate(battleId, {
          status: "active",
          startedAt: new Date(),
        });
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

  socket.on("pkBattleStarted", (data) => {
    console.log("========= pkBattleStarted In LiveRoom =========", liveRoom, data);
    io.in(liveRoom).emit("pkBattleStarted", data);
    if (data && data.p1RoomId && data.p1RoomId !== liveRoom) {
      io.in(data.p1RoomId.toString()).emit("pkBattleStarted", data);
    }
    if (data && data.p2RoomId && data.p2RoomId !== liveRoom) {
      io.in(data.p2RoomId.toString()).emit("pkBattleStarted", data);
    }
  });

  socket.on("pkScoreUpdate", (data) => {
    console.log("========= pkScoreUpdate =========", data);
    io.in(liveRoom).emit("pkScoreUpdate", data);
    if (data && data.p1RoomId && data.p1RoomId !== liveRoom) {
      io.in(data.p1RoomId.toString()).emit("pkScoreUpdate", data);
    }
    if (data && data.p2RoomId && data.p2RoomId !== liveRoom) {
      io.in(data.p2RoomId.toString()).emit("pkScoreUpdate", data);
    }
  });

  socket.on("pkSelectPunishment", (data) => {
    console.log("========= pkSelectPunishment =========", data);
    io.in(liveRoom).emit("pkPunishmentAssigned", data);
    if (data && data.p1RoomId && data.p1RoomId !== liveRoom) {
      io.in(data.p1RoomId.toString()).emit("pkPunishmentAssigned", data);
    }
    if (data && data.p2RoomId && data.p2RoomId !== liveRoom) {
      io.in(data.p2RoomId.toString()).emit("pkPunishmentAssigned", data);
    }
  });

  socket.on("pkBattleEnded", (data) => {
    console.log("========= pkBattleEnded =========", data);
    io.in(liveRoom).emit("pkBattleEnded", data);
    if (data && data.p1RoomId && data.p1RoomId !== liveRoom) {
      io.in(data.p1RoomId.toString()).emit("pkBattleEnded", data);
    }
    if (data && data.p2RoomId && data.p2RoomId !== liveRoom) {
      io.in(data.p2RoomId.toString()).emit("pkBattleEnded", data);
    }
  });

  socket.on("intimacyEventStarted", (data) => {
    console.log("========= intimacyEventStarted In LiveRoom =========", liveRoom, data);
    io.in(liveRoom).emit("intimacyEventStarted", data);
  });

  socket.on("ClaimPKReward", async (data) => {
    try {
      console.log("========= Claim PK Reward =========", data);
      const userId = data.userId;
      const chestType = data.chestType;
      
      if (!userId || !chestType) return;
      
      const user = await User.findById(userId);
      if (!user) return;
      
      let diamondReward = 0;
      if (chestType === "Copper") diamondReward = 570;
      else if (chestType === "Silver") diamondReward = 1300;
      else if (chestType === "Gold") diamondReward = 5320;
      else if (chestType === "Diamond") diamondReward = 5320;
      
      if (diamondReward > 0) {
        user.diamond = (user.diamond || 0) + diamondReward;
        await user.save();
        
        console.log(`User ${user.name} claimed ${chestType} PK chest, received ${diamondReward} diamonds.`);
        
        socket.emit("ClaimPKRewardSuccess", { chestType, diamondReward, totalDiamonds: user.diamond });
      }
    } catch (error) {
      console.log("Error in ClaimPKReward:", error);
    }
  });

  socket.on("UserGift", async (data) => {
    try {
      console.log("========= User Gift In Data =========", data);

      // Standardize IDs
      const senderId = data.senderId || data.senderUserId || data.userId || data.mongoId || data.userID;
      const receiverId = data.receiverId || data.receiverUserId;
      const giftData = data.gift;
      const count = Number(data.count) || 1;
      const targetLiveRoom = data.liveRoom || data.liveStreamingId || liveRoom;
      
      let gift = null;
      if (giftData) {
        if (typeof giftData === "string" && mongoose.Types.ObjectId.isValid(giftData)) {
          gift = await Gift.findById(giftData);
        } else if (giftData._id && mongoose.Types.ObjectId.isValid(giftData._id)) {
          gift = await Gift.findById(giftData._id);
        }
        if (!gift && giftData.name) {
          gift = await Gift.findOne({ name: giftData.name });
        }
        if (!gift) {
          gift = {
            _id: new mongoose.Types.ObjectId(),
            name: giftData.name || "Gift",
            image: giftData.image || "",
            animation: giftData.animation || "",
            animationType: giftData.animationType || "none",
            animationStyle: giftData.animationStyle || "pulse_aura",
            coin: Number(giftData.coin ?? giftData.diamondPrice) || Math.abs(Number(data.coin) || 10),
          };
        }
      }
      
      const {
        clampGiftDiamondPrice,
        debitSenderForGift,
        awardGiftIntimacy,
      } = require("./server/gift/giftEconomy.helper");

      const isGiftFree = Boolean(giftData && giftData.isFree === true);
      const rawUnitPrice = gift ? gift.coin : (giftData ? (giftData.coin ?? giftData.diamondPrice) : 10);
      const unitDiamondPrice = clampGiftDiamondPrice(rawUnitPrice, isGiftFree);
      const requestedCurrency = data.currencyType || (data.isDiamond === true ? "diamond" : "coin");

      console.log(`UserGift standard IDs - sender: ${senderId}, receiver: ${receiverId}, gift: ${gift ? gift.name : null}, unitD: ${unitDiamondPrice}, currency: ${requestedCurrency}, targetRoom: ${targetLiveRoom}`);

      if (!senderId || !receiverId || !gift) {
          console.log("CRITICAL: Missing required entities for UserGift", { senderId, receiverId, hasGift: !!gift });
          return;
      }

      let liveUserDoc = null;
      try {
        if (data.mongoId && mongoose.Types.ObjectId.isValid(data.mongoId)) {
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
      const isSelfGift = !isAllStage && senderId.toString() === receiverId.toString();
      if (!mongoose.Types.ObjectId.isValid(senderId.toString())) {
        console.log("Invalid senderId for UserGift:", senderId);
        return;
      }
      const senderUser = await User.findById(senderId);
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
        if (seatUserIds.size > 0) {
          stageRecipients = await User.find({ _id: { $in: Array.from(seatUserIds) } });
        }
        receiverUser = stageRecipients[0] || senderUser;
      } else if (isSelfGift) {
        receiverUser = senderUser;
      } else if (mongoose.Types.ObjectId.isValid(receiverId.toString())) {
        receiverUser = await User.findById(receiverId);
      } else if (/^\d+$/.test(receiverId.toString())) {
        receiverUser = await User.findOne({ uniqueId: Number(receiverId.toString()) });
      }

      if (!senderUser || !receiverUser) {
        console.log("CRITICAL: Sender or Receiver not found for UserGift");
        return;
      }

      const requiredLevel = Number(gift.unlockLevel || 1);
      if (
        requiredLevel > 1 &&
        !senderUser.isAppAdmin &&
        !senderUser.isAdmin &&
        Number(senderUser.level || 1) < requiredLevel
      ) {
        const msg = `Requires User Level ${requiredLevel} to send this gift`;
        socket.emit("giftRejected", { message: msg, coin: senderUser.coin || 0, diamond: senderUser.diamond || 0, vipCoinBalance: senderUser.vipCoinBalance || 0, starBalance: senderUser.starBalance || 0 });
        socket.emit("gift", [null, msg]);
        return;
      }

      const paymentResult = debitSenderForGift(
        senderUser,
        unitDiamondPrice,
        count,
        requestedCurrency,
        isGiftFree
      );
      if (!paymentResult.ok) {
        console.log("UserGift payment rejected:", paymentResult.message);
        socket.emit("giftRejected", {
          message: paymentResult.message,
          coin: senderUser.coin || 0,
          diamond: senderUser.diamond || 0,
          vipCoinBalance: senderUser.vipCoinBalance || 0,
          starBalance: senderUser.starBalance || 0,
        });
        socket.emit("gift", [null, paymentResult.message]);
        return;
      }

      const coin = paymentResult.diamondEquivalent; // PK, EXP & Intimacy always calculated in Diamonds!
      const actualIsDiamond = paymentResult.currencyType !== "coin";

      // Add EXP and Gift Earnings to receiver(s) without overwriting sender's deducted balance
      const rawTargets = isAllStage && stageRecipients.length > 0 ? stageRecipients : [receiverUser];
      const expTargetUsers = rawTargets.map((u) =>
        u._id.toString() === senderUser._id.toString() ? senderUser : u
      );
      const perRecipientCoin = coin > 0 ? Math.max(1, Math.round(coin / expTargetUsers.length)) : 0;
      const { calculateLevel, calculateVipLevel } = require("./util/levelConfig");
      for (const recUser of expTargetUsers) {
        recUser.receivedGiftCount = (recUser.receivedGiftCount || 0) + count;
        if (actualIsDiamond) {
          recUser.receivedGiftDiamonds = (recUser.receivedGiftDiamonds || 0) + perRecipientCoin;
        } else {
          recUser.receivedGiftCoins = (recUser.receivedGiftCoins || 0) + perRecipientCoin;
        }
        recUser.totalGiftEarnings = (recUser.totalGiftEarnings || 0) + perRecipientCoin;
        recUser.exp = (recUser.exp || 0) + perRecipientCoin;
        recUser.spentCoin = (recUser.spentCoin || 0) + perRecipientCoin;
        const newRecLevel = calculateLevel(recUser.spentCoin || recUser.exp);
        if (newRecLevel > (recUser.level || 1)) {
          recUser.level = newRecLevel;
        }
      }

      // Update Level for sender
      const newSenderLevel = calculateLevel(senderUser.spentCoin);
      if (newSenderLevel > (senderUser.level || 1)) {
        console.log(`User ${senderUser.name} leveled up to ${newSenderLevel}!`);
        senderUser.level = newSenderLevel;
      }

      // Update VIP Exp and VIP Level (10 gifts = 1 exp -> count / 10)
      const expGain = count / 10.0;
      senderUser.vipExp = (senderUser.vipExp || 0) + expGain;
      const newVipLevel = calculateVipLevel(senderUser.vipExp);
      if (newVipLevel > (senderUser.vipLevel || 0)) {
        console.log(`User ${senderUser.name} VIP leveled up to ${newVipLevel}!`);
        senderUser.vipLevel = newVipLevel;
      }

      const docsToSave = new Map();
      docsToSave.set(senderUser._id.toString(), senderUser);
      for (const recUser of expTargetUsers) {
        if (!docsToSave.has(recUser._id.toString())) {
          docsToSave.set(recUser._id.toString(), recUser);
        }
      }
      await Promise.all(Array.from(docsToSave.values()).map((u) => u.save()));

      // Award 1 intimacy point per 10 Diamonds value
      const intimacyGain = await awardGiftIntimacy(
        senderUser._id,
        expTargetUsers.map((u) => u._id),
        coin
      );

      // Keep sender's own wallet synced across all currencies
      const walletPayload = {
        userId: senderUser._id.toString(),
        diamond: senderUser.diamond || 0,
        coin: senderUser.coin || 0,
        vipCoinBalance: senderUser.vipCoinBalance || 0,
        starBalance: senderUser.starBalance || 0,
      };
      global.io.to(senderUser._id.toString()).emit("walletUpdate", walletPayload);
      global.io.to(senderUser._id.toString()).emit("balanceUpdated", walletPayload);
      socket.emit("walletUpdate", walletPayload);
      socket.emit("balanceUpdated", walletPayload);

      const broadcastData = {
        liveStreamingId: targetLiveRoom,
        senderUserId: senderUser._id.toString(),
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
        emitToUniqueRooms("gift", [broadcastData, senderUser, receiverUser], giftRoomKeys);
        emitToUniqueRooms("liveGift", broadcastData, giftRoomKeys);
        
        // Also emit as a comment so it shows up identically in all users' chat list
        const giftMessage = {
            userID: senderUser._id,
            user: senderUser.name,
            image: senderUser.profileImage,
            message: `sent ${gift.name} x${count} to ${isAllStage ? "All on Stage" : receiverUser.name} 🎁💎`,
            type: "GIFT",
            liveStreamingId: targetLiveRoom
        };
        emitToUniqueRooms("comment", giftMessage, giftRoomKeys);
      }

      // Real-time PK Battle score update if receiver is in an active PK
      try {
        const PKBattle = require("./server/pkBattle/pkBattle.model");
        const activeBattle = await PKBattle.findOne({
          status: "active",
          $or: [
            { "hostA.userId": receiverUser._id },
            { "hostB.userId": receiverUser._id },
          ],
        });

        if (activeBattle) {
          const isHostA = activeBattle.hostA.userId.toString() === receiverUser._id.toString();
          if (isHostA) {
            activeBattle.hostA.score = (activeBattle.hostA.score || 0) + coin;
          } else {
            activeBattle.hostB.score = (activeBattle.hostB.score || 0) + coin;
          }
          await activeBattle.save();

          const scoreUpdatePayload = {
            battleId: activeBattle._id.toString(),
            score1: activeBattle.hostA.score,
            score2: activeBattle.hostB.score,
            lastGifter: senderUser.name,
            giftName: gift.name,
            points: coin,
            receiverId: receiverUser._id.toString(),
          };

          if (activeBattle.hostA.liveRoomId) {
            global.io.in(activeBattle.hostA.liveRoomId.toString()).emit("pkScoreUpdate", scoreUpdatePayload);
          }
          if (activeBattle.hostB.liveRoomId && activeBattle.hostB.liveRoomId !== activeBattle.hostA.liveRoomId) {
            global.io.in(activeBattle.hostB.liveRoomId.toString()).emit("pkScoreUpdate", scoreUpdatePayload);
          }
          if (targetLiveRoom) {
            global.io.in(targetLiveRoom.toString()).emit("pkScoreUpdate", scoreUpdatePayload);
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
            const recId = receiverUser._id.toString();
            const u1Id = liveUserDoc.pkState.user1?.userId?.toString() || "";
            const u2Id = liveUserDoc.pkState.user2?.userId?.toString() || "";
            if (recId === u1Id) {
              liveUserDoc.pkState.score1 = (liveUserDoc.pkState.score1 || 0) + coin;
              liveUserDoc.markModified("pkState");
              await liveUserDoc.save();
              emitToUniqueRooms("pkScoreUpdated", liveUserDoc.pkState, giftRoomKeys);
            } else if (recId === u2Id) {
              liveUserDoc.pkState.score2 = (liveUserDoc.pkState.score2 || 0) + coin;
              liveUserDoc.markModified("pkState");
              await liveUserDoc.save();
              emitToUniqueRooms("pkScoreUpdated", liveUserDoc.pkState, giftRoomKeys);
            }
          }

          // Add room EXP
          const expGained = Math.max(10, Math.round(coin * 2));
          liveUserDoc.roomExp = (liveUserDoc.roomExp || 0) + expGained;
          let leveledUp = false;
          while (liveUserDoc.roomExp >= (liveUserDoc.roomTargetExp || 5250)) {
            liveUserDoc.roomExp -= liveUserDoc.roomTargetExp;
            liveUserDoc.roomLevel = (liveUserDoc.roomLevel || 1) + 1;
            liveUserDoc.roomTargetExp = Math.round((liveUserDoc.roomTargetExp || 5250) * 1.5);
            leveledUp = true;
          }
          await liveUserDoc.save();
          await syncUserRoomProgress(liveUserDoc.userId, liveUserDoc);

          emitToUniqueRooms("roomExpUpdated", {
            roomExp: liveUserDoc.roomExp,
            roomTargetExp: liveUserDoc.roomTargetExp,
            roomLevel: liveUserDoc.roomLevel,
          }, giftRoomKeys);

          if (leveledUp) {
            emitToUniqueRooms("fanLevelUp", {
              userName: receiverUser.name || "Fan",
              hostName: liveUserDoc.roomName || liveUserDoc.name || "Host",
              newLevel: liveUserDoc.roomLevel,
            }, giftRoomKeys);
          }
        }
      } catch (roomExpErr) {
        console.error("Error updating room EXP / in-room PK on gift:", roomExpErr);
      }

      // Save in-app Gift Notification & send FCM + Socket Notification to all recipients
      for (const recUser of expTargetUsers) {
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

        if (recUser._id.toString() !== senderUser._id.toString()) {
          global.io.to(recUser._id.toString()).emit("giftNotification", {
            senderId: senderUser._id.toString(),
            senderName: senderUser.name || "User",
            senderImage: senderUser.profileImage || "",
            recipientId: recUser._id.toString(),
            giftName: gift.name || "Gift",
            giftImage: gift.image || "",
            count,
            coin: perRecipientCoin,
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
                senderId: senderUser._id.toString(),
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

      // History Records
      console.log("[USERGIFT] Creating History records...");
      try {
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
        userSpend.receiverId = receiverUser._id;
        userSpend.giftId = gift._id;
        userSpend.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userSpend.save();
        console.log(`[USERGIFT] userSpend saved successfully for user: ${senderUser._id}`);

        const userEarn = new History();
        userEarn.receiverId = receiverUser._id;
        userEarn.diamond = 0; // EXP only, no spendable diamonds added
        userEarn.type = 0;
        userEarn.isIncome = true;
        userEarn.userId = senderUser._id;
        userEarn.giftId = gift._id;
        userEarn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userEarn.save();
        console.log(`[USERGIFT] userEarn saved successfully for user: ${receiverUser._id}`);
      } catch (historyErr) {
        console.error("[USERGIFT] ERROR SAVING HISTORY:", historyErr);
      }

      // Update LiveUser if exists
      const liveUser = await LiveUser.findOne({ userId: receiverUser._id });
      if (liveUser) {
        liveUser.diamond = (liveUser.diamond || 0) + coin;
        await liveUser.save();
      }

      // Update LiveStreaming History
      const liveStreamingId = data.liveStreamingId || data.liveStreamingHistoryId;
      if (liveStreamingId) {
        const liveStreamingHistory = await LiveStreamingHistory.findById(liveStreamingId);
        if (liveStreamingHistory) {
          liveStreamingHistory.diamond = (liveStreamingHistory.diamond || 0) + coin; // stored as coin in this model
          liveStreamingHistory.gift += 1;
          await liveStreamingHistory.save();
        }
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

  const { chatRoom } = socket.handshake.query;
  console.log(`[SOCKET CONNECT] User ${socket.id} handshake query chatRoom: "${chatRoom}"`);
  if (chatRoom && chatRoom !== "undefined" && chatRoom !== "null") {
    socket.join(chatRoom.toString());
    console.log(`[SOCKET CONNECT] User ${socket.id} explicitly joined room: ${chatRoom}`);
  }

  //Chat Socket event
  socket.on("chat", async (data) => {
    try {
      console.log("========= Chat In Data =========", data);

      let receiverId = data.receiverId || data.receiverUserId;
      const senderId = data.senderId || data.senderUserId;
      const topicId = data.topicId || data.chatTopic;
      const messageType = data.messageType;
      const clientMsgId = data.clientMsgId ? String(data.clientMsgId) : "";

      if (!topicId || !senderId) {
        console.log("CRITICAL: Missing required IDs for chat event");
        return;
      }

      if (clientMsgId) {
        global.__recentChatMsgIds = global.__recentChatMsgIds || new Map();
        const nowTs = Date.now();
        if (global.__recentChatMsgIds.has(clientMsgId)) {
          console.log("Duplicate chat clientMsgId ignored:", clientMsgId);
          return;
        }
        global.__recentChatMsgIds.set(clientMsgId, nowTs);
        if (global.__recentChatMsgIds.size > 500) {
          for (const [k, ts] of global.__recentChatMsgIds) {
            if (nowTs - ts > 60000) global.__recentChatMsgIds.delete(k);
          }
        }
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

      // Fallback for receiverId if missing
      if (!receiverId) {
        if (chatTopic.senderId && chatTopic.senderId._id.toString() === senderId.toString()) {
            receiverId = chatTopic.receiverId ? chatTopic.receiverId._id.toString() : null;
        } else {
            receiverId = chatTopic.senderId ? chatTopic.senderId._id.toString() : null;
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
          debitSenderForGift,
          awardGiftIntimacy,
        } = require("./server/gift/giftEconomy.helper");

        const giftData = data.gift;
        let gift = null;
        if (giftData) {
          const gid = giftData._id || giftData.id;
          if (gid && mongoose.Types.ObjectId.isValid(gid)) {
            gift = await Gift.findById(gid);
          }
          if (!gift && giftData.name) {
            gift = await Gift.findOne({ name: giftData.name });
          }
          if (!gift) {
            gift = {
              _id: new mongoose.Types.ObjectId(),
              name: giftData.name || "Gift",
              image: giftData.image || "",
              coin: clampGiftDiamondPrice(giftData.diamondPrice ?? giftData.coin ?? data.coin ?? 10, Boolean(giftData.isFree)),
              isFree: Boolean(giftData.isFree),
            };
          }
        }

        if (!gift) {
          console.log("CRITICAL: Gift not found");
          return;
        }
        if (!receiverUser) {
          console.log("CRITICAL: Receiver user not found for gift");
          return;
        }

        const isGiftFree = Boolean(gift.isFree || (giftData && giftData.isFree));
        const unitD = clampGiftDiamondPrice(gift.coin || (giftData && (giftData.diamondPrice ?? giftData.coin)) || data.coin || 10, isGiftFree);
        const count = Math.max(1, parseInt(data.count || 1, 10) || 1);
        const requestedCurrency = data.currencyType || (data.isDiamond === true || data.isDiamonds === true ? "diamond" : "coin");

        const paymentResult = debitSenderForGift(senderUser, unitD, count, requestedCurrency, isGiftFree);
        if (!paymentResult.ok) {
          console.log("Chat Gift Failed:", paymentResult.message);
          return global.io.in(topicId.toString()).emit("chat", null, paymentResult.message);
        }

        const diamondValue = paymentResult.diamondEquivalent;
        const isDiamond = paymentResult.currencyType !== "coin";
        chat.coin = diamondValue;

        const isSelfGift = senderUser._id.toString() === receiverUser._id.toString();
        receiverUser.receivedGiftCount = (receiverUser.receivedGiftCount || 0) + count;
        if (isDiamond) {
          receiverUser.receivedGiftDiamonds = (receiverUser.receivedGiftDiamonds || 0) + diamondValue;
        } else {
          receiverUser.receivedGiftCoins = (receiverUser.receivedGiftCoins || 0) + diamondValue;
        }
        receiverUser.totalGiftEarnings = (receiverUser.totalGiftEarnings || 0) + diamondValue;
        receiverUser.exp = (receiverUser.exp || 0) + diamondValue;

        if (isSelfGift) {
          await senderUser.save();
        } else {
          await Promise.all([senderUser.save(), receiverUser.save()]);
          dmIntimacyGain = await awardGiftIntimacy(senderUser._id, receiverUser._id, diamondValue);
        }

        const userSpend = new History();
        userSpend.userId = senderUser._id;
        userSpend.coin = paymentResult.currencyType === "coin" ? paymentResult.unitsNeeded : 0;
        userSpend.diamond = paymentResult.currencyType === "diamond" ? paymentResult.unitsNeeded : 0;
        userSpend.type = 0;
        userSpend.isIncome = false;
        userSpend.receiverId = receiverUser._id;
        userSpend.giftId = gift._id;
        userSpend.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userSpend.save();

        const userEarn = new History();
        userEarn.receiverId = receiverUser._id;
        userEarn.diamond = 0;
        userEarn.coin = 0;
        userEarn.giftValue = diamondValue;
        userEarn.type = 0;
        userEarn.isIncome = true;
        userEarn.userId = senderUser._id;
        userEarn.giftId = gift._id;
        userEarn.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
        await userEarn.save();

        global.io.to(senderUser._id.toString()).emit("walletUpdate", {
          userId: senderUser._id.toString(),
          diamond: senderUser.diamond || 0,
          coin: senderUser.coin || 0,
          vipCoinBalance: senderUser.vipCoinBalance || 0,
          starBalance: senderUser.starBalance || 0,
        });
      } else if (messageType == 2) {
        chat.image = data.message;
      } else if (messageType == 3) {
        chat.video = data.message;
      } else if (messageType == 4) {
        chat.audio = data.message;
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
      global.io.in(topicId.toString()).emit("chat", emitPayload);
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

  const { videoCallRoom } = socket.handshake.query;
  socket.join(videoCallRoom);

  // callRoom, globalRoom and videoCallRoom for one to one call
  const { callRoom } = socket.handshake.query;
  socket.join(callRoom);

  //videoCallRoom
  if (videoCallRoom) {
    const history = await History.findById(videoCallRoom);

    if (history) {
      const caller = await User.findById(history.userId);
      const receiver = await User.findById(history.hostId);

      if (caller) {
        caller.isBusy = true;
        await caller.save();
        console.log("caller is busy when socket connect --------", caller.isBusy);
      }
      if (receiver) {
        receiver.isBusy = true;
        await receiver.save();
        console.log("receiver is busy when socket connect ------", receiver.isBusy);
      }
    }
  }

  // ===================== callRequest Socket (After API) =====================
  socket.on("callRequest", (data) => {
    console.log("========= callRequest In Data =========", data);
    io.in(data.receiverId).emit("callRequest", data);
  });

  // ===================== callConfirmed Socket (Receiver In Ringing) =====================
  socket.on("callConfirmed", async (data) => {
    console.log("========= callConfirmed In Data =========", data);

    const sender = await User.findById(data.callerId);
    const receiver = await User.findById(data.receiverId);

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

    if (sender) {
      sender.isBusy = true;
      await sender.save();
      console.log("=======sender busy in call Confirm=======", sender.isBusy);
    }
    if (receiver) {
      receiver.isBusy = true;
      await receiver.save();
      console.log("=======receiver busy in call Confirm =======", receiver.isBusy);
    }

    console.log("=======callRoom in call Confirm=======", callRoom);

    io.in(callRoom).emit("callConfirmed", data);
  });

  // ===================== callAnswer Socket (Accept Call) =====================
  socket.on("callAnswer", async (data) => {
    console.log("========= callAnswer In Data =========", data);
    console.log("========= callAnswer In callRoom =========", callRoom);
    console.log("========= callAnswer In videoCallRoom =========", videoCallRoom);

    const callDetail = await History.findById(callRoom);
    const chat = await Chat.findOne({ callId: callRoom }); //historyId

    if (!data.accept) {
      const receiver = await User.findById(callDetail.receiverId);
      if (receiver) {
        receiver.isBusy = false;
        receiver.isConnect = false;
        await receiver.save();
      }

      const user = await User.findById(callDetail.userId);

      if (user) {
        user.isBusy = false;
        await user.save();

        console.log("############### user busy in call Answer -----", user.isBusy);
      }
      if (chat) {
        chat.callType = 2; // 2. decline
        chat.isRead = true;
        chat.messageType = 5;
        await chat.save();
      }
    }

    io.in(callRoom).emit("callAnswer", data);
  });

  // ===================== callReceive Socket (Connect Call) =====================
  socket.on("callReceive", async (data) => {
    console.log("========= callReceive In Data =========", data);
    console.log("========= callReceive In videoCallRoom =========", videoCallRoom);

    const coin = Number(data.coin);
    console.log("coin", coin);

    const diamondGain = coin; // 1:1 conversion for calls as well

    console.log("diamondGain", diamondGain);

    const callDetail = await History.findById(data.callId);
    if (callDetail) {
      const [sender, receiver] = await Promise.all([User.findById(callDetail.userId), User.findById(callDetail.receiverId)]);

      if (sender && sender.coin >= coin) {
        sender.coin -= coin;
        sender.spentCoin = (sender.spentCoin || 0) + coin; // Update spentCoin for ranking
        receiver.diamond += diamondGain; // Add diamonds to receiver

        await Promise.all([sender.save(), receiver.save()]);

        // Call History
        await History.updateMany(
          { callUniqueId: data.callId, callConnect: false },
          {
            $set: {
              callConnect: true,
              callStartTime: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
            },
          },
          {
            $new: true,
          }
        );

        // Sender History
        await History.updateOne(
          { callUniqueId: data.callId, isIncome: false },
          {
            $inc: { coin: coin },
          },
          {
            $new: true,
          }
        );

        // Receiver History
        await History.updateOne(
          { callUniqueId: data.callId, isIncome: true },
          {
            $inc: { diamond: diamondGain },
          },
          {
            $new: true,
          }
        );
      }

      if (videoCallRoom) {
        io.in(videoCallRoom).emit("callReceive", sender, receiver);
      } else {
        io.in(data.videoCallRoom).emit("callReceive", sender, receiver);
      }

      const chat = await Chat.findOne({ callId: videoCallRoom });
      if (chat) {
        chat.callType = 1; //1. receive , 2. decline , 3. missCall
        chat.isRead = true;
        await chat.save();
      }
    }
  });

  // ===================== callCancel Socket (Sender Cut Call) =====================
  socket.on("callCancel", async (data) => {
    console.log("========= callCancel In Data =========", data);
    console.log("========= callCancel In callRoom =========", callRoom);

    if (callRoom) {
      console.log(" ================= callCancel emit =================");
      io.in(callRoom).emit("callCancel", data);

      const history = await History.findById(callRoom);
      const receiver = await User.findById(history.receiverId);
      const sender = await User.findById(history.userId);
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
      var newChatTopic;
      if (!chatTopic) {
        newChatTopic = new ChatTopic();
      }
      const chat = await Chat.findOne({ callId: callRoom });

      if (chat) {
        console.log("SENDER &&&&&&&&&&&&&&&&&&&&", history.userId);
        chat.senderId = history.userId;
        chat.callType = 3; //3.missCall
        chat.isRead = true;
        await chat.save();

        const sender = await User.findById(data.callerId);
        const receiver = await User.findById(data.receiverId);

        if (receiver.fcm_token) {
          const adminPromise = await admin;

          const payload = {
            token: receiver.fcm_token,
            notification: {
              body: "Miscall you",
              title: sender.name,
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
    }
  });

  // ===================== callDisconnect Socket (Receiver Cut Call) =====================

  socket.on("callDisconnect", async (data) => {
    console.log("========= callDisconnect In Data =========", data);
    console.log("========= callDisconnect In callRoom =========", callRoom);

    if (callRoom) {
      query = callRoom;
    } else if (videoCallRoom) {
      query = videoCallRoom;
    }
    if (query) {
      const history = await History.findById(query);

      if (history) {
        await History.updateMany(
          { callUniqueId: new mongoose.Types.ObjectId(data.callId) },
          {
            $set: {
              callEndTime: new Date().toLocaleString("en-US", {
                timeZone: "Asia/Kolkata",
              }),
              duration: moment.utc(moment(new Date(history.callEndTime)).diff(moment(new Date(history.callStartTime)))) / 1000,
            },
          },
          { new: true }
        );

        const chat = await Chat.findOne({ callId: query }); //historyId

        console.log("{{{{{{{{{{{{{{{{{{{{ Before Chat }}}}}}}}}}}}}}}}}}}", chat);

        if (chat) {
          console.log("{{{{{{{{{{{{{{{{{{{{ After Chat }}}}}}}}}}}}}}}}}}}", chat);
          chat.callDuration = moment.utc(moment(new Date(history.callEndTime)).diff(moment(new Date(history.callStartTime)))).format("HH:mm:ss");
          chat.callType = 1; // 1. receive
          chat.isRead = true;
          chat.messageType = 5;
          await chat.save();
        }

        console.log("{{{{{{{{{{{{{{{{{{{{ After SAVE Chat }}}}}}}}}}}}}}}}}}}", chat);
      }
    }

    const callHistory = await History.find({ callUniqueId: data.callId });

    if (callHistory.length > 0) {
      const receiver = await User.findById(callHistory[0].receiverId);

      if (receiver) {
        receiver.isBusy = false;
        await receiver.save();

        console.log("receiver busy in callDisconnect", receiver.isBusy);
      }

      const user = await User.findById(callHistory[0].userId);

      if (user) {
        user.isBusy = false;
        await user.save();

        console.log("user busy in callDisconnect---------", user.isBusy);
      }
    }
  });

  // ===================== Multi-Host / 5-Seat Hosting Events =====================

  const emitToUniqueRooms = (event, payload, roomIds) => {
    const unique = [...new Set(roomIds.filter(Boolean).map((r) => r.toString()))];
    if (!unique.length) return;
    let emitter = io.to(unique[0]);
    for (let i = 1; i < unique.length; i++) {
      emitter = emitter.to(unique[i]);
    }
    emitter.emit(event, payload);
  };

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
        }).select("_id liveStreamingId userId admins").lean();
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
    }
    return {
      keys: Array.from(keys).filter(Boolean),
      hostId: doc?.userId ? doc.userId.toString() : null,
      admins: Array.isArray(doc?.admins) ? doc.admins.map((a) => a.toString()) : [],
    };
  };

  // Audience member requests to join a seat / stage / video call
  socket.on("requestSeat", async (data) => {
    console.log("========= requestSeat In Data =========", data);
    const targetHost = data?.liveUserRoom || data?.liveHostId || data?.liveUserId || liveUserRoom;
    const resolved = await resolveSeatRoomKeys(data);
    emitToUniqueRooms("requestSeat", data, [targetHost, resolved.hostId, ...resolved.admins, ...resolved.keys]);
  });

  // Host invites an audience member to a seat / stage
  socket.on("inviteSeat", async (data) => {
    console.log("========= inviteSeat In Data =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom;
    const resolved = await resolveSeatRoomKeys(data);
    if (data?.userId) {
      for (const k of resolved.keys) approvedSeatJoins.add(`${k}_${data.userId}`);
    }
    emitToUniqueRooms("inviteSeat", data, [data && data.userId, targetRoom, ...resolved.keys]);
  });

  // Host accepts a seat request
  socket.on("acceptSeat", async (data) => {
    console.log("========= acceptSeat In Data =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId || data?.mongoId || liveRoom;
    const resolved = await resolveSeatRoomKeys(data);
    if (data?.userId) {
      for (const k of resolved.keys) approvedSeatJoins.add(`${k}_${data.userId}`);
    }
    emitToUniqueRooms("acceptSeat", data, [data && data.userId, targetRoom, ...resolved.keys]);
  });

  // Host declines a seat request
  socket.on("declineSeat", async (data) => {
    console.log("========= declineSeat In Data =========", data);
    const resolved = await resolveSeatRoomKeys(data);
    emitToUniqueRooms("declineSeat", data, [data && data.userId, ...resolved.keys]);
  });

  // User successfully joins a seat
  socket.on("joinSeat", async (data) => {
    console.log("========= joinSeat In Data =========", data);
    const { mongoId, userId, agoraUID, name, profileImage, seatIndex, level } = data;
    
    let liveUser = null;
    if (mongoId && mongoose.Types.ObjectId.isValid(mongoId)) {
      try {
        liveUser = await LiveUser.findById(mongoId);
      } catch (err) {
        console.log("joinSeat findById error:", err.message);
      }
    }
    const lookupStreamId = data.liveStreamingId || data.liveRoom || liveRoom;
    if (!liveUser && lookupStreamId && mongoose.Types.ObjectId.isValid(lookupStreamId)) {
      liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: lookupStreamId }, { _id: lookupStreamId }] });
    }

    if (liveUser) {
      const roomKeys = getRoomKeys(liveUser, data.liveRoom || data.liveStreamingId || liveRoom);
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

      const idx = (seatIndex !== undefined && seatIndex >= 0 && seatIndex < liveUser.seats.length) ? seatIndex : 1;

      // Resolve privileged status and enforce locked / occupied seat protection
      let isPrivileged = false;
      if (userId) {
        const hostIdStr = liveUser.userId ? liveUser.userId.toString() : "";
        const adminIds = Array.isArray(liveUser.admins) ? liveUser.admins.map((a) => a.toString()) : [];
        isPrivileged = userId.toString() === hostIdStr || adminIds.includes(userId.toString());
        if (!isPrivileged && mongoose.Types.ObjectId.isValid(userId)) {
          try {
            const uPriv = await User.findById(userId).select("isAppAdmin isAdmin");
            if (uPriv && (uPriv.isAppAdmin || uPriv.isAdmin)) isPrivileged = true;
          } catch (_) {}
        }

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
            const candidateKeys = [
              ...roomKeys.map((rk) => `${rk}_${userId}`),
            ];
            const approvedKey = candidateKeys.find((k) => approvedSeatJoins.has(k));
            if (!approvedKey) {
              socket.emit("seatDenied", { reason: "invite_only", seatIndex: idx, message: "Host approval / invite is required to take a seat." });
              return;
            }
            for (const k of candidateKeys) approvedSeatJoins.delete(k);
          }
        }
      }

      if (userId) {
        socket.data = socket.data || {};
        socket.data.activeUserId = userId.toString();
        if (!socket.data.activeRoomIds) socket.data.activeRoomIds = new Set();
        socket.data.activeRoomIds.add(liveUser._id.toString());
        if (liveUser.liveStreamingId) socket.data.activeRoomIds.add(liveUser.liveStreamingId.toString());
        await clearUserFromOtherRooms(io, userId, [
          liveUser._id.toString(),
          liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : "",
          ...roomKeys,
        ]);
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

      // Ensure occupant is also marked active in liveUser.view so audience count & IDs never drift
      if (userId) {
        if (!Array.isArray(liveUser.view)) liveUser.view = [];
        const vIdx = liveUser.view.findIndex((v) => v && v.userId && v.userId.toString() === userId.toString());
        const streamKeyStr = liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : (data.liveStreamingId || "");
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
      }

      liveUser.seats[idx] = { 
        userId, 
        uniqueId: userUniqueId,
        agoraUID, 
        name: resolvedSeatName, 
        profileImage: resolvedSeatImage, 
        isMuted: false, 
        isVideoMuted: false, 
        isLocked: Boolean(liveUser.seats[idx] && liveUser.seats[idx].isLocked === true),
        level: resolvedLevel,
        currentFrame: userFrame,
        vipLevel: userVip,
        seatIndex: idx,
      };
      liveUser.markModified('seats');
      await liveUser.save();
      
      // Notify everyone in the room about the new seat occupant and active views across all room keys
      emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
      emitToUniqueRooms("view", getActiveViews(liveUser), roomKeys);
    }
  });

  // User leaves a seat
  socket.on("leaveSeat", async (data) => {
    console.log("========= leaveSeat In Data =========", data);
    const { mongoId, seatIndex, userId } = data;
    
    let liveUser = null;
    if (mongoId && mongoose.Types.ObjectId.isValid(mongoId)) {
      try {
        liveUser = await LiveUser.findById(mongoId);
      } catch (err) {
        console.log("leaveSeat findById error:", err.message);
      }
    }
    const streamId = data.liveStreamingId || data.liveRoom || liveRoom;
    if (!liveUser && streamId && mongoose.Types.ObjectId.isValid(streamId)) {
      liveUser = await LiveUser.findOne({ $or: [{ liveStreamingId: streamId }, { _id: streamId }] });
    }

    if (liveUser && liveUser.seats && Array.isArray(liveUser.seats)) {
      const roomKeys = getRoomKeys(liveUser, data.liveRoom || data.liveStreamingId || liveRoom);

      if (seatIndex !== undefined && seatIndex >= 0 && seatIndex < liveUser.seats.length && liveUser.seats[seatIndex]) {
        const prev = liveUser.seats[seatIndex];
        liveUser.seats[seatIndex] = makeEmptySeat(seatIndex, prev);
      }
      if (userId) {
        liveUser.seats.forEach((seat, idx) => {
          if (seat && seat.userId && seat.userId.toString() === userId.toString()) {
            liveUser.seats[idx] = makeEmptySeat(idx, seat);
          }
        });
      }
      
      liveUser.markModified('seats');
      await liveUser.save();
      
      emitToUniqueRooms("seatUpdate", liveUser.seats, roomKeys);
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
        if (liveUser && liveUser.seats && liveUser.seats[seatIndex]) {
          const removedUserId = liveUser.seats[seatIndex].userId;
          if (removedUserId && liveUser.userId && removedUserId.toString() === liveUser.userId.toString()) {
            socket.emit("kickDenied", { message: "Room owner cannot be removed from stage!" });
            return;
          }
          liveUser.seats[seatIndex] = { userId: null, agoraUID: null, name: null, profileImage: null, isMuted: false };
          liveUser.markModified('seats');
          await liveUser.save();

          emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, liveRoom));
          if (removedUserId) {
            io.to(removedUserId.toString()).emit("removedFromSeat", { seatIndex, userId: removedUserId.toString() });
          }
        }
      }
    } catch (err) {
      console.error("removeSeat Error:", err);
    }
  });

  // Host mutes/unmutes an occupant
  socket.on("muteSeat", async (data) => {
    try {
      console.log("========= muteSeat In Data =========", data);
      const { mongoId, liveStreamingId, seatIndex, mute } = data || {};
      const lookupId = (mongoId || liveStreamingId || liveRoom || "").toString().trim();
      
      if (lookupId && mongoose.Types.ObjectId.isValid(lookupId)) {
        const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
        if (liveUser && liveUser.seats && liveUser.seats[seatIndex]) {
          const occupantId = liveUser.seats[seatIndex].userId;
          liveUser.seats[seatIndex].isMuted = mute;
          liveUser.markModified('seats');
          await liveUser.save();
          
          emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, liveRoom));
          if (occupantId) {
            io.to(occupantId.toString()).emit("muteUpdate", { mute, seatIndex, userId: occupantId.toString() });
          }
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
      const lookupId = (mongoId || liveStreamingId || liveRoom || "").toString().trim();
      if (!mongoose.Types.ObjectId.isValid(lookupId)) return;

      const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
      if (liveUser && liveUser.seats && liveUser.seats[seatIndex]) {
        liveUser.seats[seatIndex].isLocked = lock;
        liveUser.markModified('seats');
        await liveUser.save();
        
        emitToUniqueRooms("seatUpdate", liveUser.seats, getRoomKeys(liveUser, liveRoom));
      }
    } catch (err) {
      console.error("lockSeat Error:", err);
    }
  });

  // Update participant camera status
  socket.on("updateSeatVideo", async (data) => {
    try {
      console.log("========= updateSeatVideo In Data =========", data);
      const { mongoId, liveStreamingId, seatIndex, isVideoMuted } = data || {};
      const lookupId = (mongoId || liveStreamingId || liveRoom || "").toString().trim();
      if (!lookupId || !mongoose.Types.ObjectId.isValid(lookupId)) return;
      
      const liveUser = await LiveUser.findOne({ $or: [{ _id: lookupId }, { liveStreamingId: lookupId }] });
      if (liveUser && liveUser.seats && liveUser.seats[seatIndex]) {
        liveUser.seats[seatIndex].isVideoMuted = isVideoMuted;
        liveUser.markModified('seats');
        await liveUser.save();
        
        const rKeys = getRoomKeys(liveUser, liveRoom);
        emitToUniqueRooms("seatUpdate", liveUser.seats, rKeys);
        emitToUniqueRooms("updateSeatVideo", data, rKeys);
      }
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
      const isAppAdminForce = data?.forceEnd === true || data?.closedByAdmin === true || (data?.isAdminClose === true && data?.isHostExit !== true);
      const callerId = (data?.callerId || hostUserId || showUserRoom || "").toString();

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
      if (!lu && callerId && mongoose.Types.ObjectId.isValid(callerId)) {
        lu = await LiveUser.findOne({ userId: new mongoose.Types.ObjectId(callerId) });
      }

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
                lu.seats[i] = {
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
              }
            }
            lu.markModified("seats");
          }
          lu.isHostOffline = true;
          await lu.save();
          const activeViews = getActiveViews(lu);
          for (const key of getRoomKeys(lu, targetRoom)) {
            io.in(key).emit("view", activeViews);
            io.in(key).emit("seatUpdate", lu.seats);
          }
          return;
        }
        const roomHostStr = lu.userId ? lu.userId.toString() : "";
        const isHostLeaving = Boolean(roomHostStr && (!callerId || roomHostStr === callerId));
        const activeAdmins = getActiveNonHostAdminsInRoom(lu, io, callerId);

        if (!isAppAdminForce && isHostLeaving && activeAdmins.length > 0) {
          console.log(`[Socket endRoom] Host ${roomHostStr} left room ${lu._id}, keeping live under admins:`, activeAdmins);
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
          const remainingAdmins = getActiveNonHostAdminsInRoom(lu, io, callerId);
          if (!lu.isHostOffline || remainingAdmins.length > 0) {
            await lu.save();
            const activeViews = getActiveViews(lu);
            for (const key of getRoomKeys(lu, targetRoom)) {
              io.in(key).emit("view", activeViews);
            }
            return;
          }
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
        await LiveUser.deleteMany({ userId: new mongoose.Types.ObjectId(hostUserId) });
        await User.findByIdAndUpdate(hostUserId, { isLive: false, isBusy: false });
      }

      if (targetRoom) {
        console.log(`[Socket] Room ${targetRoom} ended`);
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
    if (targetRoom) {
      try {
        if (mongoose.Types.ObjectId.isValid(targetRoom)) {
          const lu = await LiveUser.findOne({
            $or: [
              { liveStreamingId: new mongoose.Types.ObjectId(targetRoom) },
              { _id: new mongoose.Types.ObjectId(targetRoom) },
            ],
          });
          if (lu) {
            if (lu.isPermanentAdminRoom === true || lu.isFamilyRoom === true) {
              return;
            }
            await User.findByIdAndUpdate(lu.userId, { isLive: false, isBusy: false });
            await lu.deleteOne();
          }
        }
        io.in(targetRoom.toString()).emit("roomEnded", {
          liveStreamingId: targetRoom.toString(),
          message: "The room has been closed by an Admin.",
        });
        io.emit("roomClosedGlobally", {
          liveStreamingId: targetRoom.toString(),
        });
      } catch (e) {
        console.error("adminCloseRoom error:", e);
      }
    }
  });

  // Admin update room title, skin, announcement
  socket.on("adminUpdateRoom", async (data) => {
    console.log("========= adminUpdateRoom =========", data);
    const targetRoom = data?.liveRoom || data?.liveStreamingId;
    if (targetRoom && mongoose.Types.ObjectId.isValid(targetRoom)) {
      try {
        const lu = await LiveUser.findOne({
          $or: [
            { liveStreamingId: new mongoose.Types.ObjectId(targetRoom) },
            { _id: new mongoose.Types.ObjectId(targetRoom) },
          ],
        });
        if (lu) {
          if (data.roomTitle) lu.roomTitle = data.roomTitle;
          if (data.roomSkin) lu.roomSkin = data.roomSkin;
          if (data.roomTopic) lu.roomTopic = data.roomTopic;
          if (data.coverImage) lu.coverImage = data.coverImage;
          await lu.save();

          io.in(targetRoom.toString()).emit("roomDetailsUpdated", {
            liveStreamingId: targetRoom.toString(),
            roomTitle: lu.roomTitle,
            roomSkin: lu.roomSkin,
            roomTopic: lu.roomTopic,
            coverImage: lu.coverImage,
          });
        }
      } catch (e) {
        console.error("adminUpdateRoom error:", e);
      }
    }
  });

  // Admin kick user from room (Room Owner cannot be kicked)
  socket.on("adminKickUser", async (data) => {
    console.log("========= adminKickUser =========", data);
    const { targetRoom, kickedUserId } = data;
    if (targetRoom && kickedUserId) {
      try {
        const q = mongoose.Types.ObjectId.isValid(targetRoom)
          ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }, { channel: targetRoom }] }
          : { channel: targetRoom };
        const liveUser = await LiveUser.findOne(q);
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
          await liveUser.save();
        }
      } catch (_) {}
      io.in(kickedUserId.toString()).emit("userKickedByAdmin", {
        targetRoom,
        message: "You have been removed from this room by the Admin.",
      });
    }
  });

  // ONLY Room Owner can restore a kicked/blocked user from the room
  socket.on("unblockUserFromRoom", async (data) => {
    try {
      const targetRoom = (data?.liveStreamingId || data?.liveRoom || "").toString();
      const actorId = (data?.actorId || data?.hostId || "").toString();
      const targetUserId = (data?.userId || "").toString();
      if (!targetRoom || !targetUserId) return;
      const q = mongoose.Types.ObjectId.isValid(targetRoom)
        ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }, { channel: targetRoom }] }
        : { channel: targetRoom };
      const liveUser = await LiveUser.findOne(q);
      if (!liveUser || !liveUser.userId) return;
      if (actorId && liveUser.userId.toString() !== actorId) {
        socket.emit("kickDenied", { message: "Only the Room Owner can remove a kicked user!" });
        return;
      }
      liveUser.blockedUsers = (liveUser.blockedUsers || []).filter((id) => id.toString() !== targetUserId);
      liveUser.markModified("blockedUsers");
      await liveUser.save();
      io.in(targetRoom).emit("userUnkickedFromRoom", { liveStreamingId: targetRoom, userId: targetUserId });
    } catch (e) {
      console.error("unblockUserFromRoom error:", e);
    }
  });

  // TRUTH & DARE EVENTS
  socket.on("truthDareJoin", async (data) => {
    console.log("========= truthDareJoin =========", data);
    const { liveRoom } = data;
    if (liveRoom) {
      io.in(liveRoom).emit("truthDareJoin", data);
    }
  });

  socket.on("truthDareLeaveSeat", async (data) => {
    console.log("========= truthDareLeaveSeat =========", data);
    const { liveRoom } = data;
    if (liveRoom) {
      io.in(liveRoom).emit("truthDareLeaveSeat", data);
    }
  });

  socket.on("truthDareStartSpin", async (data) => {
    console.log("========= truthDareStartSpin =========", data);
    const { liveRoom, occupiedSeats } = data;
    if (liveRoom) {
      io.in(liveRoom).emit("truthDareStartSpin", data);
      
      // Select random occupied seat after 3 seconds (simulating turntable rotation)
      setTimeout(() => {
        let pool = (Array.isArray(occupiedSeats) && occupiedSeats.length > 0)
          ? occupiedSeats
          : [0, 1, 2, 3, 4, 5, 6, 7, 8, 9];
        
        let seat1 = pool[Math.floor(Math.random() * pool.length)];
        let poolRemaining = pool.filter(s => s !== seat1);
        let seat2 = poolRemaining.length > 0
          ? poolRemaining[Math.floor(Math.random() * poolRemaining.length)]
          : (seat1 + 1) % 10;
        
        console.log(`========= truthDareResult ========= liveRoom: ${liveRoom} seat1: ${seat1} seat2: ${seat2}`);
        io.in(liveRoom).emit("truthDareResult", { seat1, seat2 });
      }, 3000);
    }
  });

  socket.on("truthDareCompleteDare", async (data) => {
    console.log("========= truthDareCompleteDare =========", data);
    const { liveRoom, userId, userName, diamonds, giftImage } = data;
    if (liveRoom) {
      io.in(liveRoom).emit("truthDareCompleteDare", data);
      io.in(liveRoom).emit("gift", {
        userId,
        userName,
        giftImage: giftImage || "Images/IconsImage/gift.png",
      });
      io.in(liveRoom).emit("comment", {
        liveStreamingId: liveRoom,
        message: `🎁 ${userName || 'Player'} successfully completed the Dare and received ${diamonds || 50} Diamonds!`,
        user: "System",
        image: "",
        userID: "system",
      });
    }
  });

  socket.on("disconnect", async () => {
    const hasOtherSocketForUser = (uid, roomCheck = null) => {
      if (!uid) return false;
      const uidStr = uid.toString();
      const rcStr = roomCheck ? roomCheck.toString() : null;
      for (const [sid, s] of io.sockets.sockets) {
        if (sid === socket.id || !s.connected) continue;
        try {
          const qGlobal = s.handshake?.query?.globalRoom?.toString();
          if (!rcStr && qGlobal === uidStr) return true;
          if (s.data && s.data.activeUserId === uidStr) {
            if (!rcStr) return true;
            if (s.data.activeRoomIds && s.data.activeRoomIds.has(rcStr)) return true;
          }
          if (s.handshake?.query?.obj) {
            const o = JSON.parse(s.handshake.query.obj);
            const sShow = (o?.showUserRoom || "").toString();
            const sHost = (o?.liveUserRoom || "").toString();
            const sLive = (o?.liveRoom || o?.mongoId || "").toString();
            if ((sShow === uidStr || sHost === uidStr) && (!rcStr || sLive === rcStr)) {
              return true;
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
          !hasOtherSocketForUser(disconnectingUid, hostRoomDoc.liveStreamingId || hostRoomDoc._id)
        ) {
          const trackedDocId = hostRoomDoc._id.toString();
          const trackedStreamId = hostRoomDoc.liveStreamingId ? hostRoomDoc.liveStreamingId.toString() : null;

          // Grace window (120 seconds): allow network/app-switch reconnects without killing active room
          setTimeout(async () => {
            try {
              const latestDoc = await LiveUser.findById(trackedDocId);
              if (!latestDoc) return;
              // If host reconnected via another socket in the meantime, do nothing!
              if (hasOtherSocketForUser(disconnectingUid, trackedStreamId || trackedDocId)) {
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

    // --- VIDEO ROOM SYNC EVENTS ---
    socket.on("playVideo", (data) => {
      // data: { liveRoom: "...", time: 1.5 }
      io.in(data.liveRoom).emit("onPlayVideo", data);
    });

    socket.on("pauseVideo", (data) => {
      io.in(data.liveRoom).emit("onPauseVideo", data);
    });

    socket.on("seekVideo", (data) => {
      io.in(data.liveRoom).emit("onSeekVideo", data);
    });

    socket.on("changeVideo", (data) => {
      // data: { liveRoom: "...", videoUrl: "..." }
      io.in(data.liveRoom).emit("onChangeVideo", data);
    });
    // ------------------------------

    if ((videoCallRoom && !callRoom) || (callRoom && !videoCallRoom)) {
      if (callRoom) {
        query = callRoom;
      } else if (videoCallRoom) {
        query = videoCallRoom;
      }

      const history = await History.findById(query);
      if (query) {
        if (history) {
          await History.updateMany(
            { callUniqueId: new mongoose.Types.ObjectId(query) },
            {
              $set: {
                callEndTime: new Date().toLocaleString("en-US", {
                  timeZone: "Asia/Kolkata",
                }),
                duration: moment.utc(moment(new Date(history.callEndTime)).diff(moment(new Date(history.callStartTime)))) / 1000,
              },
            },
            { new: true }
          );

          const chat = await Chat.findOne({ callId: query }); //historyId

          if (chat) {
            chat.callDuration = moment.utc(moment(new Date(history.callEndTime)).diff(moment(new Date(history.callStartTime)))).format("HH:mm:ss");
            chat.callType = 1; // 1. receive
            chat.isRead = true;
            chat.messageType = 5;
            await chat.save();
          }

          const callerId = await User.findById(history.userId);
          const receiverId = await User.findById(history.receiverId);

          // Busy False Caller
          if (callerId) {
            callerId.isBusy = false;
            await callerId.save();
          }
          // Busy False receiver
          if (receiverId) {
            receiverId.isBusy = false;
            await receiverId.save();
          }
        }

        // Set Call StartTime To EndTime Duration In Chat List
        if (callRoom) {
          const chat = await Chat.findOne({ callId: callRoom }); //historyId

          if (chat) {
            chat.callDuration = moment.utc(moment(new Date(history.callEndTime)).diff(moment(new Date(history.callStartTime)))).format("HH:mm:ss");
            chat.callType = 1; // 1. receive
            chat.isRead = true;
            chat.messageType = 5;
            await chat.save();
          }
        }
      }
    }
  });

  socket.on("changeRoomMode", async (data) => {
    console.log("========= changeRoomMode =========", data);
    const { liveRoom: reqRoom, mode, videoUrl, trackName, isPlaying } = data || {};
    const targetRoom = (reqRoom || liveRoom || "").toString();
    if (targetRoom) {
      try {
        const query = mongoose.Types.ObjectId.isValid(targetRoom)
          ? { $or: [{ liveStreamingId: targetRoom }, { _id: targetRoom }] }
          : { liveStreamingId: targetRoom };
        const liveUser = await LiveUser.findOne(query);
        if (liveUser && mode) {
          liveUser.mode = mode.toString().trim();
          await liveUser.save();
        }
      } catch (err) {
        console.log("changeRoomMode DB sync error:", err.message);
      }
      global.io.in(targetRoom).emit("roomModeChanged", {
        liveRoom: targetRoom,
        mode,
        videoUrl: videoUrl || "",
        trackName: trackName || "",
        isPlaying: Boolean(isPlaying),
      });
      global.io.in(targetRoom).emit("roomSettingsUpdate", {
        mode,
      });
    }
  });

  socket.on("roomMusicState", (data) => {
    const targetRoom = (data?.liveRoom || liveRoom || "").toString();
    if (targetRoom) {
      global.io.in(targetRoom).emit("roomMusicState", {
        liveRoom: targetRoom,
        trackName: data?.trackName || "",
        isPlaying: Boolean(data?.isPlaying),
      });
    }
  });

  socket.on("requestRoomEntry", (data) => {
    const targetHost = data?.hostId || data?.liveUserRoom || liveUserRoom;
    const targetRoom = data?.liveRoom || data?.liveStreamingId || liveRoom;
    emitToUniqueRooms("requestRoomEntry", data, [targetHost, targetRoom]);
  });

  socket.on("approveRoomEntry", (data) => {
    if (data?.userId) {
      io.to(data.userId.toString()).emit("roomEntryApproved", data);
    }
  });

  socket.on("declineRoomEntry", (data) => {
    if (data?.userId) {
      io.to(data.userId.toString()).emit("roomEntryDeclined", data);
    }
  });

  socket.on("changeVideoUrl", async (data) => {
    console.log("========= changeVideoUrl =========", data);
    const { liveRoom, videoUrl, youtubeVideoId, title, thumbnail } = data;
    if (liveRoom) {
      global.io.in(liveRoom).emit("videoUrlChanged", {
        liveRoom,
        videoUrl,
        youtubeVideoId,
        title,
        thumbnail,
      });
    }
  });

  socket.on("updateVideoUrl", async (data) => {
    console.log("========= updateVideoUrl =========", data);
    const { liveRoom, videoUrl, youtubeVideoId, title, thumbnail } = data;
    if (liveRoom) {
      global.io.in(liveRoom).emit("videoUrlChanged", {
        liveRoom,
        videoUrl,
        youtubeVideoId,
        title,
        thumbnail,
      });
    }
  });

  // Sync fresh room state (seats, active views, admins) without overwriting active occupants
  socket.on("syncRoomState", async (data) => {
    try {
      const targetId = (data?.mongoId || data?.liveStreamingId || liveRoom || mongoRoomId || "").toString().trim();
      if (!targetId || !mongoose.Types.ObjectId.isValid(targetId)) return;
      const lu = await LiveUser.findOne({ $or: [{ _id: targetId }, { liveStreamingId: targetId }] });
      if (!lu) return;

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

      socket.emit("roomStateSynced", {
        liveStreamingId: lu.liveStreamingId ? lu.liveStreamingId.toString() : lu._id.toString(),
        mongoId: lu._id.toString(),
        seats: lu.seats || [],
        view: getActiveViews(lu),
        admins: lu.admins || [],
        micCount: lu.micCount || (lu.seats ? lu.seats.length : 10),
        roomLevel: lu.roomLevel || 1,
        mode: lu.mode || "chat",
      });
    } catch (err) {
      console.warn("syncRoomState warn:", err.message);
    }
  });
});

