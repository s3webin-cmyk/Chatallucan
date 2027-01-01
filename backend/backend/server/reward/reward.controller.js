const User = require("../user/user.model");
const mongoose = require("mongoose");
const dayjs = require("dayjs");

// Daily Check-In
exports.dailyCheckIn = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const userId = req.user._id;
    if (req.body && req.body.userId && String(req.body.userId) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot check in for another user." });
    }

    const existing = await User.findById(userId).select("lastCheckIn consecutiveCheckIns");
    if (!existing) {
      return res.status(404).json({ status: false, message: "User not found" });
    }

    const today = dayjs().startOf("day");
    const startOfDay = today.toDate();
    const yesterday = today.subtract(1, "day");

    let newConsecutive = 1;
    if (existing.lastCheckIn) {
      const lastCheckInDate = dayjs(existing.lastCheckIn).startOf("day");
      if (today.isSame(lastCheckInDate)) {
        return res.status(200).json({
          status: false,
          message: "You have already claimed your reward for today.",
          consecutiveCheckIns: existing.consecutiveCheckIns || 0,
        });
      }
      if (yesterday.isSame(lastCheckInDate)) {
        newConsecutive = (existing.consecutiveCheckIns || 0) + 1;
      }
    }

    // Define rewards (e.g. 50 coins * consecutive days, max 350)
    const rewardCoins = Math.min(350, 50 * newConsecutive);

    // Atomic conditional update so concurrent requests can never multi-claim
    const updatedUser = await User.findOneAndUpdate(
      {
        _id: userId,
        $or: [
          { lastCheckIn: { $lt: startOfDay } },
          { lastCheckIn: null },
          { lastCheckIn: { $exists: false } },
        ],
      },
      {
        $set: { lastCheckIn: new Date(), consecutiveCheckIns: newConsecutive },
        $inc: { coin: rewardCoins },
      },
      { new: true }
    );
    if (!updatedUser) {
      return res.status(200).json({
        status: false,
        message: "You have already claimed your reward for today.",
        consecutiveCheckIns: existing.consecutiveCheckIns || 0,
      });
    }

    return res.status(200).json({
      status: true,
      message: `Checked in successfully! You received ${rewardCoins} coins.`,
      rewardCoins,
      consecutiveCheckIns: updatedUser.consecutiveCheckIns,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// Get Reward Status
exports.getRewardStatus = async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }
    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    const today = dayjs().startOf('day');
    let canClaim = true;
    if (user.lastCheckIn) {
      const lastCheckInDate = dayjs(user.lastCheckIn).startOf('day');
      if (today.isSame(lastCheckInDate)) {
        canClaim = false;
      }
    }

    return res.status(200).json({
      status: true,
      message: "Success",
      data: {
        canClaim,
        consecutiveCheckIns: user.consecutiveCheckIns || 0,
      }
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// Claim PK Battle Chest Reward
exports.claimPKReward = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const userId = req.user._id;
    if (req.body && req.body.userId && String(req.body.userId) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot claim reward for another user." });
    }

    // Unverified TruthDare 50D faucet removed: require server-verified completion record
    return res.status(403).json({
      status: false,
      message: "Rewards require a server-verified completion record through room or PK challenge endpoints.",
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// Dynamic Truth & Dare Prompts
exports.getTruthDarePrompts = async (req, res) => {
  try {
    const truths = [
      "What is the most embarrassing thing in your search history?",
      "Who was your first celebrity crush?",
      "Have you ever lied to get out of a date or meeting?",
      "What is your biggest fear that you rarely tell anyone?",
      "What is the strangest habit you have?",
      "If you could trade lives with someone in this room for a day, who would it be?",
      "What is the sweetest thing anyone has ever done for you?",
      "What is a secret talent you possess?",
      "Have you ever sent a text to the wrong person that made you panic?",
      "What is your idea of a perfect romantic evening?",
      "What is something you pretend to understand but actually have no clue about?",
      "What is the biggest risk you have ever taken in your life?"
    ];
    const dares = [
      "Sing 30 seconds of your favorite love song on mic! 🎤",
      "Do your funniest impression of a cartoon character! 🎭",
      "Send a funny face emoji reaction to the room host! 😂",
      "Speak in an accent of the room's choice for 1 minute! 🗣️",
      "Confess your admiration for someone in the room! 💖",
      "Tell your best or worst joke right now! 🤣",
      "Bark like a puppy or meow like a cat on mic! 🐶🐱",
      "Say the alphabet backwards in under 20 seconds! ⏱️",
      "Share your favorite pickup line with everyone in the room! 💬",
      "Give a warm compliment to the last 3 people who joined! 🌟",
      "Do 10 jumping jacks or pushups while counting loudly on mic! 💪",
      "Make up a 4-line poem about the host on the spot! 📜"
    ];
    return res.status(200).json({
      status: true,
      message: "Success",
      data: { truths, dares }
    });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

