const PKBattle = require("./pkBattle.model");
const LiveUser = require("../liveUser/liveUser.model");
const User = require("../user/user.model");
const History = require("../history/history.model");
const mongoose = require("mongoose");

// Curated dares / punishments for PK battle losers
const CURATED_PUNISHMENTS = [
  "🎤 Sing a funny love song for 30 seconds",
  "💪 Do 10 push-ups on camera / mic",
  "🤪 Make 3 funny faces for 15 seconds",
  "🤫 Confess your most embarrassing dating story",
  "🐶 Bark like a puppy for 10 seconds",
  "💃 Dance to an energetic beat for 30 seconds",
  "🗣️ Speak only in rhymes for the next 2 minutes",
  "🧊 Put an ice cube on your forehead for 15 seconds",
  "⭐ Compliment 3 viewers in the chat with funny pickup lines",
  "🎭 Act like a robot answering questions for 30 seconds",
];

exports.getPunishmentsList = async (req, res) => {
  return res.status(200).json({
    status: true,
    punishments: CURATED_PUNISHMENTS,
  });
};

// Get all active live hosts available for PK challenge (excluding admins)
exports.getActiveHosts = async (req, res) => {
  try {
    const currentUserId = req.query.userId || (req.user ? req.user._id : null);
    if (currentUserId && !mongoose.Types.ObjectId.isValid(currentUserId)) {
      return res.status(400).json({ status: false, message: "Invalid userId" });
    }
    
    // Find active live users
    const liveUsers = await LiveUser.find({
      userId: { $ne: currentUserId ? new mongoose.Types.ObjectId(currentUserId) : null },
    })
      .populate("userId", "name profileImage uniqueId isVIP isAppAdmin isAdmin pkLevel")
      .sort({ createdAt: -1 })
      .limit(30);

    // Find who is already in an active battle
    const activeBattles = await PKBattle.find({
      status: { $in: ["pending", "active", "forfeit"] },
    });

    const busyUserIds = new Set();
    activeBattles.forEach((b) => {
      if (b.hostA && b.hostA.userId) busyUserIds.add(b.hostA.userId.toString());
      if (b.hostB && b.hostB.userId) busyUserIds.add(b.hostB.userId.toString());
    });

    const formatted = liveUsers
      .filter((lu) => {
        if (!lu.userId) return false;
        const u = lu.userId;
        // EXCLUDE ADMINS FROM PK BATTLES
        if (u.isAppAdmin === true || u.isAdmin === true) return false;
        const nameLower = (u.name || lu.name || "").toLowerCase();
        if (nameLower.includes("admin") || nameLower === "super admin") return false;
        return true;
      })
      .map((lu) => {
        const u = lu.userId;
        const uId = u._id.toString();
        return {
          userId: uId,
          uniqueId: u.uniqueId || "",
          name: lu.name || u.name || "Live Host",
          profileImage: lu.profileImage || u.profileImage || "",
          liveStreamingId: lu.liveStreamingId ? lu.liveStreamingId.toString() : "",
          channel: lu.channel || "",
          viewers: lu.view ? lu.view.length : 0,
          isVIP: u.isVIP || false,
          pkLevel: u.pkLevel || 1,
          inBattle: busyUserIds.has(uId),
        };
      });

    return res.status(200).json({
      status: true,
      hosts: formatted,
    });
  } catch (error) {
    console.error("Error in getActiveHosts:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// 1-Click Random Matchmaking (excluding admins)
exports.getRandomMatch = async (req, res) => {
  try {
    const currentUserId = req.query.userId;
    if (!currentUserId || !mongoose.Types.ObjectId.isValid(currentUserId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }

    // Find active live users who are not the requester
    const liveUsers = await LiveUser.find({
      userId: { $ne: new mongoose.Types.ObjectId(currentUserId) },
    }).populate("userId", "name profileImage uniqueId isVIP isAppAdmin isAdmin pkLevel");

    if (!liveUsers.length) {
      return res.status(200).json({ status: false, message: "No other active live hosts found right now." });
    }

    // Exclude busy users and admins
    const activeBattles = await PKBattle.find({
      status: { $in: ["pending", "active", "forfeit"] },
    });
    const busyUserIds = new Set();
    activeBattles.forEach((b) => {
      if (b.hostA && b.hostA.userId) busyUserIds.add(b.hostA.userId.toString());
      if (b.hostB && b.hostB.userId) busyUserIds.add(b.hostB.userId.toString());
    });

    const available = liveUsers.filter((lu) => {
      if (!lu.userId) return false;
      const u = lu.userId;
      if (u.isAppAdmin === true || u.isAdmin === true) return false;
      const nameLower = (u.name || lu.name || "").toLowerCase();
      if (nameLower.includes("admin") || nameLower === "super admin") return false;
      if (busyUserIds.has(u._id.toString())) return false;
      return true;
    });

    if (!available.length) {
      return res.status(200).json({
        status: false,
        message: "All other live hosts are currently in a PK battle. Try again shortly!",
      });
    }

    // Pick a random host
    const randomIndex = Math.floor(Math.random() * available.length);
    const chosen = available[randomIndex];
    const u = chosen.userId;

    return res.status(200).json({
      status: true,
      match: {
        userId: u._id.toString(),
        uniqueId: u.uniqueId || "",
        name: chosen.name || u.name || "Live Host",
        profileImage: chosen.profileImage || u.profileImage || "",
        liveStreamingId: chosen.liveStreamingId ? chosen.liveStreamingId.toString() : "",
        channel: chosen.channel || "",
        pkLevel: u.pkLevel || 1,
      },
    });
  } catch (error) {
    console.error("Error in getRandomMatch:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Send PK challenge
exports.sendChallenge = async (req, res) => {
  try {
    const {
      hostAId, hostAName, hostAImage, hostALiveRoomId,
      hostBId, hostBName, hostBImage, hostBLiveRoomId,
      durationSeconds = 180,
      requesterId,
    } = req.body || {};

    if (!hostAId || !hostBId || !mongoose.Types.ObjectId.isValid(hostAId) || !mongoose.Types.ObjectId.isValid(hostBId)) {
      return res.status(400).json({ status: false, message: "Valid Host IDs required" });
    }
    if (String(hostAId) === String(hostBId)) {
      return res.status(400).json({ status: false, message: "Cannot challenge yourself to a PK battle" });
    }
    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    if (req.user && !isAdmin && String(req.user._id) !== String(hostAId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot send PK challenge as another host" });
    }

    // Only Room Host or assigned Room Admin can initiate a PK Battle in the room
    const actor = req.user ? String(req.user._id) : (requesterId || hostAId || "").toString();
    if (hostALiveRoomId && mongoose.Types.ObjectId.isValid(hostALiveRoomId)) {
      const roomDoc = await LiveUser.findOne({ $or: [{ liveStreamingId: hostALiveRoomId }, { _id: hostALiveRoomId }] }).select("userId admins");
      if (roomDoc) {
        const isHost = roomDoc.userId && roomDoc.userId.toString() === actor;
        const isAdmin = Array.isArray(roomDoc.admins) && roomDoc.admins.map((a) => a.toString()).includes(actor);
        if (!isHost && !isAdmin) {
          return res.status(200).json({ status: false, message: "Only the Host or Room Admins can start PK battles!" });
        }
      }
    }

    // Cancel old pending battles for hostA
    await PKBattle.updateMany(
      { "hostA.userId": hostAId, status: "pending" },
      { status: "cancelled" }
    );

    const battle = new PKBattle({
      hostA: {
        userId: hostAId,
        name: hostAName || "Host A",
        profileImage: hostAImage || "",
        liveRoomId: hostALiveRoomId || "",
        score: 0,
      },
      hostB: {
        userId: hostBId,
        name: hostBName || "Host B",
        profileImage: hostBImage || "",
        liveRoomId: hostBLiveRoomId || "",
        score: 0,
      },
      durationSeconds: parseInt(durationSeconds) || 180,
      status: "pending",
    });

    await battle.save();

    // Broadcast challenge via socket if available
    if (global.io) {
      const challengePayload = {
        battleId: battle._id.toString(),
        challengerId: hostAId,
        challengerName: hostAName,
        challengerImage: hostAImage,
        challengerRoomId: hostALiveRoomId,
        targetId: hostBId,
        targetName: hostBName,
        targetImage: hostBImage,
        targetRoomId: hostBLiveRoomId,
        durationSeconds: battle.durationSeconds,
      };

      // Emit to target user's global socket room and live room
      global.io.to(hostBId.toString()).emit("pkChallengeRequest", challengePayload);
      if (hostBLiveRoomId) {
        global.io.in(hostBLiveRoomId.toString()).emit("pkChallengeRequest", challengePayload);
      }
    }

    return res.status(200).json({
      status: true,
      message: "PK Challenge sent successfully!",
      battleId: battle._id.toString(),
      battle,
    });
  } catch (error) {
    console.error("Error in sendChallenge:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Accept PK challenge
exports.acceptChallenge = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { battleId } = req.body || {};
    if (!battleId || !mongoose.Types.ObjectId.isValid(battleId)) {
      return res.status(400).json({ status: false, message: "Valid battleId is required" });
    }
    const battle = await PKBattle.findById(battleId);
    if (!battle || battle.status !== "pending") {
      return res.status(404).json({ status: false, message: "Battle not found or expired" });
    }

    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const isTargetHost = Boolean(req.user && battle.hostB && battle.hostB.userId && String(battle.hostB.userId) === String(req.user._id));
    if (!isAdmin && !isTargetHost) {
      return res.status(403).json({ status: false, message: "Forbidden: only the challenged host can accept this battle." });
    }

    const updated = await PKBattle.findOneAndUpdate(
      { _id: battleId, status: "pending" },
      { $set: { status: "active", startedAt: new Date() } },
      { new: true }
    );
    if (!updated) {
      return res.status(409).json({ status: false, message: "Battle already accepted or expired" });
    }

    const startPayload = {
      battleId: updated._id.toString(),
      p1Id: updated.hostA.userId.toString(),
      p1Name: updated.hostA.name,
      p1Image: updated.hostA.profileImage,
      p1RoomId: updated.hostA.liveRoomId,
      p2Id: updated.hostB.userId.toString(),
      p2Name: updated.hostB.name,
      p2Image: updated.hostB.profileImage,
      p2RoomId: updated.hostB.liveRoomId,
      durationSeconds: updated.durationSeconds,
    };

    if (global.io) {
      if (updated.hostA.liveRoomId) {
        global.io.in(updated.hostA.liveRoomId.toString()).emit("pkBattleStarted", startPayload);
      }
      if (updated.hostB.liveRoomId && updated.hostB.liveRoomId !== updated.hostA.liveRoomId) {
        global.io.in(updated.hostB.liveRoomId.toString()).emit("pkBattleStarted", startPayload);
      }
      global.io.to(updated.hostA.userId.toString()).emit("pkBattleStarted", startPayload);
      global.io.to(updated.hostB.userId.toString()).emit("pkBattleStarted", startPayload);
    }

    return res.status(200).json({
      status: true,
      message: "PK Battle started!",
      battle: updated,
    });
  } catch (error) {
    console.error("Error in acceptChallenge:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Add Gift Points in Real-Time
exports.addScore = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { battleId, hostSide, points, giftName, senderName, giftId, count } = req.body || {}; // hostSide: "A" or "B"
    if (!battleId || !mongoose.Types.ObjectId.isValid(battleId)) {
      return res.status(400).json({ status: false, message: "Valid battleId is required" });
    }
    if (hostSide !== "A" && hostSide !== "B") {
      return res.status(400).json({ status: false, message: "hostSide must be 'A' or 'B'" });
    }
    const pts = Number(points);
    if (!Number.isInteger(pts) || pts <= 0) {
      return res.status(400).json({ status: false, message: "Points must be a positive integer" });
    }

    const existingBattle = await PKBattle.findById(battleId);
    if (!existingBattle || existingBattle.status !== "active") {
      return res.status(400).json({ status: false, message: "Battle not active" });
    }

    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const actorStr = req.user ? String(req.user._id) : "";
    const isParticipant =
      actorStr &&
      ((existingBattle.hostA && existingBattle.hostA.userId && String(existingBattle.hostA.userId) === actorStr) ||
        (existingBattle.hostB && existingBattle.hostB.userId && String(existingBattle.hostB.userId) === actorStr));
    if (!isAdmin && !isParticipant) {
      return res.status(403).json({ status: false, message: "Forbidden: only battle hosts or admins can update battle scores." });
    }

    // Prevent arbitrary points inflation by non-admins
    if (!isAdmin) {
      const MAX_PK_SCORE_PER_CALL = 1000;
      if (giftId) {
        if (!mongoose.Types.ObjectId.isValid(giftId)) {
          return res.status(400).json({ status: false, message: "Invalid giftId" });
        }
        const Gift = require("../gift/gift.model");
        const giftDoc = await Gift.findById(giftId).select("coin").lean();
        const giftCount = Math.max(1, Math.min(100, Math.floor(Number(count) || 1)));
        if (!giftDoc || pts > giftDoc.coin * giftCount) {
          return res.status(400).json({ status: false, message: "Points exceed verified gift value" });
        }
      } else if (pts > MAX_PK_SCORE_PER_CALL) {
        return res.status(400).json({ status: false, message: `Points cannot exceed ${MAX_PK_SCORE_PER_CALL} per call` });
      }
    }

    const scoreField = hostSide === "A" ? "hostA.score" : "hostB.score";
    const battle = await PKBattle.findOneAndUpdate(
      { _id: battleId, status: "active" },
      { $inc: { [scoreField]: pts } },
      { new: true }
    );
    if (!battle) {
      return res.status(400).json({ status: false, message: "Battle not active" });
    }

    const scorePayload = {
      battleId: battle._id.toString(),
      score1: battle.hostA.score,
      score2: battle.hostB.score,
      hostAScore: battle.hostA.score,
      hostBScore: battle.hostB.score,
      lastGifter: senderName || "Supporter",
      giftName: giftName || "Gift",
      points: pts,
    };

    if (global.io) {
      if (battle.hostA.liveRoomId) {
        global.io.in(battle.hostA.liveRoomId.toString()).emit("pkScoreUpdate", scorePayload);
      }
      if (battle.hostB.liveRoomId && battle.hostB.liveRoomId !== battle.hostA.liveRoomId) {
        global.io.in(battle.hostB.liveRoomId.toString()).emit("pkScoreUpdate", scorePayload);
      }
    }

    return res.status(200).json({
      status: true,
      score1: battle.hostA.score,
      score2: battle.hostB.score,
    });
  } catch (error) {
    console.error("Error in addScore:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Select punishment/dare for loser
exports.selectPunishment = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { battleId, dareText } = req.body || {};
    if (!battleId || !mongoose.Types.ObjectId.isValid(battleId)) {
      return res.status(400).json({ status: false, message: "Valid battleId is required" });
    }
    const battle = await PKBattle.findById(battleId);
    if (!battle) {
      return res.status(404).json({ status: false, message: "Battle not found" });
    }

    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const actorStr = req.user ? String(req.user._id) : "";
    const isParticipant =
      actorStr &&
      ((battle.hostA && battle.hostA.userId && String(battle.hostA.userId) === actorStr) ||
        (battle.hostB && battle.hostB.userId && String(battle.hostB.userId) === actorStr));
    if (!isAdmin && !isParticipant) {
      return res.status(403).json({ status: false, message: "Forbidden: only battle hosts or admins can select punishment." });
    }

    battle.punishmentDare = dareText || CURATED_PUNISHMENTS[0];
    battle.status = "forfeit";
    await battle.save();

    const forfeitPayload = {
      battleId: battle._id.toString(),
      dareText: battle.punishmentDare,
      punishment: battle.punishmentDare,
      forfeitSeconds: battle.forfeitSeconds || 60,
    };

    if (global.io) {
      if (battle.hostA.liveRoomId) {
        global.io.in(battle.hostA.liveRoomId.toString()).emit("pkPunishmentAssigned", forfeitPayload);
      }
      if (battle.hostB.liveRoomId && battle.hostB.liveRoomId !== battle.hostA.liveRoomId) {
        global.io.in(battle.hostB.liveRoomId.toString()).emit("pkPunishmentAssigned", forfeitPayload);
      }
    }

    return res.status(200).json({ status: true, message: "Punishment assigned!", battle });
  } catch (error) {
    console.error("Error in selectPunishment:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Complete Battle & Distribute Real-Time Rewards and PK Level Progression
exports.completeBattle = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { battleId } = req.body || {};
    if (!battleId || !mongoose.Types.ObjectId.isValid(battleId)) {
      return res.status(400).json({ status: false, message: "A valid battleId is required to complete a PK battle." });
    }

    const existingBattle = await PKBattle.findById(battleId);
    if (!existingBattle) {
      return res.status(404).json({ status: false, message: "Battle not found" });
    }

    const isAdmin = Boolean(req.admin || (req.user && (req.user.isAppAdmin || req.user.isAdmin)));
    const actorStr = req.user ? String(req.user._id) : "";
    const isParticipant =
      actorStr &&
      ((existingBattle.hostA && existingBattle.hostA.userId && String(existingBattle.hostA.userId) === actorStr) ||
        (existingBattle.hostB && existingBattle.hostB.userId && String(existingBattle.hostB.userId) === actorStr));
    if (!isAdmin && !isParticipant) {
      return res.status(403).json({ status: false, message: "Forbidden: only battle hosts or admins can complete this battle." });
    }

    if (existingBattle.status === "ended") {
      return res.status(200).json({ status: false, message: "Battle already completed" });
    }
    if (existingBattle.status !== "active" && existingBattle.status !== "forfeit") {
      return res.status(400).json({ status: false, message: "Only active or forfeit battles can be completed." });
    }

    const battle = await PKBattle.findOneAndUpdate(
      { _id: battleId, status: { $in: ["active", "forfeit"] } },
      { $set: { status: "ended", endedAt: new Date(), rewardDiamonds: 0 } },
      { new: true }
    );
    if (!battle) {
      return res.status(200).json({ status: false, message: "Battle already completed" });
    }

    const hostAId = battle.hostA.userId;
    const hostBId = battle.hostB.userId;
    const s1 = Math.max(0, Number(battle.hostA.score || 0));
    const s2 = Math.max(0, Number(battle.hostB.score || 0));

    if (!hostAId || !hostBId) {
      return res.status(400).json({ status: false, message: "Host IDs required" });
    }

    const isDraw = s1 === s2;
    const isWinnerA = s1 > s2;
    const winnerId = isDraw ? null : (isWinnerA ? hostAId : hostBId);
    const loserId = isDraw ? null : (isWinnerA ? hostBId : hostAId);

    const [userA, userB] = await Promise.all([
      User.findById(hostAId),
      User.findById(hostBId),
    ]);

    if (!userA || !userB) {
      return res.status(404).json({ status: false, message: "Users not found" });
    }

    // Update Battles count
    userA.pkBattles = (userA.pkBattles || 0) + 1;
    userB.pkBattles = (userB.pkBattles || 0) + 1;

    let winnerUser = null;
    let winnerLevelUp = false;

    if (!isDraw) {
      winnerUser = isWinnerA ? userA : userB;
      const loserUser = isWinnerA ? userB : userA;

      winnerUser.pkWins = (winnerUser.pkWins || 0) + 1;

      // PK EXP progression: Winner gains 100 EXP; Loser gains 40 EXP
      const winnerExpGained = 100 + Math.min(200, Math.floor((isWinnerA ? s1 : s2) / 10));
      const loserExpGained = 40;

      winnerUser.pkExp = (winnerUser.pkExp || 0) + winnerExpGained;
      loserUser.pkExp = (loserUser.pkExp || 0) + loserExpGained;

      // Check PK Level-up for winner (Level * 200 XP required per level)
      const currentLevel = winnerUser.pkLevel || 1;
      const targetExp = currentLevel * 200;
      if (winnerUser.pkExp >= targetExp && currentLevel < 50) {
        winnerUser.pkLevel = currentLevel + 1;
        winnerUser.pkExp = winnerUser.pkExp - targetExp;
        winnerLevelUp = true;
        // Level up reward: Unlock prestigious Royal Golden Frame if level >= 3
        if (winnerUser.pkLevel >= 3) {
          winnerUser.purchasedFrames = winnerUser.purchasedFrames || [];
          if (!winnerUser.purchasedFrames.includes("frame_royal_gold")) {
            winnerUser.purchasedFrames.push("frame_royal_gold");
          }
        }
      }
    } else {
      // Draw: both gain 50 PK EXP
      userA.pkExp = (userA.pkExp || 0) + 50;
      userB.pkExp = (userB.pkExp || 0) + 50;
    }

    await Promise.all([userA.save(), userB.save()]);

    if (battle) {
      battle.winnerId = winnerId;
      await battle.save();
    }

    // Broadcast battle ended via socket
    const endPayload = {
      battleId: battle ? battle._id.toString() : "",
      winnerId: winnerId ? winnerId.toString() : "",
      winnerName: winnerUser ? winnerUser.name : (isDraw ? "Draw" : ""),
      isDraw,
      rewardDiamonds: 0,
      winnerLevelUp,
      score1: s1,
      score2: s2,
    };

    if (global.io) {
      if (battle && battle.hostA.liveRoomId) {
        global.io.in(battle.hostA.liveRoomId.toString()).emit("pkBattleEnded", endPayload);
      }
      if (battle && battle.hostB.liveRoomId && battle.hostB.liveRoomId !== battle.hostA.liveRoomId) {
        global.io.in(battle.hostB.liveRoomId.toString()).emit("pkBattleEnded", endPayload);
      }
      if (winnerId) {
        global.io.to(winnerId.toString()).emit("balanceUpdated", {
          diamond: winnerUser.diamond,
          pkLevel: winnerUser.pkLevel,
        });
      }
    }

    return res.status(200).json({
      status: true,
      message: "PK Battle completed successfully!",
      winnerId,
      rewardDiamonds: 0,
      winnerLevelUp,
      userA: {
        pkLevel: userA.pkLevel,
        pkExp: userA.pkExp,
        pkWins: userA.pkWins,
        diamond: userA.diamond,
      },
      userB: {
        pkLevel: userB.pkLevel,
        pkExp: userB.pkExp,
        pkWins: userB.pkWins,
        diamond: userB.diamond,
      },
    });
  } catch (error) {
    console.error("Error in completeBattle:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// User PK Statistics, Challenges & Chests
exports.getUserStats = async (req, res) => {
  try {
    const userId = req.params.userId || req.query.userId;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId required" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ status: false, message: "User not found" });
    }

    const pkLevel = user.pkLevel || 1;
    const pkExp = user.pkExp || 0;
    const targetExp = pkLevel * 200;
    const pkWins = user.pkWins || 0;
    const pkBattles = user.pkBattles || 0;
    const winRate = pkBattles > 0 ? Math.round((pkWins / pkBattles) * 100) : 0;

    // Real-time PK Challenges (Avatar Frames & Entrance Animations - NO FREE CURRENCY)
    const challenges = [
      {
        id: "pk_win_1",
        title: "Victory Roar",
        description: "Win 1 PK Battle against another host",
        target: 1,
        current: Math.min(1, pkWins),
        isCompleted: pkWins >= 1,
        rewardType: "frame",
        rewardItem: "frame_cyber_neon",
        rewardName: "Cyber Neon VIP Frame",
        rewardExp: 50,
      },
      {
        id: "pk_battles_3",
        title: "Arena Contender",
        description: "Participate in 3 PK Battles",
        target: 3,
        current: Math.min(3, pkBattles),
        isCompleted: pkBattles >= 3,
        rewardType: "animation",
        rewardItem: "anim_golden_phoenix",
        rewardName: "Golden Phoenix Entrance",
        rewardExp: 100,
      },
      {
        id: "pk_wins_5",
        title: "PK Champion",
        description: "Win 5 PK Battles on the platform",
        target: 5,
        current: Math.min(5, pkWins),
        isCompleted: pkWins >= 5,
        rewardType: "frame",
        rewardItem: "frame_royal_gold",
        rewardName: "Royal Golden Wings Frame",
        rewardExp: 300,
      },
      {
        id: "pk_level_5",
        title: "Master Gladiator",
        description: "Reach PK Level 5",
        target: 5,
        current: Math.min(5, pkLevel),
        isCompleted: pkLevel >= 5,
        rewardType: "frame",
        rewardItem: "frame_dragon_fire",
        rewardName: "Dragon Blaze Frame & Storm Entrance",
        rewardExp: 500,
      },
    ];

    // Chest power progress (0 - 100%)
    const chestPower = Math.min(100, (pkWins * 25) + (pkBattles * 5));

    return res.status(200).json({
      status: true,
      stats: {
        pkLevel,
        pkExp,
        targetExp,
        pkWins,
        pkBattles,
        winRate,
        chestPower,
        challenges,
        claimedChests: user.pkChestsClaimed || [],
        currentFrame: user.currentFrame || "",
        purchasedFrames: user.purchasedFrames || [],
      },
    });
  } catch (error) {
    console.error("Error in getUserStats:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

const PK_CHALLENGE_REWARDS = {
  pk_win_1: {
    rewardName: "Cyber Neon VIP Frame",
    exp: 50,
    frame: "frame_cyber_neon",
    entryAnimation: null,
    isCompleted: (u) => (u.pkWins || 0) >= 1,
  },
  pk_battles_3: {
    rewardName: "Golden Phoenix Entrance Effect",
    exp: 100,
    frame: null,
    entryAnimation: "anim_golden_phoenix",
    isCompleted: (u) => (u.pkBattles || 0) >= 3,
  },
  pk_wins_5: {
    rewardName: "Royal Golden Wings Frame",
    exp: 300,
    frame: "frame_royal_gold",
    entryAnimation: null,
    isCompleted: (u) => (u.pkWins || 0) >= 5,
  },
  pk_level_5: {
    rewardName: "Dragon Blaze Mythic Frame",
    exp: 500,
    frame: "frame_dragon_fire",
    entryAnimation: "anim_dragon_storm",
    isCompleted: (u) => (u.pkLevel || 1) >= 5,
  },
};

// Claim Challenge Reward in Real Time (Unlocks Frame/Animation)
exports.claimChallengeReward = async (req, res) => {
  try {
    if (!req.user && !req.admin) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { challengeId } = req.body || {};
    const userId = req.user ? String(req.user._id) : String((req.body && req.body.userId) || "").trim();
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }
    if (req.user && req.body && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot claim challenge reward for another user." });
    }
    if (!challengeId || !Object.prototype.hasOwnProperty.call(PK_CHALLENGE_REWARDS, challengeId)) {
      return res.status(400).json({ status: false, message: "Invalid challengeId" });
    }

    const rewardDef = PK_CHALLENGE_REWARDS[challengeId];
    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ status: false, message: "User not found" });
    }

    if (!rewardDef.isCompleted(user)) {
      return res.status(400).json({ status: false, message: "Challenge is not completed yet!" });
    }

    const addToSet = { pkChestsClaimed: challengeId };
    if (rewardDef.frame) addToSet.purchasedFrames = rewardDef.frame;
    const updateDoc = {
      $addToSet: addToSet,
      $inc: { pkExp: rewardDef.exp },
    };
    if (rewardDef.entryAnimation) {
      updateDoc.$set = { equippedEntryAnimation: rewardDef.entryAnimation };
    }

    const updatedUser = await User.findOneAndUpdate(
      { _id: user._id, pkChestsClaimed: { $ne: challengeId } },
      updateDoc,
      { new: true }
    );
    if (!updatedUser) {
      return res.status(400).json({ status: false, message: "Reward already claimed!" });
    }

    return res.status(200).json({
      status: true,
      message: `🎉 Reward Claimed! Unlocked: ${rewardDef.rewardName} (+${rewardDef.exp} PK EXP)!`,
      rewardName: rewardDef.rewardName,
      pkLevel: updatedUser.pkLevel,
      pkExp: updatedUser.pkExp,
      currentFrame: updatedUser.currentFrame,
      purchasedFrames: updatedUser.purchasedFrames,
    });
  } catch (error) {
    console.error("Error in claimChallengeReward:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Get current active battle by ID
exports.getBattle = async (req, res) => {
  try {
    const { battleId } = req.params;
    if (!battleId || !mongoose.Types.ObjectId.isValid(battleId)) {
      return res.status(400).json({ status: false, message: "Valid battleId is required" });
    }
    const battle = await PKBattle.findById(battleId)
      .populate("hostA.userId", "name profileImage pkLevel uniqueId")
      .populate("hostB.userId", "name profileImage pkLevel uniqueId")
      .populate("winnerId", "name profileImage pkLevel uniqueId");

    if (!battle) return res.status(404).json({ status: false, message: "Battle not found." });
    return res.status(200).json({ status: true, battle });
  } catch (error) {
    console.error("Error in getBattle:", error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
