const User = require("../user/user.model");
const dayjs = require("dayjs");

// Daily Check-In
exports.dailyCheckIn = async (req, res) => {
  try {
    const userId = req.body.userId;
    if (!userId) {
      return res.status(200).json({ status: false, message: "UserId is required" });
    }
    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    const today = dayjs().startOf('day');
    
    // Check if user has lastCheckIn Date
    if (user.lastCheckIn) {
      const lastCheckInDate = dayjs(user.lastCheckIn).startOf('day');
      
      // If last check in was today
      if (today.isSame(lastCheckInDate)) {
        return res.status(200).json({
          status: false,
          message: "You have already claimed your reward for today.",
          consecutiveCheckIns: user.consecutiveCheckIns,
        });
      }
      
      // If last check in was yesterday, increment. Otherwise, reset to 1
      if (today.subtract(1, 'day').isSame(lastCheckInDate)) {
        user.consecutiveCheckIns = (user.consecutiveCheckIns || 0) + 1;
      } else {
        user.consecutiveCheckIns = 1;
      }
    } else {
      user.consecutiveCheckIns = 1;
    }

    // Define rewards (e.g. 50 coins * consecutive days, max 350)
    let rewardCoins = 50 * user.consecutiveCheckIns;
    if (rewardCoins > 350) rewardCoins = 350;

    user.coin += rewardCoins;
    user.lastCheckIn = new Date();
    await user.save();

    return res.status(200).json({
      status: true,
      message: `Checked in successfully! You received ${rewardCoins} coins.`,
      rewardCoins,
      consecutiveCheckIns: user.consecutiveCheckIns,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error" });
  }
};

// Get Reward Status
exports.getRewardStatus = async (req, res) => {
  try {
    const user = await User.findById(req.query.userId);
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
    const { userId, tierName, diamonds, rewardName, rewardType } = req.body;
    if (!userId) {
      return res.status(200).json({ status: false, message: "UserId is required" });
    }
    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User not found" });
    }

    let diamondsAdded = parseInt(diamonds) || 0;
    if (diamondsAdded > 0) {
      user.diamond = (user.diamond || 0) + diamondsAdded;
    }

    // Award bonus coins as well for completing PK goals
    let coinsBonus = tierName === "Royal" ? 5000 : (tierName === "Gold" ? 2000 : (tierName === "Silver" ? 1000 : 500));
    user.coin = (user.coin || 0) + coinsBonus;

    // If reward is a frame or theme, assign it
    if (rewardType === "frame" && rewardName) {
      user.activeFrame = rewardName;
    } else if (rewardType === "skin" && rewardName) {
      user.activeSkin = rewardName;
    }

    await user.save();

    return res.status(200).json({
      status: true,
      message: `Congratulations! Received ${diamondsAdded} Diamonds & ${coinsBonus} Coins from ${tierName || 'PK'} Chest!`,
      diamond: user.diamond,
      coin: user.coin,
      activeFrame: user.activeFrame,
      activeSkin: user.activeSkin,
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

