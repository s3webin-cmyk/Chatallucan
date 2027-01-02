const Chat = require("./chat.model");
const ChatTopic = require("../chatTopic/chatTopic.model");
const Block = require("../block/block.model");
const mongoose = require("mongoose");

//fs
const fs = require("fs");

//config
var config = require("../../config");

//create chat [with image,video,audio]
exports.store = async (req, res) => {
  try {
    const senderId = req.user ? String(req.user._id) : (req.body.senderId ? String(req.body.senderId).trim() : "");
    if (!req.body.topicId || !req.body.messageType || !senderId) {
      return res.status(400).json({ status: false, message: "Invalid details!!" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.body.topicId) || !mongoose.Types.ObjectId.isValid(senderId)) {
      return res.status(400).json({ status: false, message: "Invalid topicId or senderId!!" });
    }

    const chatTopic = await ChatTopic.findById(req.body.topicId).populate("senderId receiverId");
    if (!chatTopic) {
      return res.status(404).json({ status: false, message: "Topic not Exist!!" });
    }

    const topicSenderId = chatTopic.senderId?._id ? String(chatTopic.senderId._id) : String(chatTopic.senderId || "");
    const topicReceiverId = chatTopic.receiverId?._id ? String(chatTopic.receiverId._id) : String(chatTopic.receiverId || "");
    if (!req.admin && senderId !== topicSenderId && senderId !== topicReceiverId) {
      return res.status(403).json({ status: false, message: "Forbidden: not a participant in this chat topic." });
    }

    const peerId = senderId === topicSenderId ? topicReceiverId : topicSenderId;
    if (peerId && mongoose.Types.ObjectId.isValid(peerId)) {
      const isBlocked = await Block.exists({
        $or: [
          { from: senderId, to: peerId },
          { from: peerId, to: senderId },
        ],
      });
      if (isBlocked) {
        return res.status(403).json({ status: false, message: "Cannot send message: user is blocked." });
      }
    }

    // Send Image,Audio And Video Send In Chat
    const chat = new Chat();
    const files = req.files || {};

    chat.senderId = senderId;
    chat.topicId = chatTopic._id;
    chat.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    if (req.body.messageType == 2) {
      chat.messageType = 2;
      chat.message = "📸 Image";
      if (files.image && files.image[0]) {
        chat.image = config.baseURL + files.image[0].path;
      }
    } else if (req.body.messageType == 3) {
      chat.messageType = 3;
      chat.message = "📸 Video";
      if (files.video && files.video[0]) {
        chat.video = config.baseURL + files.video[0].path;
      }
    } else if (req.body.messageType == 4) {
      chat.messageType = 4;
      chat.message = "🎤 Audio";
      if (files.audio && files.audio[0]) {
        chat.audio = config.baseURL + files.audio[0].path;
      }
    } else {
      chat.messageType = Number(req.body.messageType) || 0;
      chat.message = req.body.message || "";
    }

    chatTopic.chat = chat._id;

    await Promise.all([chat.save(), chatTopic.save()]);

    return res.status(200).json({
      status: true,
      message: "Success",
      chat,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};

//get old chat
exports.getOldChat = async (req, res) => {
  try {
    const topicId = req.query.topicId ? String(req.query.topicId).trim() : "";
    if (!topicId || !mongoose.Types.ObjectId.isValid(topicId)) {
      return res.status(400).json({ status: false, message: "Valid topicId is required!" });
    }

    const chatTopic = await ChatTopic.findById(topicId).select("senderId receiverId").lean();
    if (!chatTopic) {
      return res.status(404).json({ status: false, message: "Topic not found!" });
    }

    if (req.user && !req.admin) {
      const uid = String(req.user._id);
      const isParticipant = String(chatTopic.senderId) === uid || String(chatTopic.receiverId) === uid;
      if (!isParticipant) {
        return res.status(403).json({ status: false, message: "Forbidden: not a participant in this chat topic." });
      }
    }

    const readerId = req.user ? String(req.user._id) : (req.query.userId ? String(req.query.userId).trim() : "");
    const isReaderParticipant = Boolean(
      readerId &&
      mongoose.Types.ObjectId.isValid(readerId) &&
      (String(chatTopic.senderId) === readerId || String(chatTopic.receiverId) === readerId)
    );

    if (isReaderParticipant) {
      const seenAt = new Date();
      const readRes = await Chat.updateMany(
        { topicId, senderId: { $ne: readerId }, isRead: false },
        { $set: { isRead: true, seenAt } }
      );
      if (readRes?.modifiedCount > 0 && global.io) {
        const peerId = String(chatTopic.senderId) === readerId
          ? String(chatTopic.receiverId)
          : String(chatTopic.senderId);
        const seenPayload = {
          topicId,
          seenBy: readerId,
          seenAt: seenAt.toISOString(),
        };
        global.io.in(topicId).emit("chatSeen", seenPayload);
        if (peerId) {
          global.io.to(peerId).except(topicId).emit("chatSeen", seenPayload);
        }
      }
    }

    const start = Math.max(0, parseInt(req.query.start, 10) || 0);
    const rawLimit = parseInt(req.query.limit, 10);
    const limit = Number.isFinite(rawLimit) && rawLimit > 0 ? Math.min(rawLimit, 100) : 20;

    const chat = await Chat.find({ topicId })
      .sort({ createdAt: 1 })
      .skip(start)
      .limit(limit);

    if (!chat) {
      return res.status(200).json({ status: false, message: "No data found!" });
    }

    return res.status(200).json({ status: true, message: "Success", chat });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

//delete Chat
exports.deleteChat = async (req, res) => {
  try {
    if (!req.query.chatId) {
      return res.status(200).json({ status: false, message: "ChatId is required!!" });
    }

    const chat = await Chat.findById(req.query.chatId);
    if (!chat) {
      return res.status(200).json({ status: false, message: "Chat does not exist!!" });
    }

    const chatTopic = await ChatTopic.findById(chat.topicId);

    if (chat.messageType === 0) {
      if (fs.existsSync(chat.image)) {
        fs.unlinkSync(chat.image);
      }
    } else if (chat.messageType === 1) {
      if (fs.existsSync(chat.video)) {
        fs.unlinkSync(chat.video);
      }
    } else if (chat.messageType === 2) {
      if (fs.existsSync(chat.audio)) {
        fs.unlinkSync(chat.audio);
      }
    }

    await chat.deleteOne();

    if (chatTopic && chatTopic.chat.toString() === req.query.chatId.toString()) {
      const newChat = await Chat.findOne({ topicId: chatTopic._id }).sort({ createdAt: -1 });
      if (newChat) {
        chatTopic.chat = newChat._id;
      }

      await chatTopic.save();
    }

    return res.status(200).json({ status: true, message: "Success!!" });
  } catch (error) {
    return res.status(500).json({
      status: false,
      error: error.message || "Internal Server Error!!",
    });
  }
};
