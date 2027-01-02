const Family = require("./family.model");
const User = require("../user/user.model");
const History = require("../history/history.model");
const LiveUser = require("../liveUser/liveUser.model");
const LiveStreamingHistory = require("../liveStreamingHistory/liveStreamingHistory.model");
const { buildAgoraRoomToken } = require("../liveUser/permanentRoomsService");
const { resizeSeatsArray } = require("../liveUser/roomLevelRules");
const { getRoomKeys } = require("../liveUser/roomLifecycleHelper");
const mongoose = require("mongoose");

function deriveFamilyRoomNumber(familyIdStr) {
  let hash = 0;
  for (let i = 0; i < familyIdStr.length; i++) {
    hash = ((hash * 33) + familyIdStr.charCodeAt(i)) & 0x7fffffff;
  }
  return 700000 + (hash % 180000);
}

async function createFamilyAudioRoom(family, ownerUser) {
  try {
    const history = await LiveStreamingHistory.create({
      userId: ownerUser._id,
      coverImage: family.image || ownerUser.profileImage || "",
      profileImage: family.image || ownerUser.profileImage || "",
      startTime: new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" }),
      isPrivateLive: false,
    });

    const channelId = history._id.toString();
    const token = buildAgoraRoomToken(channelId);
    const roomNumber = deriveFamilyRoomNumber(family._id.toString());
    const roomName = `${family.name} Audio Room`;
    const roomImage = family.image || ownerUser.profileImage || "";
    const announcement =
      family.announcement ||
      family.bio ||
      `Welcome to ${family.name}'s Official Family Audio Room!`;

    const liveRoom = await LiveUser.create({
      name: roomName,
      country: family.country || "India",
      profileImage: roomImage,
      coverImage: roomImage,
      token,
      channel: channelId,
      coin: 0,
      diamond: 0,
      agoraUID: 0,
      view: [],
      userId: ownerUser._id,
      liveStreamingId: history._id,
      seats: resizeSeatsArray([], 10),
      isMultiLive: false,
      isAudioLive: true,
      isVideoRoom: false,
      isPrivateLive: false,
      isFamilyRoom: true,
      familyId: family._id,
      familyRoomAccess: "Family Only",
      isHostOffline: true,
      type: 2,
      micCount: 10,
      micPermission: "Everyone",
      roomEnterPermission: "Family Only",
      mode: "chat",
      roomName,
      roomTitle: roomName,
      roomImage,
      roomSkin: "Party",
      theme: "Party",
      roomTopic: "Family",
      announcement,
      roomPresentation: `Official Audio Room of ${family.name}. Family members can toggle entry between Family Only & Any Users.`,
      roomNumber,
      roomLevel: family.level || 1,
      roomExp: 150,
      roomTargetExp: 5250,
      adminId: ownerUser._id,
      adminName: ownerUser.name || "Family Leader",
      adminImage: ownerUser.profileImage || "",
      admins: [ownerUser._id.toString()],
    });

    family.liveUserId = liveRoom._id;
    family.roomNumber = roomNumber;
    family.roomAccessMode = "Family Only";
    await family.save();
    return liveRoom;
  } catch (err) {
    console.error("[createFamilyAudioRoom] error:", err);
    return null;
  }
}

function formatFamilyLiveRoom(liveRoom) {
  if (!liveRoom) return null;
  return {
    _id: liveRoom._id,
    liveStreamingId: liveRoom.liveStreamingId || liveRoom._id,
    channel: liveRoom.channel,
    token: liveRoom.token,
    userId: liveRoom.userId,
    name: liveRoom.roomName || liveRoom.roomTitle || liveRoom.name,
    roomName: liveRoom.roomName || liveRoom.roomTitle || "Family Audio Room",
    roomTitle: liveRoom.roomTitle || liveRoom.roomName || "Family Audio Room",
    roomImage: liveRoom.roomImage || liveRoom.coverImage || "",
    profileImage: liveRoom.profileImage || liveRoom.roomImage || "",
    roomSkin: liveRoom.roomSkin || "Party",
    announcement: liveRoom.announcement || "",
    roomNumber: liveRoom.roomNumber,
    isAudioLive: true,
    isFamilyRoom: true,
    familyId: liveRoom.familyId,
    familyRoomAccess: liveRoom.familyRoomAccess || liveRoom.roomEnterPermission || "Family Only",
    roomEnterPermission: liveRoom.roomEnterPermission || liveRoom.familyRoomAccess || "Family Only",
    micCount: liveRoom.micCount || 10,
    admins: liveRoom.admins || [],
  };
}

// Create Family (Costs 30 Diamonds)
exports.createFamily = async (req, res) => {
  try {
    const { userId, name, announcement, country, bio } = req.body;

    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || !name) {
      return res.status(200).json({ status: false, message: "Valid User ID and Family name are required!" });
    }

    const existingUser = await User.findById(userId);
    if (!existingUser) {
      return res.status(200).json({ status: false, message: "User does not exist!" });
    }

    // Check if user is already in a family
    const existingFamily = await Family.findOne({ "members.userId": existingUser._id });
    if (existingFamily) {
      return res.status(200).json({
        status: false,
        message: "You are already a member or owner of a family!"
      });
    }

    // Atomically deduct 30 diamonds (consistent with 30 Diamonds fee)
    const user = await User.findOneAndUpdate(
      { _id: existingUser._id, diamond: { $gte: 30 } },
      { $inc: { diamond: -30 } },
      { new: true }
    );
    if (!user) {
      const currentDiamonds = existingUser.diamond || 0;
      return res.status(200).json({
        status: false,
        message: `You need 30 Diamonds to create a family! Current balance: ${currentDiamonds} Diamonds.`
      });
    }

    // Create Family
    const family = new Family();
    family.name = name.trim();
    family.bio = bio || announcement || "";
    family.announcement = announcement || bio || "";
    family.country = country || "India";
    family.image = req.file ? req.file.path : (req.body.image || null);
    family.ownerId = user._id;
    family.members = [
      {
        userId: user._id,
        role: "owner",
        joinedAt: new Date()
      }
    ];
    family.diamondsSpent = 30;
    family.level = 1;
    family.maxMembers = 50;
    family.roomAccessMode = "Family Only";

    // Create Transaction History
    const history = new History();
    history.userId = user._id;
    history.diamond = 30;
    history.type = 6; // 6: Family Creation
    history.isIncome = false;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await Promise.all([family.save(), history.save()]);

    // Auto-create dedicated Family Audio Room (default: Family Only)
    const liveRoom = await createFamilyAudioRoom(family, user);

    return res.status(200).json({
      status: true,
      message: "Family & Family Audio Room created successfully!",
      remainingDiamonds: user.diamond,
      family,
      liveRoom: formatFamilyLiveRoom(liveRoom)
    });
  } catch (error) {
    console.error("createFamily error:", error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Get My Family
exports.getMyFamily = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "userId is required!" });
    }

    const family = await Family.findOne({ "members.userId": req.query.userId })
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVip isVIP");

    if (!family) {
      return res.status(200).json({ status: false, message: "You are not in any family!", family: null });
    }

    const liveRooms = await LiveUser.find({ familyId: family._id, isFamilyRoom: true }).sort({ createdAt: -1 });
    const primaryRoom = family.liveUserId
      ? (liveRooms.find((r) => r._id.toString() === family.liveUserId.toString()) || await LiveUser.findById(family.liveUserId))
      : liveRooms[0];

    const familyObj = family.toObject();
    familyObj.liveRooms = liveRooms.map(formatFamilyLiveRoom).filter(Boolean);
    familyObj.liveRoom = formatFamilyLiveRoom(primaryRoom) || familyObj.liveRooms[0] || null;

    return res.status(200).json({
      status: true,
      message: "Success!",
      family: familyObj
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

function escapeRegExp(str) {
  return String(str).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

// Get All Families (with Filters: hot, new, country)
exports.getFamilies = async (req, res) => {
  try {
    const { type, country } = req.query;
    let query = {};

    if (country && country !== "All" && country !== "Global") {
      query.country = new RegExp(`^${escapeRegExp(country)}$`, "i");
    }

    let families;
    if (type === "hot") {
      families = await Family.aggregate([
        { $match: query },
        {
          $addFields: {
            memberCount: { $size: { $ifNull: ["$members", []] } },
          },
        },
        { $sort: { memberCount: -1, totalStars: -1, createdAt: -1 } },
        { $limit: 50 },
        {
          $lookup: {
            from: "users",
            localField: "ownerId",
            foreignField: "_id",
            as: "ownerDoc",
          },
        },
        {
          $unwind: {
            path: "$ownerDoc",
            preserveNullAndEmptyArrays: true,
          },
        },
        {
          $addFields: {
            ownerId: {
              $cond: [
                { $ifNull: ["$ownerDoc", false] },
                {
                  _id: "$ownerDoc._id",
                  name: "$ownerDoc.name",
                  profileImage: "$ownerDoc.profileImage",
                  image: "$ownerDoc.image",
                  uniqueId: "$ownerDoc.uniqueId",
                },
                null,
              ],
            },
          },
        },
        { $project: { ownerDoc: 0 } },
      ]);
    } else {
      const sort = type === "new" ? { createdAt: -1 } : { totalStars: -1, createdAt: -1 };
      families = await Family.find(query)
        .populate("ownerId", "name profileImage image uniqueId")
        .sort(sort)
        .limit(50);
    }

    const formatted = families.map((f) => ({
      _id: f._id,
      name: f.name,
      image: f.image || (f.ownerId ? f.ownerId.image || f.ownerId.profileImage : null),
      announcement: f.announcement || f.bio,
      country: f.country || "India",
      level: f.level || 1,
      totalStars: f.totalStars || 0,
      memberCount: f.members ? f.members.length : 1,
      maxMembers: f.maxMembers || 50,
      memberUserIds: (f.members || []).map((m) => (m.userId ? m.userId.toString() : "")).filter(Boolean),
      owner: f.ownerId
        ? {
            _id: f.ownerId._id,
            name: f.ownerId.name,
            image: f.ownerId.image || f.ownerId.profileImage
          }
        : null
    }));

    return res.status(200).json({
      status: true,
      message: "Success!",
      families: formatted
    });
  } catch (error) {
    console.error("getFamilies error:", error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Join Family (supports switchFamily=true to leave old family cleanly and join new one)
exports.joinFamily = async (req, res) => {
  try {
    const { userId, familyId, switchFamily } = req.body;
    if (!userId || !familyId) {
      return res.status(200).json({ status: false, message: "User ID and Family ID are required!" });
    }

    const [user, family] = await Promise.all([
      User.findById(userId),
      Family.findById(familyId)
    ]);

    if (!user || !family) {
      return res.status(200).json({ status: false, message: "User or Family not found!" });
    }

    const existingFamily = await Family.findOne({ "members.userId": user._id });
    if (existingFamily) {
      if (existingFamily._id.toString() === family._id.toString()) {
        const populatedSame = await Family.findById(family._id)
          .populate("ownerId", "name profileImage uniqueId image level")
          .populate("members.userId", "name profileImage uniqueId image diamond level isVip isVIP");
        return res.status(200).json({
          status: true,
          alreadyMember: true,
          message: "You are already a member of this family!",
          family: populatedSame
        });
      }

      if (switchFamily === true || switchFamily === "true") {
        existingFamily.members = (existingFamily.members || []).filter(
          (m) => m.userId && m.userId.toString() !== user._id.toString()
        );
        if (existingFamily.members.length === 0) {
          await LiveUser.deleteMany({ familyId: existingFamily._id, isFamilyRoom: true });
          await Family.findByIdAndDelete(existingFamily._id);
        } else {
          if (existingFamily.ownerId && existingFamily.ownerId.toString() === user._id.toString()) {
            existingFamily.ownerId = existingFamily.members[0].userId;
            existingFamily.members[0].role = "owner";
          }
          await existingFamily.save();
        }
      } else {
        return res.status(200).json({
          status: false,
          alreadyInOtherFamily: true,
          currentFamilyId: existingFamily._id,
          currentFamilyName: existingFamily.name,
          message: `You are already a member of ${existingFamily.name}!`
        });
      }
    }

    if (family.members.length >= (family.maxMembers || 50)) {
      return res.status(200).json({ status: false, message: "This family is already at full capacity!" });
    }

    family.members.push({
      userId: user._id,
      role: "member",
      joinedAt: new Date()
    });

    await family.save();

    const populatedFamily = await Family.findById(family._id)
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVip isVIP");

    return res.status(200).json({
      status: true,
      message: "Joined family successfully!",
      family: populatedFamily
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Leave current family
exports.leaveFamily = async (req, res) => {
  try {
    const { userId, familyId } = req.body;
    if (!userId) {
      return res.status(200).json({ status: false, message: "userId is required!" });
    }

    const query = familyId
      ? { _id: familyId, "members.userId": userId }
      : { "members.userId": userId };
    const family = await Family.findOne(query);
    if (!family) {
      return res.status(200).json({ status: false, message: "You are not a member of any family." });
    }

    family.members = (family.members || []).filter(
      (m) => m.userId && m.userId.toString() !== userId.toString()
    );

    if (family.members.length === 0) {
      await LiveUser.deleteMany({ familyId: family._id, isFamilyRoom: true });
      await Family.findByIdAndDelete(family._id);
    } else {
      if (family.ownerId && family.ownerId.toString() === userId.toString()) {
        family.ownerId = family.members[0].userId;
        family.members[0].role = "owner";
      }
      await family.save();
    }

    return res.status(200).json({ status: true, message: "Left family successfully!" });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};

// Get populated family details + members
exports.getFamilyDetails = async (req, res) => {
  try {
    const familyId = req.query.familyId || req.params.familyId;
    if (!familyId || !mongoose.Types.ObjectId.isValid(familyId)) {
      return res.status(400).json({ status: false, message: "Valid familyId is required!" });
    }
    const family = await Family.findById(familyId)
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVip isVIP");
    if (!family) {
      return res.status(200).json({ status: false, message: "Family not found!" });
    }
    const liveRooms = await LiveUser.find({ familyId: family._id, isFamilyRoom: true }).sort({ createdAt: -1 });
    const primaryRoom = family.liveUserId
      ? (liveRooms.find((r) => r._id.toString() === family.liveUserId.toString()) || await LiveUser.findById(family.liveUserId))
      : liveRooms[0];
    const familyObj = family.toObject();
    familyObj.liveRooms = liveRooms.map(formatFamilyLiveRoom).filter(Boolean);
    familyObj.liveRoom = formatFamilyLiveRoom(primaryRoom) || familyObj.liveRooms[0] || null;

    return res.status(200).json({ status: true, family: familyObj });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};

// Kick a member from a family (owner or co-leader only; cannot kick owner)
exports.kickMember = async (req, res) => {
  try {
    const { familyId, memberId, userId } = req.body || {};
    const actorId = req.user?._id || userId;

    if (!familyId || !memberId || !actorId) {
      return res.status(400).json({ status: false, message: "familyId, memberId, and actor userId are required!" });
    }
    if (
      !mongoose.Types.ObjectId.isValid(familyId) ||
      !mongoose.Types.ObjectId.isValid(memberId) ||
      !mongoose.Types.ObjectId.isValid(actorId)
    ) {
      return res.status(400).json({ status: false, message: "Invalid familyId, memberId, or userId!" });
    }

    const family = await Family.findById(familyId);
    if (!family) {
      return res.status(404).json({ status: false, message: "Family not found!" });
    }

    const actorIdStr = actorId.toString();
    const memberIdStr = memberId.toString();
    const ownerIdStr = family.ownerId ? family.ownerId.toString() : "";

    const isOwner = ownerIdStr === actorIdStr;
    const actorMember = (family.members || []).find(
      (m) => m.userId && m.userId.toString() === actorIdStr
    );
    const actorRole = actorMember ? String(actorMember.role || "").toLowerCase() : "";
    const isCoLeader =
      actorRole === "owner" ||
      actorRole === "admin" ||
      actorRole === "co-leader" ||
      actorRole === "coleader";

    if (!isOwner && !isCoLeader) {
      return res.status(403).json({
        status: false,
        message: "Only the family owner or co-leader can kick members!",
      });
    }

    const targetMember = (family.members || []).find(
      (m) => m.userId && m.userId.toString() === memberIdStr
    );
    if (!targetMember) {
      return res.status(404).json({ status: false, message: "Member not found in this family!" });
    }

    if (
      ownerIdStr === memberIdStr ||
      String(targetMember.role || "").toLowerCase() === "owner"
    ) {
      return res.status(403).json({ status: false, message: "Cannot kick the family owner!" });
    }

    family.members = (family.members || []).filter(
      (m) => m.userId && m.userId.toString() !== memberIdStr
    );

    await Promise.all([
      family.save(),
      User.updateOne({ _id: memberId }, { $set: { familyId: null } }),
    ]);

    return res.status(200).json({
      status: true,
      message: "Member kicked from family successfully!",
      familyId: family._id,
      memberId,
    });
  } catch (error) {
    console.error("kickMember error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};

// Toggle Family Audio Room access between "Family Only" and "Any Users" (any family member or admin)
exports.toggleFamilyRoomAccess = async (req, res) => {
  try {
    const { userId, familyId, liveStreamingId, accessMode } = req.body;
    if (!userId) {
      return res.status(200).json({ status: false, message: "userId is required!" });
    }

    let liveUser = null;
    if (liveStreamingId) {
      liveUser = await LiveUser.findOne({
        $or: [{ _id: liveStreamingId }, { liveStreamingId: liveStreamingId }],
      });
    }
    const resolvedFamilyId = familyId || (liveUser ? liveUser.familyId : null);
    if (!resolvedFamilyId) {
      return res.status(200).json({ status: false, message: "Family room reference not found!" });
    }

    const family = await Family.findById(resolvedFamilyId);
    if (!family) {
      return res.status(200).json({ status: false, message: "Family not found!" });
    }

    if (!liveUser) {
      liveUser = family.liveUserId
        ? await LiveUser.findById(family.liveUserId)
        : await LiveUser.findOne({ familyId: family._id, isFamilyRoom: true });
    }

    const user = await User.findById(userId).select("isAppAdmin isAdmin name");
    const isAdmin = Boolean(user && (user.isAppAdmin || user.isAdmin));
    const isFamilyMember =
      (family.ownerId && family.ownerId.toString() === userId.toString()) ||
      (Array.isArray(family.members) &&
        family.members.some((m) => m.userId && m.userId.toString() === userId.toString()));

    if (!isFamilyMember && !isAdmin) {
      return res.status(200).json({
        status: false,
        message: "Only members of this family can switch room access mode!",
      });
    }

    const normalizedNext =
      accessMode && accessMode.toString().trim().toLowerCase() === "any users"
        ? "Any Users"
        : accessMode && accessMode.toString().trim().toLowerCase() === "everyone"
        ? "Any Users"
        : accessMode && accessMode.toString().trim().toLowerCase() === "family only"
        ? "Family Only"
        : ((liveUser?.familyRoomAccess || family.roomAccessMode || "Family Only") === "Family Only"
            ? "Any Users"
            : "Family Only");

    if (!liveUser && (req.body.createIfMissing === true || req.body.createIfMissing === "true")) {
      const ownerUser = (family.ownerId ? await User.findById(family.ownerId) : null) || await User.findById(userId);
      if (ownerUser) {
        liveUser = await createFamilyAudioRoom(family, ownerUser);
        if (liveUser && global.io) {
          global.io.emit("roomStartedGlobally", {
            liveStreamingId: (liveUser.liveStreamingId || liveUser._id).toString(),
            mongoId: liveUser._id.toString(),
            userId: ownerUser._id.toString(),
            isAudioLive: true,
            isFamilyRoom: true,
            familyId: family._id.toString(),
          });
        }
      }
    }

    family.roomAccessMode = normalizedNext;
    await family.save();

    if (liveUser) {
      liveUser.familyRoomAccess = normalizedNext;
      liveUser.roomEnterPermission = normalizedNext;
      await liveUser.save();

      if (global.io) {
        const payload = {
          liveStreamingId: liveUser.liveStreamingId ? liveUser.liveStreamingId.toString() : liveUser._id.toString(),
          familyId: family._id.toString(),
          familyRoomAccess: normalizedNext,
          roomEnterPermission: normalizedNext,
          toggledBy: user?.name || "Family Member",
        };
        for (const rk of getRoomKeys(liveUser, liveStreamingId)) {
          global.io.in(rk).emit("roomSettingsUpdate", {
            roomEnterPermission: normalizedNext,
            familyRoomAccess: normalizedNext,
          });
          global.io.in(rk).emit("familyRoomAccessUpdated", payload);
        }
        global.io.emit("familyRoomAccessUpdated", payload);
      }
    }

    return res.status(200).json({
      status: true,
      message:
        normalizedNext === "Family Only"
          ? "Family Audio Room set to Family Members Only 🔒"
          : "Family Audio Room opened to Any Users 🌐",
      familyRoomAccess: normalizedNext,
      roomEnterPermission: normalizedNext,
      liveRoom: formatFamilyLiveRoom(liveUser),
    });
  } catch (error) {
    console.error("toggleFamilyRoomAccess error:", error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};
