const mongoose = require("mongoose");
const Relationship = require("./relationship.model");
const User = require("../user/user.model");

// Establish Relationship
exports.addRelationship = async (req, res) => {
  try {
    if (!req.user || !req.user._id) {
      return res.status(401).json({ status: false, message: "Authentication required" });
    }
    const { partnerId, type } = req.body;
    if (!partnerId || !mongoose.Types.ObjectId.isValid(partnerId)) {
      return res.status(400).json({ status: false, message: "Valid Partner ID is required" });
    }

    const user1 = req.user._id;
    const user2 = partnerId;
    if (String(user1) === String(user2)) {
      return res.status(400).json({ status: false, message: "Cannot create a relationship with yourself" });
    }

    const partner = await User.findById(user2).select("_id isDeleted").lean();
    if (!partner || partner.isDeleted) {
      return res.status(404).json({ status: false, message: "Partner user not found" });
    }

    const existing = await Relationship.findOne({
      $or: [
        { user1: user1, user2: user2 },
        { user1: user2, user2: user1 }
      ]
    });

    if (existing) {
      return res.status(200).json({ status: false, message: "Relationship already exists" });
    }

    const rel = new Relationship({
      user1,
      user2,
      type: type || "Bestie"
    });
    await rel.save();

    return res.status(200).json({ status: true, message: "Relationship established", data: rel });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};

// Get user relationships
exports.getRelationships = async (req, res) => {
  try {
    const userId = req.query.userId || req.user?._id;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }
    const relationships = await Relationship.find({
      $or: [{ user1: userId }, { user2: userId }]
    }).populate("user1", "name profileImage username uniqueId").populate("user2", "name profileImage username uniqueId");

    return res.status(200).json({ status: true, message: "Success", data: relationships });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
