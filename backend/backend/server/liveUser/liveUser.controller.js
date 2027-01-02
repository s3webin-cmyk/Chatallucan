const LiveUser = require("./liveUser.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");
const Block = require("../block/block.model");
const User = require("../user/user.model");
const Follow = require("../follow/follow.model");
const RoomPremium = require("../roomPremium/roomPremium.model");
const Family = require("../family/family.model");

const { RtcRole, RtcTokenBuilder } = require("agora-access-token");

const config = require("../../config");
const mongoose = require("mongoose");
const admin = require("../../util/privateKey");
const notificationUtil = require("../../util/notification");

// Track paid room entry per viewer per room instance (6h TTL) so re-checking or transitioning never double-charges
const paidRoomEntries = new Map();
function paidEntryKey(roomObjId, viewerId) {
  return `${roomObjId}:${viewerId}`;
}
function hasPaidEntry(roomObjId, viewerId) {
  if (!roomObjId || !viewerId) return false;
  const k = paidEntryKey(roomObjId, viewerId);
  const ts = paidRoomEntries.get(k);
  if (!ts) return false;
  if (Date.now() - ts > 6 * 3600 * 1000) {
    paidRoomEntries.delete(k);
    return false;
  }
  return true;
}
function markPaidEntry(roomObjId, viewerId) {
  if (!roomObjId || !viewerId) return;
  paidRoomEntries.set(paidEntryKey(roomObjId, viewerId), Date.now());
}
const {
  MAX_SEATS_CAP,
  ROOM_ENTER_PERMISSIONS,
  MIC_PERMISSIONS,
  effectiveVipLevel,
  getMaxMicsForLevel,
  getMaxMicsForPolicy,
  getMaxRoomAdminsForVip,
  getRoomThemePictureLimit,
  canUseEnterPermission,
  matchPermissionKey,
  normalizeMicCount,
  resizeSeatsArray,
  syncUserRoomProgress,
} = require("./roomLevelRules");

const {
  getRoomKeys,
  getActiveViews,
  getActiveNonHostAdminsInRoom,
  markHostOfflineKeepRoom,
  closeAndDeleteRoom,
} = require("./roomLifecycleHelper");

async function hasActiveRoomPremium(hostUserId) {
  if (!hostUserId || !mongoose.Types.ObjectId.isValid(hostUserId)) return false;
  try {
    const active = await RoomPremium.findOne({
      userId: hostUserId,
      isActive: true,
      endDate: { $gt: new Date() },
    }).select("_id");
    return Boolean(active);
  } catch (_) {
    return false;
  }
}

const deriveNumericRoomNumber = (seed) => {
  const s = (seed || "").toString();
  let hash = 0;
  for (let i = 0; i < s.length; i++) {
    hash = ((hash * 31) + s.charCodeAt(i)) & 0x7FFFFFFF;
  }
  return 100000 + (hash % 900000);
};

const generateUniqueRoomNumber = async (fallbackSeed, excludedNumber = null) => {
  for (let attempt = 0; attempt < 20; attempt++) {
    const candidate = Math.floor(100000 + Math.random() * 900000);
    if (excludedNumber && Number(excludedNumber) === candidate) continue;
    const [existsLive, existsUser] = await Promise.all([
      LiveUser.exists({ roomNumber: candidate }),
      User.exists({ $or: [{ roomNumber: candidate }, { uniqueId: candidate }] }),
    ]);
    if (!existsLive && !existsUser) return candidate;
  }
  const derived = deriveNumericRoomNumber(fallbackSeed || Date.now().toString());
  return excludedNumber && Number(excludedNumber) === derived ? derived + 1 : derived;
};

const LiveUserFunction = async (liveUser, user) => {
  liveUser.name = user.name;
  liveUser.country = user.country;
  liveUser.profileImage = user.profileImage;
  liveUser.album = user.album;
  liveUser.channel = user.channel;
  liveUser.coin = user.coin;
  liveUser.userId = user._id;
  liveUser.dob = user.dob;
  liveUser.totalViews = user.totalViews || 0;
  // liveUser.view = null;
  await liveUser.save();
  return liveUser;
};

function computeUserAge(user) {
  if (!user) return null;
  if (user.age !== undefined && user.age !== null && user.age !== "") {
    const n = Number(user.age);
    if (Number.isFinite(n) && n > 0) return n;
  }
  const dobRaw = (user.dob || "").toString().trim();
  if (!dobRaw) return null;
  let birth = null;
  const dmy = dobRaw.match(/^(\d{1,2})[\/\-](\d{1,2})[\/\-](\d{4})$/);
  if (dmy) {
    birth = new Date(Number(dmy[3]), Number(dmy[2]) - 1, Number(dmy[1]));
  } else {
    const parsed = new Date(dobRaw);
    if (!Number.isNaN(parsed.getTime())) birth = parsed;
  }
  if (!birth || Number.isNaN(birth.getTime())) return null;
  const now = new Date();
  let age = now.getFullYear() - birth.getFullYear();
  const m = now.getMonth() - birth.getMonth();
  if (m < 0 || (m === 0 && now.getDate() < birth.getDate())) age--;
  return age;
}

exports.userIsLive = async (req, res) => {
  try {
    if (!req.body.userId || !mongoose.Types.ObjectId.isValid(req.body.userId)) {
      return res.status(400).json({ status: false, message: "Invalid Detail...!" });
    }
    const isPrivilegeAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    if (req.user && !isPrivilegeAdmin && String(req.user._id) !== String(req.body.userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot start a live session for another user." });
    }

    const user = await User.findById(req.body.userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User Is Not Exist...!" });
    }

    const hostAge = computeUserAge(user);
    if (hostAge !== null && hostAge < 18) {
      return res.status(403).json({
        status: false,
        message: "You must be at least 18 years old to start a live room.",
      });
    }

    if (!global.settingJSON) {
      return res.status(200).json({ status: false, message: "Setting Is Not Exist...!" });
    }

    const liveStreamingHistory = new LiveStreamingHistory();

    //Generate Token
    const role = RtcRole.PUBLISHER;
    const uid = req.body.agoraUID ? req.body.agoraUID : 0;
    const expirationTimeInSeconds = 24 * 3600;
    const currentTimestamp = Math.floor(Date.now() / 1000);
    const privilegeExpiredTs = currentTimestamp + expirationTimeInSeconds;

    const token = await RtcTokenBuilder.buildTokenWithUid(global.settingJSON.agoraKey, global.settingJSON.agoraCertificate, liveStreamingHistory._id.toString(), uid, role, privilegeExpiredTs);

    user.isOnline = true;
    user.isBusy = true;
    user.isLive = true;
    user.token = token;  // keep on User for backward-compat
    user.channel = liveStreamingHistory._id.toString();
    user.liveStreamingId = liveStreamingHistory._id.toString();
    user.agoraUID = req.body.agoraUID ? req.body.agoraUID : 0;

    liveStreamingHistory.userId = user._id;
    liveStreamingHistory.coverImage = req.file ? config.baseURL + req.file.path : user.profileImage;
    liveStreamingHistory.profileImage = user.profileImage;
    liveStreamingHistory.startTime = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });
    liveStreamingHistory.isPrivateLive = req.body.isPrivateLive === true || req.body.isPrivateLive === "true";

    await Promise.all([
      user.save(),
      liveStreamingHistory.save(),
      LiveUser.deleteOne({ userId: user._id, isPermanentAdminRoom: { $ne: true }, isFamilyRoom: { $ne: true } }),
    ]);

    let liveUserStreaming;
    const newLiveUser = new LiveUser();
    newLiveUser.liveStreamingId = liveStreamingHistory._id;
    newLiveUser.agoraUID = req.body.agoraUID;
    newLiveUser.diamond = user.diamond;
    newLiveUser.coverImage = req.file ? config.baseURL + req.file.path : user.profileImage;
    // ── CRITICAL FIX: persist token + channel on LiveUser so the API response
    //    (which returns the LiveUser doc, not the User doc) contains a valid token.
    //    Without this, liveHost.token was null and Agora channel join failed silently.
    newLiveUser.token = token;
    newLiveUser.channel = liveStreamingHistory._id.toString();
    newLiveUser.isVideoRoom = req.body.isVideoRoom === true || req.body.isVideoRoom === "true";
    newLiveUser.isMultiLive = (req.body.isMultiLive === true || req.body.isMultiLive === "true" || newLiveUser.isVideoRoom);
    newLiveUser.isAudioLive = (req.body.isAudioLive === true || req.body.isAudioLive === "true");
    newLiveUser.isPrivateLive = req.body.isPrivateLive === true || req.body.isPrivateLive === "true";

    const DEFAULT_ROOM_TITLE = "hey!come and lets chat";
    const reqRoomName = (req.body.roomName || "").toString().trim();
    const reqRoomTitle = (req.body.roomTitle || "").toString().trim();
    const savedRoomName = (user.roomName || "").toString().trim();
    const hostNameLower = (user.name || "").toString().trim().toLowerCase();
    const safeSavedRoomName =
      savedRoomName && savedRoomName.toLowerCase() !== hostNameLower ? savedRoomName : "";
    const hasCustomReqTitle =
      reqRoomTitle.length > 0 && reqRoomTitle.toLowerCase() !== DEFAULT_ROOM_TITLE;
    const effectiveRoomName =
      reqRoomName ||
      (hasCustomReqTitle ? reqRoomTitle : "") ||
      safeSavedRoomName ||
      "Party Room";

    let persistentRoomNumber = user.roomNumber;
    if (!persistentRoomNumber || (user.uniqueId && Number(persistentRoomNumber) === Number(user.uniqueId))) {
      persistentRoomNumber = await generateUniqueRoomNumber(user._id.toString(), user.uniqueId);
    }

    newLiveUser.roomName = effectiveRoomName;
    newLiveUser.roomImage = req.file ? config.baseURL + req.file.path : (req.body.roomImage || user.roomImage || "");
    newLiveUser.roomFrame = req.body.roomFrame || user.roomFrame || "";
    newLiveUser.roomTitle = effectiveRoomName;
    newLiveUser.roomNumber = persistentRoomNumber;
    newLiveUser.roomSkin = req.body.roomSkin || user.roomSkin || "Nature";
    newLiveUser.announcement = req.body.announcement || user.roomAnnouncement || "Welcome everyone! Let's chat and have fun together!";
    if (req.body.roomTopic) newLiveUser.roomTopic = req.body.roomTopic;

    const persistCustomName = reqRoomName || (hasCustomReqTitle ? reqRoomTitle : "");
    const userIdentityUpdates = {};
    if (!user.roomNumber || Number(user.roomNumber) !== Number(persistentRoomNumber)) {
      userIdentityUpdates.roomNumber = persistentRoomNumber;
    }
    if (persistCustomName && persistCustomName !== savedRoomName) {
      userIdentityUpdates.roomName = persistCustomName;
    }
    if (Object.keys(userIdentityUpdates).length > 0) {
      await User.findByIdAndUpdate(user._id, { $set: userIdentityUpdates });
    }

    // Host is the primary room admin
    const hostAdminId = user._id.toString();
    newLiveUser.adminId = hostAdminId;
    newLiveUser.adminName = user.name || "Host";
    newLiveUser.adminImage = user.profileImage || "";
    newLiveUser.admins = [hostAdminId];
    if (req.body.adminId && req.body.adminId.toString() !== hostAdminId) {
      newLiveUser.admins.push(req.body.adminId.toString());
    }
    newLiveUser.isHostOffline = false;

    // Carry over persistent Room Level & progress (so hosts never lose unlocked room perks)
    const hostRoomLevel = Math.max(1, Number(user.roomLevel) || 1);
    const hostVipLevel = effectiveVipLevel(user);
    const hasPremium = await hasActiveRoomPremium(user._id);
    newLiveUser.roomLevel = hostRoomLevel;
    newLiveUser.roomExp = Number.isFinite(Number(user.roomExp)) ? Number(user.roomExp) : 150;
    newLiveUser.roomTargetExp = Number(user.roomTargetExp) || 5250;
    newLiveUser.roomPresentation = req.body.roomPresentation || user.roomPresentation || "";

    // Paid Entry Fees: Video Mode (1 diamond default) & Female Audio Mode (1 diamond)
    const isFemaleHost = (user.gender || "").toString().trim().toLowerCase() === "female";
    if (req.body.entryDiamondFee !== undefined) {
      newLiveUser.entryDiamondFee = Math.max(0, Number(req.body.entryDiamondFee) || 0);
    } else if (newLiveUser.isVideoRoom || (newLiveUser.isAudioLive && isFemaleHost)) {
      newLiveUser.entryDiamondFee = 1;
    } else {
      newLiveUser.entryDiamondFee = 0;
    }

    // Seat count gated by VIP tier + Room Premium (10 normal; 15/25 Premium; VIP1=15, VIP2=20, VIP5=25, VIP10=30)
    // Upgrade legacy user.roomMicCount === 4 default up to 10 seats unless host explicitly requested a count
    const maxSeatsForHost = getMaxMicsForPolicy({ vipLevel: hostVipLevel, roomLevel: hostRoomLevel, hasRoomPremium: hasPremium });
    const storedMicCount = Number(user.roomMicCount) || 0;
    const defaultMinMics = Math.min(10, maxSeatsForHost);
    const requestedOrSavedMics = req.body.micCount
      ? Number(req.body.micCount)
      : (storedMicCount <= 4 ? defaultMinMics : storedMicCount);
    const effectiveMicCount = normalizeMicCount(
      requestedOrSavedMics,
      hostRoomLevel,
      hostVipLevel,
      hasPremium
    );
    newLiveUser.micCount = effectiveMicCount;
    if (storedMicCount <= 4 && effectiveMicCount > storedMicCount) {
      await User.findByIdAndUpdate(user._id, { roomMicCount: effectiveMicCount });
    }

    // VIP-gated enter permissions (Normal user = Everyone; VIP 1+ = VIP Only / Non-VIP Only / Girls Only / Followers Only / Request)
    const savedEnterPerm = matchPermissionKey(ROOM_ENTER_PERMISSIONS, user.roomEnterPermission) || "Everyone";
    newLiveUser.roomEnterPermission =
      canUseEnterPermission(savedEnterPerm, hostVipLevel).allowed ? savedEnterPerm : "Everyone";

    const savedMicPerm = matchPermissionKey(MIC_PERMISSIONS, user.roomMicPermission || user.micPermission) || "Everyone";
    newLiveUser.micPermission = savedMicPerm;

    if (req.body.isFamilyRoom === true || req.body.isFamilyRoom === "true") {
      newLiveUser.isFamilyRoom = true;
      if (req.body.familyId && mongoose.Types.ObjectId.isValid(req.body.familyId)) {
        newLiveUser.familyId = new mongoose.Types.ObjectId(req.body.familyId);
      }
      newLiveUser.familyRoomAccess = req.body.familyRoomAccess || "Family Only";
    }
    newLiveUser.mode = req.body.mode || (newLiveUser.isVideoRoom ? "videoRoom" : "chat");

    // Initialize host inside active view immediately so viewers/admins see host & live count
    newLiveUser.view = [
      {
        userId: user._id,
        uniqueId: user.uniqueId ? user.uniqueId.toString() : user._id.toString().substring(0, 8),
        name: user.name || "Host",
        profileImage: user.profileImage || "",
        liveStreamingId: liveStreamingHistory._id.toString(),
        isAdd: true,
      },
    ];

    // Initialize seats matching effectiveMicCount (host occupies seat 0)
    newLiveUser.seats = resizeSeatsArray([], effectiveMicCount);
    newLiveUser.seats[0] = {
      userId: user._id,
      uniqueId: user.uniqueId ? user.uniqueId.toString() : user._id.toString().substring(0, 8),
      agoraUID: req.body.agoraUID || 0,
      name: user.name,
      profileImage: user.profileImage,
      currentFrame: user.currentFrame || "",
      vipLevel: hostVipLevel,
      isMuted: false,
      isVideoMuted: false,
      isLocked: false,
      seatIndex: 0
    };

    // Set numeric type for easier filtering (0: Standard, 1: Multi, 2: Audio)
    newLiveUser.type = newLiveUser.isAudioLive ? 2 : newLiveUser.isMultiLive ? 1 : 0;

    liveUserStreaming = await LiveUserFunction(newLiveUser, user);

    const data = await LiveUser.findById(newLiveUser._id);

    // Send push notifications to invited friends
    if (req.body.invitedFriends) {
      try {
        const invitedFriendsList = JSON.parse(req.body.invitedFriends);
        if (Array.isArray(invitedFriendsList) && invitedFriendsList.length > 0) {
          const friends = await User.find({ _id: { $in: invitedFriendsList }, fcm_token: { $ne: null } });
          const title = `${user.name} started a live stream!`;
          const body = "Tap to join their live room now!";
          for (const friend of friends) {
            await notificationUtil.sendFCMNotification(friend.fcm_token, title, body);
          }
        }
      } catch (e) {
        console.log("Error sending push notifications to invited friends", e);
      }
    }

    res.status(200).json({
      status: true,
      message: "Success",
      liveHost: data,
    });

    if (global.io) {
      global.io.emit("roomStartedGlobally", {
        liveStreamingId: liveStreamingHistory._id.toString(),
        mongoId: newLiveUser._id.toString(),
        userId: user._id.toString(),
        isAudioLive: Boolean(newLiveUser.isAudioLive),
        isVideoRoom: Boolean(newLiveUser.isVideoRoom),
        isMultiLive: Boolean(newLiveUser.isMultiLive),
      });
    }

    try {
      const rawUsers = await User.find({
        $and: [{ isBlock: false }, { _id: { $ne: user._id } }],
      }).distinct("fcm_token");
      const users = (rawUsers || []).filter((t) => typeof t === "string" && t.trim().length > 0);

      if (users.length !== 0) {
        const adminPromise = await admin;
        const payload = {
          tokens: users,
          notification: {
            title: `${user.name || "Host"} is live now`,
            body: "Click and watch now!",
            image: user.profileImage || "",
          },
          data: {
            _id: user._id.toString(),
            profileImage: (user.profileImage || "").toString(),
            isLive: Boolean(user.isLive).toString(),
            token: (user.token || token || "").toString(),
            diamond: (user.diamond ?? 0).toString(),
            channel: (user.channel || "").toString(),
            level: (user.level ?? "").toString(),
            name: (user.name || "").toString(),
            age: (user.age ?? "").toString(),
            callCharge: (user.callCharge ?? "").toString(),
            isOnline: Boolean(user.isOnline).toString(),
            coin: (user.coin ?? 0).toString(),
            liveStreamingId: liveStreamingHistory._id.toString(),
            mongoId: newLiveUser._id.toString(),
            view: (data.view || 0).toString(),
            isBusy: Boolean(user.isBusy).toString(),
            isMultiLive: Boolean(data.isMultiLive).toString(),
            isAudioLive: Boolean(data.isAudioLive).toString(),
            isPrivateLive: Boolean(data.isPrivateLive).toString(),
            type: "LIVE",
          },
        };

        if (typeof adminPromise.messaging().sendEachForMulticast === "function") {
          await adminPromise.messaging().sendEachForMulticast(payload).catch(() => {});
        } else if (typeof adminPromise.messaging().sendMulticast === "function") {
          await adminPromise.messaging().sendMulticast(payload).catch(() => {});
        }
      }
    } catch (fcmBgErr) {
      console.log("Non-fatal live start FCM error:", fcmBgErr.message);
    }
  } catch (error) {
    console.log(error);
    if (!res.headersSent) {
      return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
    }
  }
};

exports.getLiveUserList = async (req, res) => {
  try {
    const rawLoginUserId = req.query.loginUserId;

    // Validate that loginUserId is a proper 24-hex-char MongoDB ObjectId
    if (!rawLoginUserId || !mongoose.Types.ObjectId.isValid(rawLoginUserId)) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }

    const loginUserId = new mongoose.Types.ObjectId(rawLoginUserId);

    const [loginUser, array1, array2] = await Promise.all([
      User.findById(loginUserId),
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
    ]);

    if (!loginUser) {
      return res.status(200).json({ status: false, message: "User does not exist." });
    }

    if (!global.settingJSON) {
      return res.status(200).json({ status: false, message: "Setting does not found." });
    }

    const filter = req.query.filter || "recently";
    const blockUser = [...array1, ...array2];

    // Show all active live rooms including all 20 continuous audio rooms to every user
    let matchQuery = { userId: { $nin: blockUser } };

    if (filter === "following") {
      const followingIds = await Follow.find({ from: loginUserId }).distinct("to");
      matchQuery.userId = { $in: followingIds, $nin: blockUser };
    } else if (filter === "managed") {
      matchQuery.$or = [
        { userId: loginUserId },
        { adminId: loginUserId },
        { admins: loginUserId },
        { admins: loginUserId.toString() },
      ];
    }

    const user = await LiveUser.aggregate([
      {
        $match: matchQuery,
      },
      {
        $sort: { isPermanentAdminRoom: -1, permanentRoomIndex: 1, createdAt: -1 },
      },
      {
        $lookup: {
          from: "liveviews",
          as: "totalUser",
          localField: "liveStreamingId",
          foreignField: "liveStreamingId",
        },
      },
      {
        $lookup: {
          from: "follows",
          as: "friends",
          let: {
            fromId: loginUser._id,
            toId: "$userId",
          },
          pipeline: [
            {
              $match: {
                $expr: {
                  $or: [
                    {
                      $and: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$toId"] }],
                    },
                    {
                      $and: [{ $eq: ["$to", "$$fromId"] }, { $eq: ["$from", "$$toId"] }],
                    },
                  ],
                },
              },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "users",
          localField: "userId",
          foreignField: "_id",
          as: "userDoc",
        },
      },
      {
        $unwind: {
          path: "$userDoc",
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $addFields: {
          isFake: { $ifNull: ["$userDoc.isFake", false] },
          video: { $ifNull: ["$userDoc.video", ""] },
          isAdmin: { $ifNull: ["$userDoc.isAdmin", false] },
          uniqueId: "$userDoc.uniqueId",
          userRoomName: { $ifNull: ["$userDoc.roomName", ""] },
          userRoomImage: { $ifNull: ["$userDoc.roomImage", ""] },
        },
      },
      {
        $project: {
          _id: 1,
          userId: 1,
          uniqueId: 1,
          roomNumber: 1,
          roomName: 1,
          roomImage: 1,
          userRoomName: 1,
          userRoomImage: 1,
          name: 1,
          country: 1,
          profileImage: 1,
          diamond: 1,
          coverImage: 1,
          token: 1,
          channel: 1,
          coin: 1,
          dob: 1,
          agoraUID: 1,
          isFake: 1,
          isAudioLive: 1,
          isMultiLive: 1,
          isVideoRoom: 1,
          isPermanentAdminRoom: 1,
          permanentRoomIndex: 1,
          isFamilyRoom: 1,
          familyId: 1,
          familyRoomAccess: 1,
          roomEnterPermission: 1,
          liveStreamingId: 1,
          view: 1,
          theme: 1,
          roomSkin: 1,
          roomTitle: 1,
          roomTopic: 1,
          mode: 1,
          announcement: 1,
          micCount: 1,
          seats: 1,
          video: 1,
          isAdmin: 1,
          isHostOffline: 1,
          adminId: 1,
          adminName: 1,
          adminImage: 1,
          admins: 1,
          isOfficialRoom: 1,
          roomLevel: 1,
          level: { $ifNull: ["$userDoc.level", 1] },
          createdAt: 1,
          friends: {
            $cond: [{ $eq: [{ $size: "$friends" }, 2] }, "Friends", "Follow"],
          },
          totalUser: { $size: "$totalUser" },
        },
      },
    ]);

    // ONLY return real active live streams, never fake generated users
    const realLiveUsers = (user || [])
      .filter((u) => !u.isFake)
      .map((u) => {
        const hostNameLower = (u.name || "").toString().trim().toLowerCase();
        const rawRn = (u.roomName && u.roomName.toString().trim()) || "";
        const rawRt = (u.roomTitle && u.roomTitle.toString().trim()) || "";
        const rawUrn = (u.userRoomName && u.userRoomName.toString().trim()) || "";
        const pickCustom = (val) => (val && val.toLowerCase() !== hostNameLower ? val : "");
        const resolvedName =
          pickCustom(rawRn) ||
          pickCustom(rawRt) ||
          pickCustom(rawUrn) ||
          rawRn ||
          "Party Room";
        const resolvedRoomImage =
          (u.roomImage && u.roomImage.toString().trim()) ||
          (u.userRoomImage && u.userRoomImage.toString().trim()) ||
          (u.coverImage && u.coverImage.toString().trim()) ||
          (u.profileImage && u.profileImage.toString().trim()) ||
          "";
        return {
          ...u,
          roomNumber: u.roomNumber || deriveNumericRoomNumber(u.liveStreamingId || u._id),
          roomName: resolvedName,
          roomTitle: resolvedName,
          roomImage: resolvedRoomImage,
        };
      });

    return res.status(200).json({
      status: true,
      message: "Success",
      user: realLiveUsers,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.afterLiveHistory = async (req, res) => {
  try {
    if (!req.query.liveStreamingId || !mongoose.Types.ObjectId.isValid(req.query.liveStreamingId)) {
      return res.status(400).json({ status: false, message: "Invalid Detail...!" });
    }

    const liveStreaming = await LiveStreamingHistory.findById(req.query.liveStreamingId);

    return res.status(200).json({
      status: true,
      message: "Success!!",
      liveStreaming,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

// get Live Monitoring for Admin
exports.getLiveMonitoring = async (req, res) => {
  try {
    const liveUsers = await LiveUser.find()
      .populate("userId", "name profileImage username")
      .sort({ createdAt: -1 });

    if (!liveUsers) {
      return res.status(200).json({ status: true, message: "No Live User Found !", liveMonitoring: [] });
    }

    const liveMonitoring = liveUsers.map((live) => {
      const activeAudience = (live.view || []).filter((v) => v.isAdd === true);
      return {
        _id: live._id,
        hostId: live.userId ? live.userId._id : null,
        hostName: live.userId ? live.userId.name : "Unknown",
        hostImage: live.userId ? live.userId.profileImage : "",
        hostUsername: live.userId ? live.userId.username : "",
        type: live.isAudioLive ? "Audio Board" : live.isMultiLive ? "Multi-Guest" : "Standard",
        audienceCount: activeAudience.length,
        audience: activeAudience,
        seats: live.seats,
        startTime: live.createdAt,
        channel: live.channel,
      };
    });

    return res.status(200).json({
      status: true,
      message: "Live Monitoring Data Retrived Successfully !",
      liveMonitoring,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.closeLive = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const liveUserMongoId = req.query.liveUserMongoId || req.body.liveUserMongoId;
    const liveStreamingId = req.query.liveStreamingId || req.body.liveStreamingId;
    const userId = req.query.userId || req.body.userId;
    const callerId = req.user
      ? String(req.user._id)
      : (req.admin ? String(req.admin._id) : (req.query.callerId || req.body.callerId || userId));
    const isAdminClose =
      req.query.isAdminClose === "true" ||
      req.body.isAdminClose === true ||
      req.body.closedByAdmin === true;
    const forceEndRoom =
      req.query.forceEnd === "true" ||
      req.body.forceEnd === true ||
      req.body.closedByAdmin === true ||
      req.query.closedByAdmin === "true";

    let liveUser;
    if (liveUserMongoId && mongoose.Types.ObjectId.isValid(liveUserMongoId)) {
      liveUser = await LiveUser.findById(liveUserMongoId);
    }
    if (!liveUser && liveStreamingId && mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      liveUser = await LiveUser.findOne({
        $or: [
          { liveStreamingId: new mongoose.Types.ObjectId(liveStreamingId) },
          { _id: new mongoose.Types.ObjectId(liveStreamingId) },
        ],
      });
    }
    if (!liveUser && userId && mongoose.Types.ObjectId.isValid(userId)) {
      liveUser = await LiveUser.findOne({ userId: new mongoose.Types.ObjectId(userId) });
    }

    if (liveUser) {
      const hostIdStr = liveUser.userId ? liveUser.userId.toString() : "";
      const callerStr = callerId ? callerId.toString() : "";
      const isGlobalAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
      const isHost = Boolean(hostIdStr && callerStr && hostIdStr === callerStr);
      const isAppAdminForce = Boolean(isGlobalAdmin && (forceEndRoom || isAdminClose));
      const activeAdmins = getActiveNonHostAdminsInRoom(liveUser, global.io, callerStr);

      if (liveUser.isPermanentAdminRoom === true || liveUser.isFamilyRoom === true) {
        if (callerStr && Array.isArray(liveUser.view)) {
          for (const v of liveUser.view) {
            if (v && v.userId && v.userId.toString() === callerStr) {
              v.isAdd = false;
            }
          }
          liveUser.markModified("view");
        }
        if (callerStr && Array.isArray(liveUser.seats)) {
          for (let i = 0; i < liveUser.seats.length; i++) {
            const s = liveUser.seats[i];
            if (s && s.userId && s.userId.toString() === callerStr) {
              liveUser.seats[i] = {
                ...(s.toObject ? s.toObject() : s),
                userId: null,
                uniqueId: null,
                agoraUID: null,
                agoraUid: null,
                name: null,
                profileImage: null,
                image: null,
                currentFrame: "",
                frame: "",
                vipLevel: 0,
                isMuted: false,
                isMute: false,
                isVideoMuted: false,
                seatIndex: i,
              };
            }
          }
          liveUser.markModified("seats");
        }
        liveUser.isHostOffline = true;
        await liveUser.save();
        if (global.io) {
          const activeViews = getActiveViews(liveUser);
          for (const key of getRoomKeys(liveUser, liveStreamingId)) {
            global.io.in(key).emit("view", activeViews);
            global.io.in(key).emit("seatUpdate", liveUser.seats);
          }
        }
        return res.status(200).json({
          status: true,
          roomActive: true,
          isPermanentAdminRoom: liveUser.isPermanentAdminRoom === true,
          isFamilyRoom: liveUser.isFamilyRoom === true,
          message: "Exited continuous room; room remains live.",
        });
      }

      if (!isAppAdminForce && isHost && activeAdmins.length > 0) {
        console.log(`[closeLive] Host ${hostIdStr} left room ${liveUser._id}; keeping live under admins:`, activeAdmins);
        await markHostOfflineKeepRoom(liveUser, {
          activeAdmins,
          io: global.io,
          extraRoomId: liveStreamingId,
        });
        return res.status(200).json({
          status: true,
          message: "Host left; room remains active under Admin supervision.",
          isHostOffline: true,
          roomActive: true,
          activeAdmins,
        });
      }

      if (!isAppAdminForce && !isHost) {
        // Non-host caller leaving: remove from view, only end room if host is offline & zero admins remain
        if (callerStr && Array.isArray(liveUser.view)) {
          for (const v of liveUser.view) {
            if (v && v.userId && v.userId.toString() === callerStr) {
              v.isAdd = false;
            }
          }
          liveUser.markModified("view");
        }
        const remainingAdmins = getActiveNonHostAdminsInRoom(liveUser, global.io, callerStr);
        if (!liveUser.isHostOffline || remainingAdmins.length > 0) {
          await liveUser.save();
          if (global.io) {
            const activeViews = getActiveViews(liveUser);
            for (const key of getRoomKeys(liveUser, liveStreamingId)) {
              global.io.in(key).emit("view", activeViews);
            }
          }
          return res.status(200).json({
            status: true,
            message: "Viewer/Admin left; room remains active.",
            roomActive: true,
            activeAdmins: remainingAdmins,
          });
        }
      }

      if (!isAppAdminForce && req.query.isOfflineCheck === "true") {
        await markHostOfflineKeepRoom(liveUser, {
          activeAdmins,
          io: global.io,
          extraRoomId: liveStreamingId,
        });
        return res.status(200).json({
          status: true,
          message: "Room remains active.",
          isHostOffline: true,
          roomActive: true,
        });
      }

      console.log(`[closeLive] Closing & deleting LiveUser ${liveUser._id} (activeAdmins: ${activeAdmins.length}, force: ${isAppAdminForce})`);
      await closeAndDeleteRoom(liveUser, {
        io: global.io,
        extraRoomId: liveStreamingId,
        message: "The live room has ended.",
      });

      return res.status(200).json({
        status: true,
        message: "Live Session Closed Successfully",
      });
    } else {
      const isGlobalAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
      const callerStr = req.user ? String(req.user._id) : "";
      if (isGlobalAdmin || (userId && callerStr && String(userId) === callerStr)) {
        if (userId && mongoose.Types.ObjectId.isValid(userId)) {
          await LiveUser.deleteMany({
            userId: new mongoose.Types.ObjectId(userId),
            isPermanentAdminRoom: { $ne: true },
            isFamilyRoom: { $ne: true },
          });
          await User.findByIdAndUpdate(userId, { isLive: false, isBusy: false });
        }
      }
      if (isGlobalAdmin && liveStreamingId && mongoose.Types.ObjectId.isValid(liveStreamingId)) {
        await LiveUser.deleteMany({
          isPermanentAdminRoom: { $ne: true },
          isFamilyRoom: { $ne: true },
          $or: [
            { liveStreamingId: new mongoose.Types.ObjectId(liveStreamingId) },
            { _id: new mongoose.Types.ObjectId(liveStreamingId) },
          ],
        });
      }
    }

    // Broadcast roomEnded and roomClosedGlobally
    const targetRoom = liveStreamingId || liveUserMongoId;
    if (global.io && targetRoom) {
      console.log(`[Socket] Broadcasting roomEnded to room ${targetRoom}`);
      global.io.in(targetRoom.toString()).emit("roomEnded", {
        liveStreamingId: targetRoom.toString(),
        message: "The live room has ended.",
      });
      global.io.emit("roomClosedGlobally", {
        liveStreamingId: targetRoom.toString(),
      });
    }

    return res.status(200).json({
      status: true,
      message: "Live Session Closed Successfully",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Host / Admin] Assign or remove room admin
exports.assignRoomAdmin = async (req, res) => {
  try {
    const { liveStreamingId, hostId, targetUserId, action } = req.body;
    if (!liveStreamingId || !targetUserId) {
      return res.status(200).json({ status: false, message: "Missing liveStreamingId or targetUserId" });
    }

    let liveUser = await LiveUser.findOne({
      $or: [
        { liveStreamingId: mongoose.Types.ObjectId.isValid(liveStreamingId) ? new mongoose.Types.ObjectId(liveStreamingId) : null },
        { _id: mongoose.Types.ObjectId.isValid(liveStreamingId) ? new mongoose.Types.ObjectId(liveStreamingId) : null },
      ].filter(Boolean),
    });

    if (!liveUser) {
      return res.status(200).json({ status: false, message: "Live room not found" });
    }

    if (!Array.isArray(liveUser.admins)) {
      liveUser.admins = [liveUser.userId.toString()];
    }

    const targetStr = targetUserId.toString();
    const hostStr = req.user ? String(req.user._id) : (hostId || "").toString();

    // Room Owner, Primary Owner, Co-Admin, OR any Global App Admin can assign or remove Room Admins
    const { isOwnerUser, isCoAdminUser } = require("../appAdmin/roleAccess.helper");
    let isAuthorized = Boolean(req.admin || (liveUser.userId && hostStr === liveUser.userId.toString()));
    if (!isAuthorized && mongoose.Types.ObjectId.isValid(hostStr)) {
      const actor = await User.findById(hostStr).select("email uniqueId isAppAdmin isAdmin").lean();
      if (actor && (actor.isAppAdmin || actor.isAdmin || isOwnerUser(actor) || isCoAdminUser(actor))) {
        isAuthorized = true;
      }
    }
    if (!isAuthorized) {
      return res.status(403).json({ status: false, message: "Only the Room Owner or Admin can assign or remove room admins." });
    }

    const hostOwnerUser = await User.findById(liveUser.userId).select("vipLevel isVip");
    const hostVipLevel = effectiveVipLevel(hostOwnerUser);
    const maxAdmins = liveUser.isPermanentAdminRoom ? 50 : getMaxRoomAdminsForVip(hostVipLevel);

    if (action === "add" || action === "assign") {
      if (
        (!liveUser.userId || targetStr !== liveUser.userId.toString()) &&
        !liveUser.admins.map((a) => a.toString()).includes(targetStr)
      ) {
        const currentNonHostCount = liveUser.admins.filter((a) => !liveUser.userId || a.toString() !== liveUser.userId.toString()).length;
        if (currentNonHostCount >= maxAdmins) {
          return res.status(200).json({
            status: false,
            message: `Admin limit reached (${currentNonHostCount}/${maxAdmins}). Upgrade VIP (+2 per level up to 25) to unlock more admin slots!`,
            maxAdmins,
          });
        }
        liveUser.admins.push(targetStr);
      }
    } else if (action === "remove" || action === "revoke") {
      // Cannot remove the host from admin
      if (!liveUser.userId || targetStr !== liveUser.userId.toString()) {
        liveUser.admins = liveUser.admins.filter((a) => a.toString() !== targetStr);
      }
    }

    liveUser.markModified("admins");
    await liveUser.save();

    // Broadcast update to room across all room keys via socket AND notify target user directly
    const targetRoom = liveStreamingId.toString();
    if (global.io) {
      const roomKeys = getRoomKeys(liveUser, targetRoom);
      for (const rk of roomKeys) {
        global.io.in(rk).emit("roomAdminsUpdated", {
          liveStreamingId: targetRoom,
          mongoId: liveUser._id.toString(),
          admins: liveUser.admins,
          targetUserId: targetStr,
          action: action,
        });
      }
      global.io.to(targetStr).emit("roomAdminRoleUpdated", {
        liveStreamingId: liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : targetRoom,
        mongoId: liveUser._id.toString(),
        roomName: liveUser.roomName || liveUser.roomTitle || "Party Room",
        action,
        isAdmin: action === "add" || action === "assign",
      });
    }

    return res.status(200).json({
      status: true,
      message: action === "add" || action === "assign" ? "User assigned as room admin successfully" : "User removed from room admins",
      admins: liveUser.admins,
    });
  } catch (error) {
    console.error("Error in assignRoomAdmin:", error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// Get all live rooms where the user is assigned as Room Admin or is Owner
exports.getMyAdminRooms = async (req, res) => {
  try {
    const rawUserId = (req.query.userId || req.query.hostId || "").toString().trim();
    if (!rawUserId || !mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(200).json({ status: false, message: "Valid userId is required", rooms: [] });
    }
    const uidOid = new mongoose.Types.ObjectId(rawUserId);
    const uidStr = uidOid.toString();

    const rooms = await LiveUser.find({
      $or: [
        { userId: uidOid },
        { adminId: uidOid },
        { admins: uidStr },
        { admins: uidOid },
      ],
    })
      .populate("userId", "name uniqueId profileImage roomName roomImage vipLevel")
      .sort({ isPermanentAdminRoom: 1, createdAt: -1 })
      .lean();

    const formatted = (rooms || []).map((r) => {
      const hostObj = r.userId && typeof r.userId === "object" ? r.userId : {};
      const hostIdStr = hostObj._id ? hostObj._id.toString() : (r.userId ? r.userId.toString() : "");
      const isOwner = hostIdStr === uidStr;
      const hostNameLower = (hostObj.name || r.name || "").toString().trim().toLowerCase();
      const rawRn = (r.roomName || "").toString().trim();
      const rawRt = (r.roomTitle || "").toString().trim();
      const resolvedRoomName =
        (rawRn && rawRn.toLowerCase() !== hostNameLower ? rawRn : "") ||
        (rawRt && rawRt.toLowerCase() !== hostNameLower ? rawRt : "") ||
        rawRn ||
        "Party Room";
      const occupiedSeatsCount = Array.isArray(r.seats) ? r.seats.filter((s) => s && s.userId).length : 0;
      const activeViewersCount = getActiveViews(r).length;

      return {
        ...r,
        userId: hostIdStr,
        name: hostObj.name || r.name || "Host",
        profileImage: hostObj.profileImage || r.profileImage || "",
        roomName: resolvedRoomName,
        roomTitle: resolvedRoomName,
        roomNumber: r.roomNumber || deriveNumericRoomNumber(r.liveStreamingId || r._id),
        roomImage: (r.roomImage || hostObj.roomImage || r.coverImage || "").toString(),
        myRole: isOwner ? "Owner" : "Room Admin",
        isOfficialRoom: r.isPermanentAdminRoom === true,
        occupiedSeatsCount,
        activeViewersCount,
      };
    });

    return res.status(200).json({
      status: true,
      message: "Success",
      total: formatted.length,
      rooms: formatted,
    });
  } catch (error) {
    console.error("Error in getMyAdminRooms:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error", rooms: [] });
  }
};

// Get room admins assigned by the host
exports.getRoomAdmins = async (req, res) => {
  try {
    const { hostId, userId } = req.query;
    const targetHostId = hostId || userId;
    if (!targetHostId || !mongoose.Types.ObjectId.isValid(targetHostId)) {
      return res.status(400).json({ status: false, message: "Valid Host ID or User ID is required" });
    }

    let liveUsers = await LiveUser.find({
      userId: targetHostId,
    });

    let adminIdSet = new Set();
    liveUsers.forEach((r) => {
      if (Array.isArray(r.admins)) {
        r.admins.forEach((a) => {
          if (a && a.toString() !== targetHostId.toString()) {
            adminIdSet.add(a.toString());
          }
        });
      }
    });

    const adminIds = Array.from(adminIdSet).filter((id) => mongoose.Types.ObjectId.isValid(id));
    if (adminIds.length === 0) {
      return res.status(200).json({ status: true, admins: [] });
    }

    const adminUsers = await User.find({
      _id: { $in: adminIds },
    }).select("_id name idName uniqueId profileImage isLive");

    return res.status(200).json({
      status: true,
      message: "Success",
      admins: adminUsers.map((u) => ({
        _id: u._id,
        userId: u._id,
        name: u.name || u.idName || "Room Admin",
        uniqueId: u.uniqueId || u._id.toString().substring(0, 8),
        image: u.profileImage || "",
        profileImage: u.profileImage || "",
        role: "Room Admin",
      })),
    });
  } catch (error) {
    console.error("Error in getRoomAdmins:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal server error" });
  }
};

// [Admin] Update room details (name, announcement/topic, cover/skin/DP)
exports.adminUpdateRoomDetails = async (req, res) => {
  try {
    const {
      liveStreamingId,
      liveUserMongoId,
      roomTitle,
      roomName,
      roomSkin,
      theme,
      roomTopic,
      coverImage,
      roomImage,
      profileImage,
      announcement,
      roomPresentation,
    } = req.body;
    let query;
    if (liveUserMongoId && mongoose.Types.ObjectId.isValid(liveUserMongoId)) {
      query = { _id: new mongoose.Types.ObjectId(liveUserMongoId) };
    } else if (liveStreamingId && mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      query = {
        $or: [
          { liveStreamingId: new mongoose.Types.ObjectId(liveStreamingId) },
          { _id: new mongoose.Types.ObjectId(liveStreamingId) },
        ],
      };
    } else {
      return res.status(200).json({ status: false, message: "Invalid Room ID" });
    }

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) {
      return res.status(200).json({ status: false, message: "Room not found!" });
    }

    const userUpdate = {};
    const requestedName = roomName !== undefined ? roomName : roomTitle;
    if (requestedName && requestedName.toString().trim().length > 0) {
      const trimmedTitle = requestedName.toString().trim();
      liveUser.roomTitle = trimmedTitle;
      liveUser.roomName = trimmedTitle;
      if (liveUser.isPermanentAdminRoom) {
        liveUser.name = trimmedTitle;
        userUpdate.name = trimmedTitle;
      }
      if (!liveUser.isFamilyRoom) {
        userUpdate.roomName = trimmedTitle;
      }
    }
    const requestedImage = roomImage !== undefined ? roomImage : (coverImage !== undefined ? coverImage : profileImage);
    if (requestedImage !== undefined) {
      liveUser.roomImage = requestedImage;
      if (coverImage !== undefined || liveUser.isPermanentAdminRoom) {
        liveUser.coverImage = requestedImage;
      }
      if (profileImage !== undefined || liveUser.isPermanentAdminRoom) {
        liveUser.profileImage = requestedImage;
        liveUser.adminImage = requestedImage;
      }
      if (!liveUser.isFamilyRoom) {
        userUpdate.roomImage = requestedImage;
        if (liveUser.isPermanentAdminRoom) {
          userUpdate.profileImage = requestedImage;
        }
      }
    }
    if (roomSkin) {
      liveUser.roomSkin = roomSkin;
      userUpdate.roomSkin = roomSkin;
    }
    if (theme) {
      liveUser.theme = theme;
    } else if (roomSkin) {
      liveUser.theme = roomSkin;
    }
    if (roomTopic) {
      liveUser.roomTopic = roomTopic;
      userUpdate.roomTopic = roomTopic;
    }
    if (announcement !== undefined) {
      liveUser.announcement = announcement;
      userUpdate.roomAnnouncement = announcement;
    }
    if (roomPresentation !== undefined) {
      liveUser.roomPresentation = roomPresentation.toString().trim();
      userUpdate.roomPresentation = liveUser.roomPresentation;
    }
    if (Object.keys(userUpdate).length > 0 && liveUser.userId && !liveUser.isFamilyRoom) {
      await User.findByIdAndUpdate(liveUser.userId, userUpdate);
    }
    await liveUser.save();

    const targetRoom = liveStreamingId || liveUser.liveStreamingId?.toString() || liveUser._id.toString();
    if (global.io) {
      const detailsPayload = {
        liveStreamingId: targetRoom.toString(),
        roomTitle: liveUser.roomTitle,
        roomName: liveUser.roomName,
        roomSkin: liveUser.roomSkin,
        roomTopic: liveUser.roomTopic,
        coverImage: liveUser.coverImage,
        roomImage: liveUser.roomImage,
      };
      for (const rk of getRoomKeys(liveUser, targetRoom)) {
        global.io.in(rk).emit("roomDetailsUpdated", detailsPayload);
        global.io.in(rk).emit("roomProfileUpdate", {
          liveRoom: rk,
          roomName: liveUser.roomName,
          roomTitle: liveUser.roomTitle,
          roomImage: liveUser.roomImage,
        });
      }
    }

    return res.status(200).json({
      status: true,
      message: "Room details updated by Admin successfully!",
      liveUser,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

// [Admin] Explicitly close room
exports.adminCloseRoom = async (req, res) => {
  req.body.isAdminClose = true;
  return exports.closeLive(req, res);
};

exports.claimReward = async (req, res) => {
  try {
    if (!req.query.liveUserMongoId || !mongoose.Types.ObjectId.isValid(req.query.liveUserMongoId)) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }

    const liveUser = await LiveUser.findById(req.query.liveUserMongoId).populate("userId");
    if (!liveUser) {
      return res.status(404).json({ status: false, message: "Live user doc not found." });
    }

    const hostId = liveUser.userId && liveUser.userId._id ? liveUser.userId._id : liveUser.userId;
    if (req.user && !req.admin && hostId && String(hostId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: only the room host can claim this reward." });
    }

    if (liveUser.isRewardClaimed) {
      return res.status(200).json({ status: false, message: "Already claimed for this session." });
    }

    // Check duration: 1 hour = 3600000 ms
    const duration = Date.now() - new Date(liveUser.createdAt).getTime();
    if (duration < 3600000) {
      const minutesRemaining = Math.ceil((3600000 - duration) / 60000);
      return res.status(200).json({ 
        status: false, 
        message: `Streaming time not enough. ${minutesRemaining} minutes remaining.` 
      });
    }

    // Atomic claim prevents concurrent TOCTOU double-claims
    const claimed = await LiveUser.findOneAndUpdate(
      { _id: liveUser._id, isRewardClaimed: { $ne: true } },
      { $set: { isRewardClaimed: true } },
      { new: true }
    );
    if (!claimed) {
      return res.status(200).json({ status: false, message: "Already claimed for this session." });
    }

    const updatedUser = await User.findByIdAndUpdate(
      hostId,
      { $inc: { coin: 30 } },
      { new: true }
    );
    if (!updatedUser) {
      await LiveUser.findByIdAndUpdate(liveUser._id, { $set: { isRewardClaimed: false } }).catch(() => {});
      return res.status(404).json({ status: false, message: "Host user account not found." });
    }

    return res.status(200).json({
      status: true,
      message: "30 Stars claimed successfully!",
      reward: 30,
      totalCoins: updatedUser.coin
    });

  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};

exports.updateRoomSettings = async (req, res) => {
  try {
    const liveStreamingId = req.query.liveStreamingId || req.body.liveStreamingId;
    const {
      userId,
      isLocked,
      lockPassword,
      lockDiamondFee,
      entryDiamondFee,
      announcement,
      roomPresentation,
      theme,
      roomSkin,
      roomTitle,
      roomTopic,
      micCount,
      mode,
      micPermission,
      roomEnterPermission,
    } = req.body;

    if (!liveStreamingId) {
      return res.status(200).json({ status: false, message: "liveStreamingId is required!" });
    }

    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }] }
      : { liveStreamingId: liveStreamingId };

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) {
      return res.status(200).json({ status: false, message: "Live streaming not found!" });
    }

    const hostUser = liveUser.userId ? await User.findById(liveUser.userId) : null;
    const hostVipLevel = effectiveVipLevel(hostUser);
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const actorId = req.user ? String(req.user._id) : (req.admin ? String(req.admin._id) : "");
    const actorUser = req.user || null;
    const isAppAdmin = Boolean(req.admin || (actorUser && (actorUser.isAppAdmin || actorUser.isAdmin)));
    const isHostUser = Boolean(actorId && liveUser.userId && liveUser.userId.toString() === actorId);
    const isRoomAdmin = Boolean(actorId && Array.isArray(liveUser.admins) && liveUser.admins.map((a) => a.toString()).includes(actorId));

    let isFamilyMemberActor = false;
    let familyDoc = null;
    if (liveUser.isFamilyRoom && liveUser.familyId) {
      familyDoc = await Family.findById(liveUser.familyId);
      if (familyDoc && actorId) {
        isFamilyMemberActor =
          (familyDoc.ownerId && familyDoc.ownerId.toString() === actorId) ||
          (Array.isArray(familyDoc.members) &&
            familyDoc.members.some((m) => m.userId && m.userId.toString() === actorId));
      }
    }

    const isAdminRoomPrivileged = Boolean(liveUser.isPermanentAdminRoom && (isAppAdmin || isRoomAdmin));
    const onlyToggleFamilyAccess =
      req.body.familyRoomAccess !== undefined ||
      (roomEnterPermission !== undefined &&
        liveUser.isFamilyRoom &&
        ["family only", "any users", "everyone"].includes(roomEnterPermission.toString().trim().toLowerCase()));

    // Mode switching (PK, Music, Video Room) is restricted to Host / Room Admin / App Admin
    if (mode !== undefined && !isHostUser && !isRoomAdmin && !isAppAdmin) {
      return res.status(200).json({ status: false, message: "Only Host or Room Admins can switch PK, Music, or Video Room mode!" });
    }
    // Family members can toggle Family Room access ("Family Only" vs "Any Users")
    if (!isHostUser && !isRoomAdmin && !isAppAdmin && !(isFamilyMemberActor && onlyToggleFamilyAccess)) {
      return res.status(200).json({ status: false, message: "Only the room host or admin can customize room settings!" });
    }

    const userUpdate = {};
    const requestedName =
      req.body.roomName !== undefined
        ? req.body.roomName
        : req.body.roomTitle !== undefined
        ? req.body.roomTitle
        : undefined;
    if (requestedName !== undefined && requestedName.toString().trim().length > 0) {
      const trimmedRoomName = requestedName.toString().trim();
      liveUser.roomName = trimmedRoomName;
      liveUser.roomTitle = trimmedRoomName;
      if (liveUser.isPermanentAdminRoom) {
        liveUser.name = trimmedRoomName;
        userUpdate.name = trimmedRoomName;
      }
      userUpdate.roomName = trimmedRoomName;
    }
    const requestedRoomImage =
      req.body.roomImage !== undefined
        ? req.body.roomImage
        : req.body.coverImage !== undefined
        ? req.body.coverImage
        : req.body.profileImage !== undefined
        ? req.body.profileImage
        : undefined;
    if (requestedRoomImage !== undefined) {
      liveUser.roomImage = requestedRoomImage;
      userUpdate.roomImage = requestedRoomImage;
      if (req.body.coverImage !== undefined || liveUser.isPermanentAdminRoom) {
        liveUser.coverImage = requestedRoomImage;
      }
      if (req.body.profileImage !== undefined || liveUser.isPermanentAdminRoom) {
        liveUser.profileImage = requestedRoomImage;
        liveUser.adminImage = requestedRoomImage;
        userUpdate.profileImage = requestedRoomImage;
      }
    }
    if (req.body.roomFrame !== undefined) {
      liveUser.roomFrame = req.body.roomFrame;
      userUpdate.roomFrame = req.body.roomFrame;
    }

    // Room Lock with Diamond Fee / VIP 6+ 1-Week Free Lock / VIP 10+ Always Free
    if (isLocked !== undefined) {
      const wantLock = isLocked === true || isLocked === "true";
      if (wantLock && !liveUser.isLocked) {
        const feeToLock = Math.max(0, Number(lockDiamondFee ?? 50) || 50);
        const now = new Date();
        const hasFreeLockPass =
          isAdminRoomPrivileged ||
          isAppAdmin ||
          hostVipLevel >= 10 ||
          (hostVipLevel >= 6 && hostUser && hostUser.roomFreeLockExpiry && hostUser.roomFreeLockExpiry > now);

        if (hostVipLevel >= 6 && hostVipLevel < 10 && hostUser && (!hostUser.roomFreeLockExpiry || hostUser.roomFreeLockExpiry <= now)) {
          // Grant automatic 1-week free lock perk for VIP 6-9
          userUpdate.roomFreeLockExpiry = new Date(Date.now() + 7 * 24 * 60 * 60 * 1000);
        } else if (!hasFreeLockPass && hostUser) {
          const updatedHost = await User.findOneAndUpdate(
            { _id: hostUser._id, diamond: { $gte: feeToLock } },
            { $inc: { diamond: -feeToLock } },
            { new: true }
          );
          if (!updatedHost) {
            return res.status(200).json({
              status: false,
              needsDiamonds: true,
              message: `Locking the room requires ${feeToLock} Diamonds (or reach VIP 6 for free 1-week lock)!`,
            });
          }
          hostUser.diamond = updatedHost.diamond;
          liveUser.lockDiamondFee = feeToLock;
        }
      }
      liveUser.isLocked = wantLock;
    }
    if (lockPassword !== undefined) {
      liveUser.lockPassword = lockPassword.toString().trim();
    }
    if (entryDiamondFee !== undefined) {
      liveUser.entryDiamondFee = Math.max(0, Number(entryDiamondFee) || 0);
    }

    if (announcement !== undefined) {
      liveUser.announcement = announcement;
      userUpdate.roomAnnouncement = announcement;
    }
    if (roomPresentation !== undefined) {
      liveUser.roomPresentation = roomPresentation.toString().trim();
      userUpdate.roomPresentation = liveUser.roomPresentation;
    }
    if (theme !== undefined) liveUser.theme = theme;
    if (roomSkin !== undefined) {
      liveUser.roomSkin = roomSkin;
      userUpdate.roomSkin = roomSkin;
    }
    if (roomTopic !== undefined) {
      liveUser.roomTopic = roomTopic;
      userUpdate.roomTopic = roomTopic;
    }
    const roomLevel = Math.max(1, Number(liveUser.roomLevel) || 1);

    if (mode !== undefined) {
      liveUser.mode = mode.toString().trim() || "chat";
      if (liveUser.mode === "videoRoom" && Number(liveUser.entryDiamondFee || 0) === 0) {
        liveUser.entryDiamondFee = 1;
      }
    }

    if (micPermission !== undefined) {
      const matchedMic = matchPermissionKey(MIC_PERMISSIONS, micPermission) || micPermission;
      liveUser.micPermission = matchedMic;
      userUpdate.micPermission = matchedMic;
    }

    let familyRoomAccessChanged = false;
    if (req.body.familyRoomAccess !== undefined || (liveUser.isFamilyRoom && roomEnterPermission !== undefined)) {
      const rawFamAccess = (req.body.familyRoomAccess ?? roomEnterPermission ?? "Family Only").toString().trim().toLowerCase();
      if (rawFamAccess === "any users" || rawFamAccess === "everyone") {
        liveUser.familyRoomAccess = "Any Users";
        liveUser.roomEnterPermission = "Any Users";
        familyRoomAccessChanged = true;
        if (familyDoc) {
          familyDoc.roomAccessMode = "Any Users";
          await familyDoc.save();
        }
      } else if (rawFamAccess === "family only") {
        liveUser.familyRoomAccess = "Family Only";
        liveUser.roomEnterPermission = "Family Only";
        familyRoomAccessChanged = true;
        if (familyDoc) {
          familyDoc.roomAccessMode = "Family Only";
          await familyDoc.save();
        }
      }
    } else if (roomEnterPermission !== undefined) {
      const checkPerm = (isAdminRoomPrivileged || isAppAdmin)
        ? { allowed: true, key: roomEnterPermission }
        : canUseEnterPermission(roomEnterPermission, hostVipLevel);
      if (!checkPerm.allowed) {
        return res.status(200).json({
          status: false,
          requiresVip: true,
          message: checkPerm.message,
        });
      }
      liveUser.roomEnterPermission = checkPerm.key;
      userUpdate.roomEnterPermission = checkPerm.key;
    }

    if (micCount !== undefined) {
      const parsedMic = Math.floor(Number(micCount));
      const hasPremium = (isAdminRoomPrivileged || isAppAdmin) ? true : await hasActiveRoomPremium(liveUser.userId);
      const maxAllowed = (isAdminRoomPrivileged || isAppAdmin)
        ? MAX_SEATS_CAP
        : getMaxMicsForPolicy({ vipLevel: hostVipLevel, roomLevel, hasRoomPremium: hasPremium });
      if (!Number.isFinite(parsedMic) || parsedMic < 1 || parsedMic > MAX_SEATS_CAP) {
        return res.status(200).json({
          status: false,
          message: `Number of seats must be between 1 and ${MAX_SEATS_CAP}!`,
        });
      }
      if (parsedMic > maxAllowed && !isAdminRoomPrivileged && !isAppAdmin) {
        return res.status(200).json({
          status: false,
          needsRoomPremium: !hasPremium && parsedMic <= 25,
          maxAllowedMics: maxAllowed,
          message: `${parsedMic} seats require Room Premium (50💎/day, 300💎/wk, 700💎/mo) or higher VIP! (Current max: ${maxAllowed})`,
        });
      }
      liveUser.micCount = parsedMic;
      userUpdate.roomMicCount = parsedMic;
      liveUser.seats = resizeSeatsArray(liveUser.seats, parsedMic);
      liveUser.markModified("seats");

      const liveSocket = global.io;
      if (liveSocket) {
        for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
          liveSocket.in(rk).emit("seatUpdate", liveUser.seats);
        }
      }
    }

    if (Object.keys(userUpdate).length > 0 && liveUser.userId && !liveUser.isFamilyRoom) {
      await User.findByIdAndUpdate(liveUser.userId, userUpdate);
    }

    await liveUser.save();

    const liveSocket = global.io;
    if (liveSocket) {
      const settingsPayload = {
        theme: liveUser.theme,
        roomSkin: liveUser.roomSkin,
        mode: liveUser.mode,
        announcement: liveUser.announcement,
        roomPresentation: liveUser.roomPresentation || "",
        isLocked: liveUser.isLocked,
        entryDiamondFee: liveUser.entryDiamondFee || 0,
        roomTitle: liveUser.roomTitle,
        roomTopic: liveUser.roomTopic,
        micCount: liveUser.micCount,
        micPermission: liveUser.micPermission,
        roomEnterPermission: liveUser.roomEnterPermission,
        roomName: liveUser.roomName,
        roomImage: liveUser.roomImage,
        roomFrame: liveUser.roomFrame || "",
        roomLevel: liveUser.roomLevel,
        isPermanentAdminRoom: liveUser.isPermanentAdminRoom === true,
        isFamilyRoom: liveUser.isFamilyRoom === true,
        familyId: liveUser.familyId ? liveUser.familyId.toString() : null,
        familyRoomAccess: liveUser.familyRoomAccess || "Family Only",
      };
      const profilePayload = {
        liveRoom: liveStreamingId.toString(),
        roomName: liveUser.roomName,
        roomImage: liveUser.roomImage,
        roomFrame: liveUser.roomFrame || "",
        roomTitle: liveUser.roomTitle,
      };
      for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
        liveSocket.in(rk).emit("roomSettingsUpdate", settingsPayload);
        if (familyRoomAccessChanged) {
          liveSocket.in(rk).emit("familyRoomAccessUpdated", {
            liveRoom: rk,
            liveStreamingId: String(liveUser.liveStreamingId || liveStreamingId),
            roomId: String(liveUser._id),
            familyId: liveUser.familyId ? liveUser.familyId.toString() : null,
            familyRoomAccess: liveUser.familyRoomAccess || "Family Only",
            roomEnterPermission: liveUser.roomEnterPermission,
          });
        }
        if (mode !== undefined) {
          liveSocket.in(rk).emit("roomModeChanged", {
            liveRoom: rk,
            mode: liveUser.mode,
            entryDiamondFee: liveUser.entryDiamondFee || 0,
          });
        }
        liveSocket.in(rk).emit("roomProfileUpdate", profilePayload);
      }
    }

    return res.status(200).json({
      status: true,
      message: "Room settings updated successfully!",
      liveUser,
    });
  } catch (error) {
    console.error("updateRoomSettings Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getLiveRoom = async (req, res) => {
  try {
    const liveStreamingId = (req.query.liveStreamingId || req.body.liveStreamingId || "").toString().trim();
    if (!liveStreamingId) {
      return res.status(200).json({ status: false, isLive: false, message: "Room ID is required" });
    }

    let query;
    if (mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      query = { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }, { userId: liveStreamingId }] };
    } else if (/^\d+$/.test(liveStreamingId)) {
      const numericId = Number(liveStreamingId);
      const matchedHost = await User.findOne({ uniqueId: numericId }).select("_id");
      const orClauses = [{ roomNumber: numericId }, { channel: liveStreamingId }];
      if (matchedHost) orClauses.push({ userId: matchedHost._id });
      query = { $or: orClauses };
    } else {
      query = { channel: liveStreamingId };
    }

    const liveUser = await LiveUser.findOne(query)
      .sort({ createdAt: -1 })
      .populate("userId");
    if (!liveUser) {
      return res.status(200).json({
        status: false,
        isLive: false,
        message: "This room has ended",
      });
    }

    const hostUser = liveUser.userId || {};
    const effectiveRoomNumber = liveUser.roomNumber || hostUser.roomNumber || deriveNumericRoomNumber(liveUser.liveStreamingId || liveUser._id);
    const hostNameLower = (hostUser.name || "").toString().trim().toLowerCase();
    const cleanRn = (val) => {
      const s = (val || "").toString().trim();
      return s && s.toLowerCase() !== hostNameLower ? s : "";
    };
    const effectiveTitle =
      cleanRn(liveUser.roomName) ||
      cleanRn(liveUser.roomTitle) ||
      cleanRn(hostUser.roomName) ||
      (liveUser.roomName || "").toString().trim() ||
      "Party Room";
    const resolvedRoomImg =
      (liveUser.roomImage && liveUser.roomImage.toString().trim()) ||
      (hostUser.roomImage && hostUser.roomImage.toString().trim()) ||
      "";

    // Gate Agora publisher token so unauthorized callers cannot obtain tokens for locked/paid/restricted rooms
    let canReceiveToken = false;
    const callerId = req.user ? String(req.user._id) : (req.admin ? String(req.admin._id) : "");
    const hostIdStr = hostUser._id ? hostUser._id.toString() : (liveUser.userId ? liveUser.userId.toString() : "");
    const adminList = Array.isArray(liveUser.admins) ? liveUser.admins.map((a) => a.toString()) : [];
    const isCallerAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)) || (callerId && adminList.includes(callerId)));
    const isCallerHost = Boolean(callerId && hostIdStr && callerId === hostIdStr);

    if (isCallerAdmin || isCallerHost) {
      canReceiveToken = true;
    } else if (callerId) {
      const isHardBlocked =
        (Array.isArray(liveUser.blockedUsers) && liveUser.blockedUsers.includes(callerId)) ||
        (hostIdStr && mongoose.Types.ObjectId.isValid(callerId) && mongoose.Types.ObjectId.isValid(hostIdStr)
          ? Boolean(await Block.exists({ from: hostIdStr, to: callerId }))
          : false);
      const isLocked = liveUser.isLocked === true;
      let passedLock = !isLocked;
      if (isLocked) {
        const suppliedPass = (req.query.password || "").toString().trim();
        const roomPass = (liveUser.lockPassword || "").toString().trim();
        const hasVerifiedMap =
          global.__verifiedRoomEntries &&
          getRoomKeys(liveUser, liveStreamingId).some((rk) => {
            const exp = global.__verifiedRoomEntries.get(`${rk}:${callerId}`);
            return exp && exp > Date.now();
          });
        passedLock = Boolean(hasVerifiedMap || (roomPass && suppliedPass === roomPass));
      }
      const requiredFee = Number(liveUser.entryDiamondFee || 0);
      const passedFee = requiredFee <= 0 || hasPaidEntry(liveUser._id.toString(), callerId);
      const perm = (liveUser.roomEnterPermission || "Everyone").toString().trim().toLowerCase();
      let passedPerm = perm === "everyone" || perm === "any users";
      if (!passedPerm && perm === "followers only" && mongoose.Types.ObjectId.isValid(hostIdStr) && mongoose.Types.ObjectId.isValid(callerId)) {
        passedPerm = Boolean(await Follow.exists({ from: callerId, to: hostIdStr }));
      } else if (!passedPerm && perm === "vip only") {
        passedPerm = Boolean(req.user && (req.user.isVip === true || Number(req.user.vipLevel || 0) > 0));
      } else if (!passedPerm && perm === "non-vip only") {
        passedPerm = Boolean(req.user && !(req.user.isVip === true || Number(req.user.vipLevel || 0) > 0));
      } else if (!passedPerm && perm === "girls only") {
        const g = (req.user?.gender || "").toString().trim().toLowerCase();
        passedPerm = g === "female" || g === "girl";
      } else if (!passedPerm && perm === "family only" && liveUser.isFamilyRoom && liveUser.familyId) {
        const fam = await Family.findById(liveUser.familyId).select("ownerId members").lean();
        passedPerm = Boolean(
          fam && (
            (fam.ownerId && fam.ownerId.toString() === callerId) ||
            (Array.isArray(fam.members) && fam.members.some((m) => m.userId && m.userId.toString() === callerId))
          )
        );
      }
      canReceiveToken = !isHardBlocked && passedLock && passedFee && passedPerm;
    }

    const liveUserPayload = {
      _id: liveUser._id,
      liveStreamingId: liveUser.liveStreamingId || liveUser._id,
      roomNumber: effectiveRoomNumber,
      channel: liveUser.channel,
      userId: hostUser._id ? hostUser._id.toString() : (liveUser.userId ? liveUser.userId.toString() : null),
      uniqueId: hostUser.uniqueId ? hostUser.uniqueId.toString() : effectiveRoomNumber.toString(),
      name: effectiveTitle,
      image: resolvedRoomImg,
      roomImage: resolvedRoomImg,
      roomName: effectiveTitle,
      roomTitle: effectiveTitle,
      roomSkin: liveUser.roomSkin || "Nature",
      isVideoRoom: liveUser.isVideoRoom === true,
      isMultiLive: liveUser.isMultiLive === true,
      isAudioLive: liveUser.isAudioLive === true,
      type: liveUser.type || 0,
      seats: resizeSeatsArray(liveUser.seats || [], Math.min(MAX_SEATS_CAP, liveUser.micCount || getMaxMicsForLevel(liveUser.roomLevel || 1))),
      micCount: Math.min(MAX_SEATS_CAP, liveUser.micCount || getMaxMicsForLevel(liveUser.roomLevel || 1)),
      roomLevel: liveUser.roomLevel || 1,
      roomEnterPermission: liveUser.roomEnterPermission || "Everyone",
      micPermission: liveUser.micPermission || "Everyone",
      mode: liveUser.mode || "chat",
      isLocked: liveUser.isLocked === true,
      isPermanentAdminRoom: liveUser.isPermanentAdminRoom === true,
      isFamilyRoom: liveUser.isFamilyRoom === true,
      familyId: liveUser.familyId ? liveUser.familyId.toString() : null,
      familyRoomAccess: liveUser.familyRoomAccess || liveUser.roomEnterPermission || "Family Only",
      entryDiamondFee: liveUser.entryDiamondFee || 0,
      adminId: liveUser.adminId,
      adminName: liveUser.adminName,
      adminImage: liveUser.adminImage,
    };
    if (canReceiveToken) {
      liveUserPayload.token = liveUser.token;
    }

    return res.status(200).json({
      status: true,
      isLive: true,
      message: "Room is live",
      liveUser: liveUserPayload,
    });
  } catch (error) {
    console.error("getLiveRoom Error:", error);
    return res.status(500).json({ status: false, isLive: false, message: error.message });
  }
};

exports.submitFeedback = async (req, res) => {
  try {
    const { liveStreamingId, feedbackText } = req.body;
    return res.status(200).json({
      status: true,
      message: "Feedback submitted successfully!",
    });
  } catch (error) {
    console.error("submitFeedback Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getRoomProfile = async (req, res) => {
  try {
    const { liveStreamingId, viewerId } = req.query;
    if (!liveStreamingId) {
      return res.status(200).json({ status: false, message: "liveStreamingId is required" });
    }

    let query;
    if (mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      query = { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }, { userId: liveStreamingId }] };
    } else if (/^\d+$/.test(liveStreamingId.toString().trim())) {
      query = { $or: [{ roomNumber: Number(liveStreamingId) }, { liveStreamingId: liveStreamingId }] };
    } else {
      query = { liveStreamingId: liveStreamingId };
    }

    const liveUser = await LiveUser.findOne(query).populate('userId');
    if (!liveUser) {
      return res.status(200).json({ status: false, message: "Live user not found" });
    }

    const hostUser = liveUser.userId;
    if (!hostUser) {
      return res.status(200).json({ status: false, message: "Host user not found" });
    }

    const liveStreamingHistory = await LiveStreamingHistory.findById(liveUser.liveStreamingId || liveStreamingId);
    const currentDiamond = liveStreamingHistory ? liveStreamingHistory.diamond : 0;
    const effectiveRoomNumber = liveUser.roomNumber || hostUser.roomNumber || deriveNumericRoomNumber(liveUser.liveStreamingId || liveUser._id);
    const hostNameLower = (hostUser.name || "").toString().trim().toLowerCase();
    const cleanRn = (val) => {
      const s = (val || "").toString().trim();
      return s && s.toLowerCase() !== hostNameLower ? s : "";
    };
    const resolvedRoomName =
      cleanRn(liveUser.roomName) ||
      cleanRn(liveUser.roomTitle) ||
      cleanRn(hostUser.roomName) ||
      (liveUser.roomName || "").toString().trim() ||
      "Party Room";

    const hostVipLevel = effectiveVipLevel(hostUser);
    const [hasPremium, isFollowing] = await Promise.all([
      hasActiveRoomPremium(hostUser._id),
      viewerId && mongoose.Types.ObjectId.isValid(viewerId.toString()) && viewerId.toString() !== hostUser._id.toString()
        ? Follow.exists({ from: viewerId.toString(), to: hostUser._id })
        : Promise.resolve(false),
    ]);
    const maxMicsAllowed = getMaxMicsForPolicy({
      vipLevel: hostVipLevel,
      roomLevel: liveUser.roomLevel || 1,
      hasRoomPremium: hasPremium,
    });
    const themeLimit = getRoomThemePictureLimit(hostVipLevel, liveUser.roomLevel || 1);

    // Prepare response data
    const profileData = {
      name: hostUser.name,
      idName: hostUser.idName || (hostUser.uniqueId ? hostUser.uniqueId.toString() : effectiveRoomNumber.toString()),
      userId: hostUser._id,
      uniqueId: hostUser.uniqueId ? hostUser.uniqueId.toString() : effectiveRoomNumber.toString(),
      roomNumber: effectiveRoomNumber,
      profileImage: hostUser.profileImage,
      country: hostUser.country || "Unknown",
      followerCount: hostUser.followers || 0,
      isFollowing: Boolean(isFollowing),
      level: hostUser.level || 1,
      currentXp: hostUser.xp || 0,
      targetXp: hostUser.targetXp || 1000,
      currentDiamond: currentDiamond,
      
      // Independent Room Identity
      roomName: resolvedRoomName,
      roomTitle: resolvedRoomName,
      roomImage: liveUser.roomImage || hostUser.roomImage || "",
      roomFrame: liveUser.roomFrame || hostUser.roomFrame || "",
      hostVipLevel: hostVipLevel,
      hasRoomPremium: hasPremium,
      maxAdmins: getMaxRoomAdminsForVip(hostVipLevel),
      roomExp: liveUser.roomExp || 150,
      roomTargetExp: liveUser.roomTargetExp || 5250,
      roomLevel: liveUser.roomLevel || 1,
      admins: liveUser.admins || [hostUser._id.toString()],
      
      // Room settings
      announcement: liveUser.announcement,
      roomPresentation: liveUser.roomPresentation || hostUser.roomPresentation || "",
      isLocked: liveUser.isLocked === true,
      lockDiamondFee: liveUser.lockDiamondFee || 0,
      entryDiamondFee: liveUser.entryDiamondFee || 0,
      theme: liveUser.theme,
      roomSkin: liveUser.roomSkin || liveUser.theme || "Nature",
      roomThemePictureLimit: liveUser.isPermanentAdminRoom ? -1 : themeLimit,
      roomSkinsGallery: Array.isArray(hostUser.roomSkinsGallery) ? hostUser.roomSkinsGallery : [],
      roomTopic: liveUser.roomTopic || "Chat",
      roomEnterPermission: liveUser.roomEnterPermission || "Everyone",
      isPermanentAdminRoom: liveUser.isPermanentAdminRoom === true,
      permanentRoomIndex: liveUser.permanentRoomIndex || null,
      isFamilyRoom: liveUser.isFamilyRoom === true,
      familyId: liveUser.familyId ? liveUser.familyId.toString() : null,
      familyRoomAccess: liveUser.familyRoomAccess || (liveUser.isFamilyRoom ? "Family Only" : null),
      micCount: Math.min(MAX_SEATS_CAP, liveUser.micCount || Math.min(10, maxMicsAllowed)),
      maxAllowedMics: liveUser.isPermanentAdminRoom ? MAX_SEATS_CAP : maxMicsAllowed,
      micPermission: liveUser.micPermission || "Everyone",
      mode: liveUser.mode || "chat",
      badge: "LV." + (hostUser.level || 1),
      pkState: liveUser.pkState || { isActive: false },
      seats: resizeSeatsArray(
        liveUser.seats || [],
        Math.min(MAX_SEATS_CAP, liveUser.micCount || Math.min(10, maxMicsAllowed))
      ),
      view: getActiveViews(liveUser),
      isHostOffline: liveUser.isHostOffline === true,
    };

    return res.status(200).json({
      status: true,
      message: "Room profile fetched successfully",
      profile: profileData
    });
  } catch (error) {
    console.error("getRoomProfile Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.checkRoomEntry = async (req, res) => {
  try {
    const liveStreamingId = (req.query.liveStreamingId || req.body?.liveStreamingId || "").toString().trim();
    const userId = (req.query.userId || req.body?.userId || "").toString().trim();
    const checkType = (req.query.checkType || "entry").toString().trim().toLowerCase();

    if (!liveStreamingId) {
      return res.status(200).json({ status: true, allowed: true });
    }

    let query;
    if (mongoose.Types.ObjectId.isValid(liveStreamingId)) {
      query = { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }, { userId: liveStreamingId }] };
    } else if (/^\d+$/.test(liveStreamingId)) {
      query = { roomNumber: Number(liveStreamingId) };
    } else {
      query = { channel: liveStreamingId };
    }

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) {
      return res.status(200).json({ status: true, allowed: true });
    }

    const hostId = liveUser.userId ? liveUser.userId.toString() : "";
    const isHostUser = userId && userId === hostId;
    const adminList = Array.isArray(liveUser.admins) ? liveUser.admins.map((a) => a.toString()) : [];
    const isAdminUser = userId && adminList.includes(userId);

    // Kicked/Blocked check (persists across both current room & Block collection; only Owner removes)
    const isHardBlocked =
      (Array.isArray(liveUser.blockedUsers) && liveUser.blockedUsers.includes(userId)) ||
      (userId && hostId && mongoose.Types.ObjectId.isValid(userId) && mongoose.Types.ObjectId.isValid(hostId)
        ? Boolean(await Block.exists({ from: hostId, to: userId }))
        : false);
    if (userId && !isHostUser && isHardBlocked) {
      return res.status(200).json({
        status: true,
        allowed: false,
        reason: "kicked_blocked",
        hostId,
        message: "You were removed from this room. Only the Room Owner can restore access!",
      });
    }

    const permission = (
      checkType === "mic"
        ? (liveUser.micPermission || "Everyone")
        : (liveUser.roomEnterPermission || "Everyone")
    ).toString().trim();

    const viewer = (userId && mongoose.Types.ObjectId.isValid(userId))
      ? await User.findById(userId).select("isAppAdmin isAdmin isVip vipLevel name gender uniqueId diamond starBalance")
      : null;

    // 1. Continuous 24/7 Audio Rooms: open to all users by default (respecting explicit VIP/lock settings if set),
    // while Global Admins & listed Room Admins always bypass every gate and hold full privileges
    if (liveUser.isPermanentAdminRoom === true) {
      const isGlobalAdmin = Boolean(viewer && (viewer.isAppAdmin || viewer.isAdmin));
      if (isGlobalAdmin || isAdminUser) {
        return res.status(200).json({
          status: true,
          allowed: true,
          permission: liveUser.roomEnterPermission || "Everyone",
          roomEnterPermission: liveUser.roomEnterPermission || "Everyone",
          micPermission: liveUser.micPermission || "Everyone",
          isPermanentAdminRoom: true,
        });
      }
    }

    // 2. Family Audio Room access check ("Family Only" vs "Any Users")
    if (liveUser.isFamilyRoom === true && liveUser.familyId) {
      const accessMode = (liveUser.familyRoomAccess || liveUser.roomEnterPermission || "Family Only").trim();
      const fam = await Family.findById(liveUser.familyId).select("ownerId members name roomAccessMode").lean();
      const isFamMember = Boolean(
        fam && userId && (
          (fam.ownerId && fam.ownerId.toString() === userId) ||
          (Array.isArray(fam.members) && fam.members.some((m) => m.userId && m.userId.toString() === userId))
        )
      );
      if (accessMode.toLowerCase() === "family only" && !isFamMember && !(viewer && (viewer.isAppAdmin || viewer.isAdmin))) {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "family_only",
          familyId: liveUser.familyId.toString(),
          familyName: fam?.name || "Family",
          hostId,
          roomEnterPermission: "Family Only",
          message: `Only members of "${fam?.name || "this family"}" can join while the room is set to Family Only!`,
        });
      }
      if (checkType !== "mic") {
        return res.status(200).json({
          status: true,
          allowed: true,
          isFamilyRoom: true,
          isFamilyMember: isFamMember,
          familyRoomAccess: accessMode,
          roomEnterPermission: accessMode,
          paidEntryRequired: false,
          entryDiamondFee: 0,
        });
      }
    }

    if (isHostUser || isAdminUser) {
      return res.status(200).json({
        status: true,
        allowed: true,
        permission,
        roomEnterPermission: liveUser.roomEnterPermission || "Everyone",
        micPermission: liveUser.micPermission || "Everyone",
      });
    }

    // Room Lock check (blocks non-host/non-admin unless valid password supplied)
    if (checkType !== "mic" && liveUser.isLocked === true) {
      const suppliedPassword = (req.query.password || req.body?.password || "").toString().trim();
      const roomPass = (liveUser.lockPassword || "").toString().trim();
      if (!roomPass || suppliedPassword !== roomPass) {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "room_locked",
          requiresPassword: Boolean(roomPass),
          hostId,
          message: roomPass
            ? "This room is locked. Enter the room passcode to join."
            : "This room is currently locked by the host.",
        });
      }
      if (userId) {
        global.__verifiedRoomEntries = global.__verifiedRoomEntries || new Map();
        const expiryMs = Date.now() + 10 * 60 * 1000;
        for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
          global.__verifiedRoomEntries.set(`${rk}:${userId}`, expiryMs);
        }
      }
    }

    if (viewer && (viewer.isAppAdmin || viewer.isAdmin)) {
      return res.status(200).json({ status: true, allowed: true, permission, roomEnterPermission: liveUser.roomEnterPermission || "Everyone", micPermission: liveUser.micPermission || "Everyone" });
    }

    if (checkType === "mic") {
      if (permission.toLowerCase() === "admin & host only") {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "admin_only",
          hostId,
          micPermission: permission,
          message: "Only Host & Room Admins can take a mic seat.",
        });
      }
      if (permission.toLowerCase() === "followers only") {
        const isFollowing = mongoose.Types.ObjectId.isValid(hostId) && mongoose.Types.ObjectId.isValid(userId)
          ? await Follow.exists({ from: userId, to: hostId })
          : false;
        if (!isFollowing) {
          return res.status(200).json({
            status: true,
            allowed: false,
            reason: "followers_only",
            hostId,
            micPermission: permission,
            message: "Follow the host first to take a mic seat!",
          });
        }
      }
      if (permission.toLowerCase() === "invite only") {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "invite_only",
          hostId,
          micPermission: permission,
          message: "Host approval is required to take a mic seat.",
        });
      }
      return res.status(200).json({ status: true, allowed: true, micPermission: permission, viewerUniqueId: viewer?.uniqueId || "" });
    }

    // Room Enter Checks
    const pLower = permission.toLowerCase();
    if (pLower === "followers only") {
      const isFollowing = mongoose.Types.ObjectId.isValid(hostId) && mongoose.Types.ObjectId.isValid(userId)
        ? await Follow.exists({ from: userId, to: hostId })
        : false;
      if (!isFollowing) {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "followers_only",
          hostId,
          roomEnterPermission: permission,
          message: "Follow the room host to enter this room (Followers Only).",
        });
      }
    } else if (pLower === "vip only") {
      const isVipUser = viewer && (viewer.isVip === true || Number(viewer.vipLevel || 0) > 0);
      if (!isVipUser) {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "vip_only",
          hostId,
          roomEnterPermission: permission,
          message: "This room is restricted to VIP members only!",
        });
      }
    } else if (pLower === "non-vip only") {
      const isVipUser = viewer && (viewer.isVip === true || Number(viewer.vipLevel || 0) > 0);
      if (isVipUser) {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "non_vip_only",
          hostId,
          roomEnterPermission: permission,
          message: "This room is restricted to Non-VIP guests only!",
        });
      }
    } else if (pLower === "girls only") {
      const g = (viewer?.gender || "").toString().trim().toLowerCase();
      if (g !== "female" && g !== "girl") {
        return res.status(200).json({
          status: true,
          allowed: false,
          reason: "girls_only",
          hostId,
          roomEnterPermission: permission,
          message: "This room is restricted to Girls Only!",
        });
      }
    } else if (pLower === "request to enter") {
      return res.status(200).json({
        status: true,
        allowed: false,
        reason: "request_required",
        hostId,
        roomEnterPermission: permission,
        message: "This room requires Host approval to enter.",
      });
    }

    // Paid Entry check (Video Mode or Female Audio Room: deducts diamonds from viewer ID)
    const hostDoc = (hostId && mongoose.Types.ObjectId.isValid(hostId)) ? await User.findById(hostId).select("gender") : null;
    const isFemaleAudio = liveUser.isAudioLive === true && ((hostDoc?.gender || "").toString().trim().toLowerCase() === "female");
    let requiredFee = Number(liveUser.entryDiamondFee || 0);
    if (requiredFee <= 0 && (liveUser.isVideoRoom === true || liveUser.mode === "videoRoom" || isFemaleAudio)) {
      requiredFee = 1;
    }

    const alreadyPaid = userId ? hasPaidEntry(liveUser._id.toString(), userId.toString()) : false;
    const effectivePaidRequired = requiredFee > 0 && !alreadyPaid;

    return res.status(200).json({
      status: true,
      allowed: true,
      roomEnterPermission: permission,
      isLocked: liveUser.isLocked === true,
      paidEntryRequired: effectivePaidRequired,
      alreadyPaid,
      entryDiamondFee: effectivePaidRequired ? requiredFee : 0,
      feeReason: (liveUser.isVideoRoom || liveUser.mode === "videoRoom") ? "Video Mode Room" : (isFemaleAudio ? "Female Audio Room" : ""),
    });
  } catch (error) {
    console.error("checkRoomEntry Error:", error);
    return res.status(200).json({ status: true, allowed: true });
  }
};

// Deduct diamond entry fee from joining viewer (Video Mode & Female Audio Room)
exports.payRoomEntry = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { liveStreamingId, fee } = req.body || {};
    const userId = String(req.user._id);
    if (!liveStreamingId) {
      return res.status(400).json({ status: false, message: "Missing liveStreamingId" });
    }
    if (req.body && req.body.userId && String(req.body.userId) !== userId) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot pay entry for another user" });
    }

    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId }, { _id: liveStreamingId }] }
      : { channel: liveStreamingId };
    const [liveUser, viewer] = await Promise.all([
      LiveUser.findOne(query),
      User.findById(userId),
    ]);

    if (!viewer) return res.status(404).json({ status: false, message: "Viewer not found" });
    if (!liveUser) return res.status(200).json({ status: true, message: "Room closed", diamond: viewer.diamond });

    if (liveUser.userId && liveUser.userId.toString() === userId) {
      return res.status(200).json({ status: true, message: "Host enters free", diamond: viewer.diamond });
    }

    if (hasPaidEntry(liveUser._id.toString(), userId)) {
      global.__paidRoomEntries = global.__paidRoomEntries || new Map();
      const paidExpiryMs = Date.now() + 24 * 60 * 60 * 1000;
      for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
        global.__paidRoomEntries.set(`${rk}:${userId}`, paidExpiryMs);
      }
      return res.status(200).json({
        status: true,
        alreadyPaid: true,
        message: "Room entry already unlocked!",
        diamond: viewer.diamond,
        deducted: 0,
      });
    }

    let dbFee = Math.floor(Number(liveUser.entryDiamondFee || 0));
    if (dbFee <= 0) {
      const hostDoc = (liveUser.userId && mongoose.Types.ObjectId.isValid(liveUser.userId))
        ? await User.findById(liveUser.userId).select("gender").lean()
        : null;
      const isFemaleAudio = liveUser.isAudioLive === true && ((hostDoc?.gender || "").toString().trim().toLowerCase() === "female");
      if (liveUser.isVideoRoom === true || liveUser.mode === "videoRoom" || isFemaleAudio) {
        dbFee = 1;
      }
    }
    if (dbFee <= 0 && fee !== undefined && fee !== null && fee !== "") {
      return res.status(400).json({
        status: false,
        message: "Client-supplied fee is not permitted when room entry fee is 0.",
      });
    }
    if (dbFee <= 0) {
      return res.status(200).json({
        status: true,
        message: "Room entry is free",
        diamond: viewer.diamond,
        deducted: 0,
      });
    }
    const amount = dbFee;

    const updatedViewer = await User.findOneAndUpdate(
      { _id: viewer._id, diamond: { $gte: amount } },
      { $inc: { diamond: -amount } },
      { new: true }
    );
    if (!updatedViewer) {
      return res.status(200).json({
        status: false,
        insufficientDiamonds: true,
        requiredDiamonds: amount,
        message: `Joining requires ${amount} Diamond(s). You have ${viewer.diamond || 0}.`,
      });
    }

    markPaidEntry(liveUser._id.toString(), userId.toString());
    global.__paidRoomEntries = global.__paidRoomEntries || new Map();
    const paidExpiryMs = Date.now() + 24 * 60 * 60 * 1000;
    for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
      global.__paidRoomEntries.set(`${rk}:${userId}`, paidExpiryMs);
    }

    if (liveUser.userId) {
      await User.findByIdAndUpdate(liveUser.userId, { $inc: { diamond: amount, receivedGiftDiamonds: amount } }).catch(() => {});
    }

    const History = require("../history/history.model");
    await History.create({
      userId: updatedViewer._id,
      receiverId: liveUser.userId || null,
      diamond: amount,
      type: 0,
      isIncome: false,
      date: new Date().toISOString().slice(0, 19).replace("T", " "),
    }).catch(() => {});

    return res.status(200).json({
      status: true,
      message: `${amount} Diamond deducted for room entry!`,
      diamond: updatedViewer.diamond,
      deducted: amount,
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// ONLY Room Owner can remove a kicked / blocked user from the room
exports.removeKickedUser = async (req, res) => {
  try {
    const { liveStreamingId, actorId, targetUserId } = req.body || {};
    const effectiveActorId = req.user ? String(req.user._id) : (actorId || "").toString().trim();
    if (!liveStreamingId || (!effectiveActorId && !req.admin) || !targetUserId) {
      return res.status(400).json({ status: false, message: "liveStreamingId and targetUserId are required" });
    }

    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId }, { _id: liveStreamingId }] }
      : { channel: liveStreamingId };
    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) {
      return res.status(200).json({ status: false, message: "Live room not found" });
    }

    const isPrivilegeAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    if (!isPrivilegeAdmin && (!liveUser.userId || liveUser.userId.toString() !== effectiveActorId)) {
      return res.status(403).json({
        status: false,
        message: "Only the Room Owner can restore a kicked user!",
      });
    }

    if (Array.isArray(liveUser.blockedUsers)) {
      liveUser.blockedUsers = liveUser.blockedUsers.filter((id) => id.toString() !== targetUserId.toString());
      liveUser.markModified("blockedUsers");
      await liveUser.save();
    }

    await Block.deleteOne({ from: liveUser.userId, to: targetUserId }).catch(() => {});

    if (global.io) {
      global.io.in(liveStreamingId.toString()).emit("userUnkickedFromRoom", {
        liveStreamingId: liveStreamingId.toString(),
        userId: targetUserId.toString(),
      });
    }

    return res.status(200).json({
      status: true,
      message: "Kicked user restored by Room Owner!",
      blockedUsers: liveUser.blockedUsers || [],
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Find any active live room where a target user is host, on stage, or currently visiting
exports.findUserRoom = async (req, res) => {
  try {
    const rawUserId = (req.query.userId || "").toString().trim();
    if (!rawUserId) {
      return res.status(200).json({ status: false, isLive: false, message: "userId is required" });
    }

    let targetObjId = mongoose.Types.ObjectId.isValid(rawUserId)
      ? new mongoose.Types.ObjectId(rawUserId)
      : null;

    if (!targetObjId && /^\d+$/.test(rawUserId)) {
      const matched = await User.findOne({ uniqueId: Number(rawUserId) }).select("_id");
      if (matched) targetObjId = matched._id;
    }

    const idCandidates = [rawUserId];
    if (targetObjId) idCandidates.push(targetObjId);

    const liveUser = await LiveUser.findOne({
      isHostOffline: { $ne: true },
      isPermanentAdminRoom: { $ne: true },
      $or: [
        ...(targetObjId ? [{ userId: targetObjId }] : []),
        { "seats.userId": { $in: idCandidates } },
        { "view.userId": { $in: idCandidates } },
      ],
    })
      .sort({ createdAt: -1 })
      .populate("userId");

    if (!liveUser) {
      return res.status(200).json({
        status: true,
        isLive: false,
        message: "User is not in any live room right now",
      });
    }

    const hostUser = liveUser.userId || {};
    const effectiveRoomNumber = liveUser.roomNumber || hostUser.roomNumber || deriveNumericRoomNumber(liveUser.liveStreamingId || liveUser._id);
    const hostNameLower = (hostUser.name || "").toString().trim().toLowerCase();
    const cleanRn = (val) => {
      const s = (val || "").toString().trim();
      return s && s.toLowerCase() !== hostNameLower ? s : "";
    };
    const effectiveTitle =
      cleanRn(liveUser.roomName) ||
      cleanRn(liveUser.roomTitle) ||
      cleanRn(hostUser.roomName) ||
      (liveUser.roomName || "").toString().trim() ||
      "Party Room";
    const resolvedRoomImg =
      (liveUser.roomImage && liveUser.roomImage.toString().trim()) ||
      (hostUser.roomImage && hostUser.roomImage.toString().trim()) ||
      "";

    return res.status(200).json({
      status: true,
      isLive: true,
      liveUser: {
        _id: liveUser._id,
        liveStreamingId: liveUser.liveStreamingId || liveUser._id,
        roomNumber: effectiveRoomNumber,
        channel: liveUser.channel,
        token: liveUser.token,
        userId: hostUser._id ? hostUser._id.toString() : (liveUser.userId ? liveUser.userId.toString() : null),
        uniqueId: hostUser.uniqueId ? hostUser.uniqueId.toString() : effectiveRoomNumber.toString(),
        name: effectiveTitle,
        image: resolvedRoomImg,
        roomImage: resolvedRoomImg,
        roomName: effectiveTitle,
        roomTitle: effectiveTitle,
        roomSkin: liveUser.roomSkin || "Nature",
        isVideoRoom: liveUser.isVideoRoom === true,
        isMultiLive: liveUser.isMultiLive === true,
        isAudioLive: liveUser.isAudioLive === true,
        type: liveUser.type || 0,
        seats: resizeSeatsArray(liveUser.seats || [], Math.min(MAX_SEATS_CAP, liveUser.micCount || getMaxMicsForLevel(liveUser.roomLevel || 1))),
        micCount: Math.min(MAX_SEATS_CAP, liveUser.micCount || getMaxMicsForLevel(liveUser.roomLevel || 1)),
        roomLevel: liveUser.roomLevel || 1,
        adminId: liveUser.adminId,
        adminName: liveUser.adminName,
        adminImage: liveUser.adminImage,
      },
    });
  } catch (error) {
    console.error("findUserRoom Error:", error);
    return res.status(200).json({ status: false, isLive: false, message: error.message });
  }
};

// Start Gift PK Battle in room
exports.startGiftPK = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { liveStreamingId, user1, user2, duration } = req.body || {};
    if (!liveStreamingId) {
      return res.status(400).json({ status: false, message: "liveStreamingId is required" });
    }
    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }] }
      : { liveStreamingId: liveStreamingId };

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) return res.status(200).json({ status: false, message: "Room not found" });

    const actorId = req.user ? String(req.user._id) : "";
    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const isHost = Boolean(actorId && liveUser.userId && String(liveUser.userId) === actorId);
    const isRoomAdmin = Boolean(actorId && Array.isArray(liveUser.admins) && liveUser.admins.map((a) => String(a)).includes(actorId));
    if (!isAdmin && !isHost && !isRoomAdmin) {
      return res.status(403).json({ status: false, message: "Forbidden: only the room host or room admin can start Gift PK." });
    }

    const battleDuration = duration || 60;
    liveUser.pkState = {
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
    liveUser.markModified("pkState");
    await liveUser.save();

    if (global.io) {
      global.io.in(liveStreamingId.toString()).emit("pkStarted", liveUser.pkState);
    }

    return res.status(200).json({ status: true, message: "PK Battle Started!", pkState: liveUser.pkState });
  } catch (error) {
    console.error("startGiftPK error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Support PK Contender with Score
exports.supportGiftPK = async (req, res) => {
  try {
    const { liveStreamingId, contender, amount, userId, currencyType } = req.body;
    if (!liveStreamingId) {
      return res.status(400).json({ status: false, message: "liveStreamingId is required" });
    }
    const addScore = Number(amount);
    if (!Number.isFinite(addScore) || addScore <= 0) {
      return res.status(400).json({ status: false, message: "Positive amount is required" });
    }
    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }] }
      : { liveStreamingId: liveStreamingId };

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser || !liveUser.pkState || !liveUser.pkState.isActive) {
      return res.status(200).json({ status: false, message: "No active PK battle found" });
    }

    if (userId) {
      if (!mongoose.Types.ObjectId.isValid(userId)) {
        return res.status(400).json({ status: false, message: "Invalid userId" });
      }
      if (req.user && String(req.user._id) !== String(userId)) {
        return res.status(403).json({ status: false, message: "Forbidden: cannot support PK from another user" });
      }
      const normCurrency = String(currencyType || "coin").trim().toLowerCase();
      let balanceField = "coin";
      if (normCurrency === "diamond" || normCurrency === "diamonds") balanceField = "diamond";
      else if (normCurrency === "vipcoin" || normCurrency === "vip_coin") balanceField = "vipCoinBalance";
      else if (normCurrency === "vipstar" || normCurrency === "vip_star" || normCurrency === "star") balanceField = "starBalance";

      if (balanceField === "vipCoinBalance" || balanceField === "starBalance") {
        const senderDoc = await User.findById(userId).select("isVip vipLevel");
        if (!senderDoc) {
          return res.status(404).json({ status: false, message: "Sender not found" });
        }
        if (effectiveVipLevel(senderDoc) <= 0) {
          return res.status(403).json({ status: false, message: "Only VIP users can support PK using VIP Coins or VIP Stars!" });
        }
      }

      const debitAmt = Math.floor(addScore);
      const updatedSender = await User.findOneAndUpdate(
        { _id: userId, [balanceField]: { $gte: debitAmt } },
        { $inc: { [balanceField]: -debitAmt, spentCoin: debitAmt } },
        { new: true }
      );
      if (!updatedSender) {
        const exists = await User.findById(userId).select("_id");
        if (!exists) {
          return res.status(404).json({ status: false, message: "Sender not found" });
        }
        return res.status(200).json({ status: false, message: `Insufficient ${balanceField} to support PK!` });
      }
    } else {
      return res.status(400).json({ status: false, message: "userId is required to support PK with gift points" });
    }

    if (contender === 1) {
      liveUser.pkState.score1 = (liveUser.pkState.score1 || 0) + addScore;
    } else {
      liveUser.pkState.score2 = (liveUser.pkState.score2 || 0) + addScore;
    }

    liveUser.markModified("pkState");
    await liveUser.save();

    if (global.io) {
      global.io.in(liveStreamingId.toString()).emit("pkScoreUpdated", liveUser.pkState);
    }

    return res.status(200).json({ status: true, pkState: liveUser.pkState });
  } catch (error) {
    console.error("supportGiftPK error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// End Gift PK Battle
exports.endGiftPK = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { liveStreamingId } = req.body || {};
    if (!liveStreamingId) {
      return res.status(400).json({ status: false, message: "liveStreamingId is required" });
    }
    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }] }
      : { liveStreamingId: liveStreamingId };

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser || !liveUser.pkState) {
      return res.status(200).json({ status: false, message: "Room not found" });
    }

    const actorId = req.user ? String(req.user._id) : "";
    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const isHost = Boolean(actorId && liveUser.userId && String(liveUser.userId) === actorId);
    const isRoomAdmin = Boolean(actorId && Array.isArray(liveUser.admins) && liveUser.admins.map((a) => String(a)).includes(actorId));
    if (!isAdmin && !isHost && !isRoomAdmin) {
      return res.status(403).json({ status: false, message: "Forbidden: only the room host or room admin can end Gift PK." });
    }

    let winner = "tie";
    if (liveUser.pkState.score1 > liveUser.pkState.score2) winner = "user1";
    else if (liveUser.pkState.score2 > liveUser.pkState.score1) winner = "user2";

    liveUser.pkState.isActive = false;
    liveUser.pkState.winner = winner;
    liveUser.markModified("pkState");
    await liveUser.save();

    if (global.io) {
      global.io.in(liveStreamingId.toString()).emit("pkEnded", {
        pkState: liveUser.pkState,
        winner: winner,
      });
    }

    return res.status(200).json({ status: true, message: "PK Battle ended", pkState: liveUser.pkState });
  } catch (error) {
    console.error("endGiftPK error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Add Room Fan EXP & Check Dynamic Level Up
exports.addRoomExp = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const isPrivilegeAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    if (!isPrivilegeAdmin) {
      return res.status(403).json({ status: false, message: "Forbidden: admin privileges required to add room EXP." });
    }
    const { liveStreamingId, userId, userName, expAmount } = req.body || {};
    if (!liveStreamingId) {
      return res.status(400).json({ status: false, message: "liveStreamingId is required" });
    }
    const addExp = Number(expAmount);
    if (!Number.isFinite(addExp) || addExp < 1 || addExp > 5000) {
      return res.status(400).json({ status: false, message: "expAmount must be between 1 and 5000" });
    }
    const query = mongoose.Types.ObjectId.isValid(liveStreamingId)
      ? { $or: [{ liveStreamingId: liveStreamingId }, { _id: liveStreamingId }] }
      : { liveStreamingId: liveStreamingId };

    const liveUser = await LiveUser.findOne(query);
    if (!liveUser) return res.status(200).json({ status: false, message: "Room not found" });
    liveUser.roomExp = (liveUser.roomExp || 0) + addExp;
    let didLevelUp = false;

    while (liveUser.roomExp >= (liveUser.roomTargetExp || 5250)) {
      liveUser.roomExp -= liveUser.roomTargetExp;
      liveUser.roomLevel = (liveUser.roomLevel || 1) + 1;
      liveUser.roomTargetExp = Math.round(liveUser.roomTargetExp * 1.5);
      didLevelUp = true;
    }

    await liveUser.save();
    await syncUserRoomProgress(liveUser.userId, liveUser);

    if (global.io) {
      global.io.in(liveStreamingId.toString()).emit("roomExpUpdated", {
        roomExp: liveUser.roomExp,
        roomTargetExp: liveUser.roomTargetExp,
        roomLevel: liveUser.roomLevel,
      });

      if (didLevelUp) {
        global.io.in(liveStreamingId.toString()).emit("fanLevelUp", {
          userName: userName || "Fan",
          hostName: liveUser.roomName || liveUser.name || "Host",
          newLevel: liveUser.roomLevel,
        });
      }
    }

    return res.status(200).json({
      status: true,
      roomExp: liveUser.roomExp,
      roomTargetExp: liveUser.roomTargetExp,
      roomLevel: liveUser.roomLevel,
      didLevelUp: didLevelUp,
    });
  } catch (error) {
    console.error("addRoomExp error:", error);
    return res.status(500).json({ status: false, error: error.message });
  }
};

// Get Room Tasks
exports.getRoomTasks = async (req, res) => {
  const tasks = [
    { id: 1, title: "Stay in room for 5 mins", rewardExp: 100, progress: 1, total: 1, isCompleted: true },
    { id: 2, title: "Send 1 gift in room", rewardExp: 200, progress: 1, total: 1, isCompleted: false },
    { id: 3, title: "Send 5 messages in chat", rewardExp: 150, progress: 3, total: 5, isCompleted: false },
    { id: 4, title: "Share room with friends", rewardExp: 100, progress: 1, total: 1, isCompleted: false },
  ];
  return res.status(200).json({ status: true, tasks: tasks });
};

exports.uploadVideo = async (req, res) => {
  try {
    if (!req.file) {
      return res.status(200).json({ status: false, message: "Video file is required!" });
    }
    
    // Convert local path to access URL
    let videoUrl = req.file.path.replace(/\\/g, "/");
    
    return res.status(200).json({
      status: true,
      message: "Video uploaded successfully",
      videoUrl: videoUrl,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

function cleanupUploadedFile(file) {
  if (!file || !file.path) return;
  try {
    const fs = require("fs");
    if (fs.existsSync(file.path)) fs.unlinkSync(file.path);
  } catch (_) {}
}

exports.uploadSkin = async (req, res) => {
  try {
    if (!req.file) {
      return res.status(200).json({ status: false, message: "Skin image file is required!" });
    }
    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const reqBodyUserId = req.body && req.body.userId ? String(req.body.userId).trim() : "";
    if (req.user && !isAdmin && reqBodyUserId && reqBodyUserId !== String(req.user._id)) {
      cleanupUploadedFile(req.file);
      return res.status(403).json({ status: false, message: "Forbidden: cannot upload skin for another user." });
    }
    const userId = (req.user?._id || reqBodyUserId || req.query?.userId || "").toString().trim();
    if (userId && mongoose.Types.ObjectId.isValid(userId)) {
      const user = await User.findById(userId);
      if (user) {
        const isPrivilegeAdmin = Boolean(user.isAppAdmin || user.isAdmin);
        const vipLv = effectiveVipLevel(user);
        const rLv = Math.max(1, Number(user.roomLevel) || 1);
        const limit = isPrivilegeAdmin ? -1 : getRoomThemePictureLimit(vipLv, rLv);
        const currentCount = Array.isArray(user.roomSkinsGallery) ? user.roomSkinsGallery.length : 0;
        if (!isPrivilegeAdmin && limit === 0) {
          cleanupUploadedFile(req.file);
          return res.status(200).json({
            status: false,
            requiresVip: true,
            message: "Custom Room Theme pictures are only available for VIP members (VIP 1+: 10 pictures, +10 per Room Level; VIP 10+: Unlimited)!",
          });
        }
        if (!isPrivilegeAdmin && limit > 0 && currentCount >= limit) {
          cleanupUploadedFile(req.file);
          return res.status(200).json({
            status: false,
            limitReached: true,
            message: `Room Theme picture limit reached (${currentCount}/${limit}). Upgrade Room Level (+10 more) or reach VIP 10 for Unlimited!`,
          });
        }
        let skinUrl = req.file.path.replace(/\\/g, "/");
        if (!user.roomSkinsGallery) user.roomSkinsGallery = [];
        user.roomSkinsGallery.push(skinUrl);
        await user.save();
        return res.status(200).json({
          status: true,
          message: "Room skin uploaded successfully",
          skinUrl,
          roomSkinsGallery: user.roomSkinsGallery,
          limit,
        });
      }
    }

    let skinUrl = req.file.path.replace(/\\/g, "/");
    return res.status(200).json({
      status: true,
      message: "Room skin uploaded successfully",
      skinUrl: skinUrl,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.deleteSkin = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { skinUrl } = req.body || {};
    if (!skinUrl || typeof skinUrl !== "string" || skinUrl.includes("\0")) {
      return res.status(400).json({ status: false, message: "Valid skinUrl is required" });
    }

    const path = require("path");
    const fs = require("fs");
    const storageRoot = path.resolve(__dirname, "../../storage");
    const marker = skinUrl.includes("storage/")
      ? "storage/"
      : (skinUrl.includes("storage\\") ? "storage\\" : null);
    if (!marker) {
      return res.status(400).json({ status: false, message: "Invalid skinUrl path" });
    }
    const rel = skinUrl.split(marker).slice(1).join(marker).replace(/^[/\\]+/, "");
    const resolved = path.resolve(storageRoot, rel);
    if (!resolved.startsWith(storageRoot + path.sep)) {
      return res.status(400).json({ status: false, message: "Invalid skinUrl path" });
    }

    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    if (!isAdmin) {
      const normalizedRel = rel.replace(/\\/g, "/");
      const gallery = Array.isArray(req.user.roomSkinsGallery) ? req.user.roomSkinsGallery : [];
      const ownsSkin = gallery.some((item) => {
        if (typeof item !== "string") return false;
        const normItem = item.replace(/\\/g, "/");
        return normItem === skinUrl.replace(/\\/g, "/") || normItem.endsWith(`/${normalizedRel}`) || normItem === `storage/${normalizedRel}`;
      });
      if (!ownsSkin) {
        return res.status(403).json({ status: false, message: "Forbidden: you do not own this room skin." });
      }
      await User.findByIdAndUpdate(req.user._id, {
        $pull: { roomSkinsGallery: { $in: gallery.filter((g) => typeof g === "string" && (g === skinUrl || g.replace(/\\/g, "/").endsWith(`/${normalizedRel}`) || g.replace(/\\/g, "/") === `storage/${normalizedRel}`)) } },
      }).catch(() => {});
    }

    if (fs.existsSync(resolved)) {
      try {
        fs.unlinkSync(resolved);
      } catch (e) {
        console.log("Error unlinking skin file:", e.message);
      }
    }
    return res.status(200).json({ status: true, message: "Room skin deleted successfully" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};


