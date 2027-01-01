const User = require("../user/user.model");
const ChatTopic = require("../chatTopic/chatTopic.model");
const Relationship = require("../relationship/relationship.model");
const { effectiveVipLevel } = require("../liveUser/roomLevelRules");

const GIFT_LIMITS = {
  MIN_DIAMOND: 10,
  MAX_DIAMOND: 3000,
  DIAMONDS_PER_INTIMACY: 10,
  DIAMONDS_PER_VIP_COIN: 10,
  DIAMONDS_PER_VIP_STAR: 100,
};

const VALID_GIFT_CURRENCIES = ["coin", "diamond", "vipCoin", "vipStar"];

function normalizeGiftCurrency(raw, fallbackIsDiamond = true) {
  const s = String(raw || "").trim().toLowerCase();
  if (s === "vipcoin" || s === "vip_coin") return "vipCoin";
  if (s === "vipstar" || s === "vip_star" || s === "star") return "vipStar";
  if (s === "coin" || s === "coins" || s === "normal_coin") return "coin";
  if (s === "diamond" || s === "diamonds") return "diamond";
  return fallbackIsDiamond ? "diamond" : "coin";
}

function clampGiftDiamondPrice(rawPrice, isFree = false) {
  if (isFree) return 0;
  const n = Math.round(Number(rawPrice) || 0);
  if (!Number.isFinite(n) || n <= 0) return GIFT_LIMITS.MIN_DIAMOND;
  return Math.max(GIFT_LIMITS.MIN_DIAMOND, Math.min(GIFT_LIMITS.MAX_DIAMOND, n));
}

function computeGiftCost(unitDiamondPrice, count = 1, currencyType = "diamond", isFree = false) {
  const safeCount = Math.max(1, Math.floor(Number(count) || 1));
  const unitD = clampGiftDiamondPrice(unitDiamondPrice, isFree);
  if (isFree || unitD <= 0) {
    return {
      currencyType: "diamond",
      unitsNeeded: 0,
      diamondEquivalent: 0,
      intimacyPoints: 0,
    };
  }
  const baseTotalD = unitD * safeCount;
  const norm = normalizeGiftCurrency(currencyType, true);

  let unitsNeeded = baseTotalD;
  let diamondEquivalent = baseTotalD;

  if (norm === "vipCoin") {
    unitsNeeded = Math.max(1, Math.ceil(baseTotalD / GIFT_LIMITS.DIAMONDS_PER_VIP_COIN));
    diamondEquivalent = unitsNeeded * GIFT_LIMITS.DIAMONDS_PER_VIP_COIN;
  } else if (norm === "vipStar") {
    unitsNeeded = Math.max(1, Math.ceil(baseTotalD / GIFT_LIMITS.DIAMONDS_PER_VIP_STAR));
    diamondEquivalent = unitsNeeded * GIFT_LIMITS.DIAMONDS_PER_VIP_STAR;
  }

  return {
    currencyType: norm,
    unitsNeeded,
    diamondEquivalent,
    intimacyPoints: Math.floor(diamondEquivalent / GIFT_LIMITS.DIAMONDS_PER_INTIMACY),
  };
}

function splitGiftPoolExact(totalAmount, recipientCount) {
  const n = Math.max(1, Math.floor(Number(recipientCount) || 1));
  const total = Math.max(0, Math.floor(Number(totalAmount) || 0));
  const base = Math.floor(total / n);
  const rem = total % n;
  const shares = new Array(n);
  for (let i = 0; i < n; i++) {
    shares[i] = base + (i < rem ? 1 : 0);
  }
  return shares;
}

/**
 * Validates VIP access & deducts exact currency from senderUser in-memory (caller saves).
 */
function debitSenderForGift(
  senderUser,
  unitDiamondPrice,
  count = 1,
  currencyType = "diamond",
  isFree = false,
  options = {}
) {
  const rawCount = Number(count);
  if (!Number.isFinite(rawCount) || rawCount <= 0) {
    return {
      ok: false,
      statusCode: 400,
      message: "Gift count must be positive.",
      currencyType: normalizeGiftCurrency(currencyType, true),
      unitsNeeded: 0,
      diamondEquivalent: 0,
      intimacyPoints: 0,
    };
  }
  if (
    options?.isSelfGift === true ||
    (options?.receiverId && senderUser?._id && options.receiverId.toString() === senderUser._id.toString())
  ) {
    return {
      ok: false,
      statusCode: 400,
      message: "Self-gifting is not allowed.",
      currencyType: normalizeGiftCurrency(currencyType, true),
      unitsNeeded: 0,
      diamondEquivalent: 0,
      intimacyPoints: 0,
    };
  }

  const cost = computeGiftCost(unitDiamondPrice, rawCount, currencyType, isFree);
  if (cost.unitsNeeded <= 0) {
    return { ok: true, ...cost };
  }

  const vipLv = effectiveVipLevel(senderUser);
  if ((cost.currencyType === "vipCoin" || cost.currencyType === "vipStar") && vipLv <= 0) {
    return {
      ok: false,
      statusCode: 403,
      message: "Only VIP users can gift using VIP Coins or VIP Stars!",
      ...cost,
    };
  }

  if (cost.currencyType === "vipStar") {
    const have = Number(senderUser.starBalance || 0);
    if (have < cost.unitsNeeded) {
      return { ok: false, statusCode: 200, message: `Insufficient VIP Stars (need ${cost.unitsNeeded}, have ${have})`, ...cost };
    }
    senderUser.starBalance = have - cost.unitsNeeded;
  } else if (cost.currencyType === "vipCoin") {
    const have = Number(senderUser.vipCoinBalance || 0);
    if (have < cost.unitsNeeded) {
      return { ok: false, statusCode: 200, message: `Insufficient VIP Coins (need ${cost.unitsNeeded}, have ${have})`, ...cost };
    }
    senderUser.vipCoinBalance = have - cost.unitsNeeded;
  } else if (cost.currencyType === "coin") {
    const have = Number(senderUser.coin || 0);
    if (have < cost.unitsNeeded) {
      return { ok: false, statusCode: 200, message: `Insufficient Coins (need ${cost.unitsNeeded}, have ${have})`, ...cost };
    }
    senderUser.coin = have - cost.unitsNeeded;
  } else {
    const have = Number(senderUser.diamond || 0);
    if (have < cost.unitsNeeded) {
      return { ok: false, statusCode: 200, message: `Insufficient Diamonds (need ${cost.unitsNeeded}, have ${have})`, ...cost };
    }
    senderUser.diamond = have - cost.unitsNeeded;
  }

  if (!options?.skipSpentCoin) {
    senderUser.spentCoin = (senderUser.spentCoin || 0) + cost.diamondEquivalent;
  }
  return { ok: true, ...cost };
}

/**
 * Awards Intimacy points at 10 Diamonds = 1 Intimacy point across ChatTopic, Relationship & receiver User.
 */
async function awardGiftIntimacy(senderId, receiverIds, totalDiamondEquivalent) {
  const sId = senderId ? senderId.toString() : "";
  const gain = Math.floor((Number(totalDiamondEquivalent) || 0) / GIFT_LIMITS.DIAMONDS_PER_INTIMACY);
  if (!sId || gain <= 0) return 0;

  const uniqueReceivers = Array.from(
    new Set(
      (Array.isArray(receiverIds) ? receiverIds : [receiverIds])
        .map((id) => (id ? id.toString() : ""))
        .filter((id) => id && id !== sId)
    )
  );
  if (uniqueReceivers.length === 0) return 0;

  const shares = splitGiftPoolExact(gain, uniqueReceivers.length);

  for (let i = 0; i < uniqueReceivers.length; i++) {
    const rId = uniqueReceivers[i];
    const rGain = shares[i];
    if (rGain <= 0) continue;
    try {
      await Promise.all([
        ChatTopic.updateMany(
          {
            $or: [
              { senderId: sId, receiverId: rId },
              { senderId: rId, receiverId: sId },
            ],
          },
          { $inc: { intimacyLevel: rGain } }
        ),
        Relationship.updateMany(
          {
            $or: [
              { user1: sId, user2: rId },
              { user1: rId, user2: sId },
            ],
          },
          { $inc: { intimacyLevel: rGain } }
        ),
        User.findByIdAndUpdate(rId, { $inc: { intimacyScore: rGain } }),
      ]);

      if (global.io) {
        const payload = { senderId: sId, receiverId: rId, gain: rGain };
        global.io.to(sId).emit("intimacyUpdated", payload);
        global.io.to(rId).emit("intimacyUpdated", payload);
      }
    } catch (err) {
      console.log("awardGiftIntimacy error:", err.message);
    }
  }
  return shares[0] || 0;
}

module.exports = {
  GIFT_LIMITS,
  VALID_GIFT_CURRENCIES,
  normalizeGiftCurrency,
  clampGiftDiamondPrice,
  computeGiftCost,
  splitGiftPoolExact,
  debitSenderForGift,
  awardGiftIntimacy,
};
