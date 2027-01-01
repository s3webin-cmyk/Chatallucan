const RoomTask = require("./roomTask.model");
const User = require("../user/user.model");
const mongoose = require("mongoose");
const dayjs = require("dayjs");

exports.getDailyTasks = async (req, res) => {
  try {
    const { userId, liveStreamingId } = req.query;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }

    const today = dayjs().format("YYYY-MM-DD");
    let roomTask = await RoomTask.findOne({ userId, date: today });

    if (!roomTask) {
      roomTask = new RoomTask({
        userId,
        liveStreamingId,
        date: today
      });
      await roomTask.save();
    }

    return res.status(200).json({
      status: true,
      message: "Daily tasks fetched successfully",
      tasks: roomTask
    });
  } catch (error) {
    console.error("getDailyTasks Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

const ALLOWED_TASK_FIELDS = new Set([
  "micTimeMins",
  "sharedRoomCount",
  "sentDiamondGift",
  "receivedDiamondGift",
  "newTagUsersFollowing",
  "newTagUserMicMins",
  "stayInRoomMins",
  "roomSharedCount",
]);

exports.updateTaskProgress = async (req, res) => {
  try {
    const { taskType, increment = 1 } = req.body || {};
    const userId = req.user ? String(req.user._id) : String((req.body && req.body.userId) || "").trim();

    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || !taskType) {
      return res.status(400).json({ status: false, message: "Valid userId and taskType are required" });
    }
    if (req.user && req.body && req.body.userId && String(req.body.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot update another user's tasks" });
    }
    if (typeof taskType !== "string" || !ALLOWED_TASK_FIELDS.has(taskType)) {
      return res.status(400).json({ status: false, message: "Invalid taskType" });
    }
    const inc = Number(increment);
    if (!Number.isInteger(inc) || inc < 1 || inc > 50) {
      return res.status(400).json({ status: false, message: "increment must be an integer between 1 and 50" });
    }

    const today = dayjs().format("YYYY-MM-DD");
    const incUpdate = { [taskType]: inc };
    if (["sharedRoomCount", "sentDiamondGift"].includes(taskType)) {
      incUpdate.intimacyPoints = 5 * inc;
    }

    const roomTask = await RoomTask.findOneAndUpdate(
      { userId, date: today },
      { $inc: incUpdate, $setOnInsert: { userId, date: today } },
      { upsert: true, new: true }
    );

    return res.status(200).json({
      status: true,
      message: "Task progress updated",
      tasks: roomTask,
    });
  } catch (error) {
    console.error("updateTaskProgress Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.adminGetAllTasks = async (req, res) => {
  try {
    const { date } = req.query; // optional filter
    let query = {};
    if (date) query.date = date;

    const tasks = await RoomTask.find(query)
      .populate("userId", "name uniqueId profileImage")
      .sort({ date: -1, createdAt: -1 });

    return res.status(200).json({ status: true, message: "Success", tasks });
  } catch (error) {
    console.error("adminGetAllTasks Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};
