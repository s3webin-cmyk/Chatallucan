const Relationship = require("./relationship.model");
const User = require("../user/user.model");

// Establish Relationship
exports.addRelationship = async (req, res) => {
  try {
    const { partnerId, type } = req.body;
    if (!partnerId) return res.status(200).json({ status: false, message: "Partner ID is required" });

    const user1 = req.user._id;
    const user2 = partnerId;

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
    const userId = req.query.userId || req.user._id;
    const relationships = await Relationship.find({
      $or: [{ user1: userId }, { user2: userId }]
    }).populate("user1", "name profileImage username uniqueId").populate("user2", "name profileImage username uniqueId");

    return res.status(200).json({ status: true, message: "Success", data: relationships });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message });
  }
};
