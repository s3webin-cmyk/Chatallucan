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

exports.updateTaskProgress = async (req, res) => {
  try {
    const { userId, taskType, increment = 1 } = req.body;
    
    if (!userId || !mongoose.Types.ObjectId.isValid(userId) || !taskType) {
      return res.status(400).json({ status: false, message: "Valid userId and taskType are required" });
    }
    if (req.user && String(req.user._id) !== String(userId)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot update another user's tasks" });
    }
    const inc = Number(increment);
    if (!Number.isFinite(inc) || inc <= 0) {
      return res.status(400).json({ status: false, message: "increment must be a positive number" });
    }

    const today = dayjs().format("YYYY-MM-DD");
    let roomTask = await RoomTask.findOne({ userId, date: today });

    if (!roomTask) {
      roomTask = new RoomTask({ userId, date: today });
    }

    // Supported taskTypes:
    // micTimeMins, sharedRoomCount, sentDiamondGift, receivedDiamondGift
    // newTagUsersFollowing, newTagUserMicMins, stayInRoomMins, roomSharedCount
    if (roomTask[taskType] !== undefined) {
      roomTask[taskType] += inc;
      
      // Basic intimacy point calculation (example)
      if (['sharedRoomCount', 'sentDiamondGift'].includes(taskType)) {
        roomTask.intimacyPoints += 5 * inc;
      }
      
      await roomTask.save();
      
      return res.status(200).json({
        status: true,
        message: "Task progress updated",
        tasks: roomTask
      });
    } else {
      return res.status(200).json({ status: false, message: "Invalid taskType" });
    }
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
