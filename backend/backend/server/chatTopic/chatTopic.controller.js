const ChatTopic = require("./chatTopic.model");
const User = require("../user/user.model");
const Block = require("../block/block.model");

const dayjs = require("dayjs");
var utc = require("dayjs/plugin/utc");
var timezone = require("dayjs/plugin/timezone");
var advanced = require("dayjs/plugin/advancedFormat");

dayjs.extend(timezone);
dayjs.extend(utc);
dayjs.extend(advanced);

const mongoose = require("mongoose");

//Create Chat topic
exports.store = async (req, res) => {
  try {
    const rawSenderId = req.user ? req.user._id : req.query.senderId;
    if (req.user && req.query.senderId && String(req.query.senderId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot create chat room as another user." });
    }
    if (!rawSenderId || !req.query.receiverId) {
      return res.status(200).json({ status: false, message: "Invalid details!!" });
    }
    if (!mongoose.Types.ObjectId.isValid(rawSenderId) || !mongoose.Types.ObjectId.isValid(req.query.receiverId)) {
      return res.status(400).json({ status: false, message: "Invalid senderId or receiverId!!" });
    }

    const senderId = new mongoose.Types.ObjectId(rawSenderId);
    const receiverId = new mongoose.Types.ObjectId(req.query.receiverId);

    const isBlocked = await Block.exists({
      $or: [
        { from: senderId, to: receiverId },
        { from: receiverId, to: senderId },
      ],
    });
    if (isBlocked) {
      return res.status(403).json({ status: false, message: "Cannot create chat room: user is blocked." });
    }

    const [sender, receiver, chatTopic] = await Promise.all([
      User.findById(senderId),
      User.findById(receiverId),
      ChatTopic.findOne({
        $or: [
          {
            $and: [{ senderId: senderId }, { receiverId: receiverId }],
          },
          {
            $and: [{ senderId: receiverId }, { receiverId: senderId }],
          },
        ],
      }),
    ]);

    if (!sender || !receiver) {
      return res.status(200).json({ status: false, message: "User does not Exist!!" });
    }

    if (chatTopic) {
      return res.status(200).json({ status: true, message: "Old Success!!", chatTopic });
    }

    const newChatTopic = new ChatTopic();
    newChatTopic.senderId = sender._id;
    newChatTopic.receiverId = receiver._id;
    await newChatTopic.save();

    return res.status(200).json({
      status: true,
      message: "Success!!",
      chatTopic: newChatTopic,
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//Get Thumb List of chat
exports.getChatThumbList = async (req, res) => {
  try {
    const rawUserId = req.user ? req.user._id : req.query.userId;
    if (req.user && req.query.userId && String(req.query.userId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot view another user's chat list." });
    }
    if (!rawUserId || !mongoose.Types.ObjectId.isValid(rawUserId)) {
      return res.status(400).json({ status: false, message: "Valid userId must be required!!" });
    }

    const userId = new mongoose.Types.ObjectId(rawUserId);

    const [user, array1, array2] = await Promise.all([User.findById(userId), Block.find({ from: userId }).distinct("to"), Block.find({ to: userId }).distinct("from")]);

    if (!user) {
      return res.status(200).json({ status: false, message: "user does not found." });
    }

    if (!global.settingJSON) {
      return res.status(200).json({ status: false, message: "setting does not found." });
    }

    const blockUser = [...array1, ...array2];

    const [chatList, fakeUserChatList] = await Promise.all([
      ChatTopic.aggregate([
        {
          $match: {
            $or: [
              {
                $and: [{ senderId: { $eq: user._id } }, { receiverId: { $nin: blockUser } }],
              },
              {
                $and: [{ receiverId: { $eq: user._id } }, { senderId: { $nin: blockUser } }],
              },
            ],
          },
        },
        {
          $lookup: {
            from: "users",
            as: "user",
            let: {
              senderId: "$senderId",
              receiverId: "$receiverId",
            },
            pipeline: [
              {
                $match: {
                  $expr: {
                    $cond: {
                      if: { $eq: ["$$senderId", user._id] },
                      then: { $eq: ["$$receiverId", "$_id"] },
                      else: { $eq: ["$$senderId", "$_id"] },
                    },
                  },
                  _id: { $ne: user._id },
                  isDeleted: { $ne: true },
                },
              },
              {
                $project: {
                  name: 1,
                  uniqueId: 1,
                  profileImage: 1,
                  country: 1,
                  isFake: 1,
                  isAdmin: 1,
                  currentFrame: 1,
                  vip: 1,
                  vipLevel: 1,
                  vipBadge: 1,
                },
              },
            ],
          },
        },
        {
          $unwind: {
            path: "$user",
            preserveNullAndEmptyArrays: false,
          },
        },
        {
          $lookup: {
            from: "chats",
            localField: "chat",
            foreignField: "_id",
            as: "chat",
          },
        },
        {
          $unwind: {
            path: "$chat",
            preserveNullAndEmptyArrays: true,
          },
        },
        {
          $addFields: {
            message: { $ifNull: ["$chat.message", ""] },
            messageType: { $ifNull: ["$chat.messageType", 0] },
            date: { $ifNull: ["$chat.date", ""] },
            createdAt: { $ifNull: ["$chat.createdAt", "$createdAt"] },
          }
        },
        {
          $addFields: {
            video: "",
          },
        },
        {
          $project: {
            _id: 0,
            video: 1,
            topic: "$_id",
            message: 1,
            messageType: 1,
            date: 1,
            createdAt: 1,
            userId: "$user._id",
            name: "$user.name",
            profileImage: "$user.profileImage",
            country: "$user.country",
            isFake: "$user.isFake",
            isAdmin: { $ifNull: ["$user.isAdmin", false] },
            currentFrame: { $ifNull: ["$user.currentFrame", ""] },
            vip: "$user.vip",
            vipLevel: "$user.vipLevel",
            vipBadge: "$user.vipBadge",
            intimacyLevel: { $ifNull: ["$intimacyLevel", 1] },
          },
        },
        { $sort: { createdAt: -1 } },
      ]),

      User.aggregate([
        {
          $match: {
            _id: { $ne: user._id, $nin: blockUser },
            isBlock: false,
            isDeleted: { $ne: true },
          },
        },
        { $limit: 30 },
        {
          $addFields: {
            topic: "",
            message: "Hello! Nice to meet you 😊",
            messageType: 0,
            chatDate: "",
            time: "1 hour ago",
            currentFrame: { $ifNull: ["$currentFrame", ""] },
          },
        },
        {
          $project: {
            _id: 0,
            topic: 1,
            message: 1,
            messageType: 1,
            date: 1,
            chatDate: 1,
            userId: "$_id",
            name: 1,
            profileImage: 1,
            country: 1,
            isFake: 1,
            isAdmin: 1,
            currentFrame: 1,
            vip: 1,
            vipLevel: 1,
            vipBadge: 1,
            time: 1,
            video: 1,
            createdAt: 1,
            intimacyLevel: { $literal: 1 },
          },
        },
      ]),
    ]);

    let now = dayjs();
    const realUserChatList = chatList.map((data) => ({
      ...data,
      time:
        now.diff(data.createdAt, "minute") === 0
          ? "Just Now"
          : now.diff(data.createdAt, "minute") <= 60 && now.diff(data.createdAt, "minute") >= 0
          ? now.diff(data.createdAt, "minute") + " minutes ago"
          : now.diff(data.createdAt, "hour") >= 24
          ? dayjs(data.createdAt).format("DD MM YYYY")
          : now.diff(data.createdAt, "hour") + " hour ago",
    }));

    // Filter real chats where userId is not self
    const filteredRealChats = realUserChatList.filter(
      (c) => c.userId && c.userId.toString() !== user._id.toString()
    );

    // Combine real chats with dynamic users (no duplicate userIds)
    const existingUserIds = new Set(filteredRealChats.map((c) => c.userId.toString()));
    const additionalUsers = fakeUserChatList.filter((f) => !existingUserIds.has(f.userId.toString()));

    const finalChatList = [...filteredRealChats, ...additionalUsers];

    return res.status(200).json({
      status: true,
      message: "Success",
      chatList: finalChatList,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error" });
  }
};
