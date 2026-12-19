const Family = require("./family.model");
const User = require("../user/user.model");
const History = require("../history/history.model");

// Create Family (Costs 30 Diamonds)
exports.createFamily = async (req, res) => {
  try {
    const { userId, name, announcement, country, bio } = req.body;

    if (!userId || !name) {
      return res.status(200).json({ status: false, message: "User ID and Family name are required!" });
    }

    const user = await User.findById(userId);
    if (!user) {
      return res.status(200).json({ status: false, message: "User does not exist!" });
    }

    // Check diamond balance (30 diamonds required)
    const currentDiamonds = user.diamond || 0;
    if (currentDiamonds < 30) {
      return res.status(200).json({
        status: false,
        message: `You need 30 Diamonds to create a family! Current balance: ${currentDiamonds} Diamonds.`
      });
    }

    // Check if user is already in a family
    const existingFamily = await Family.findOne({ "members.userId": user._id });
    if (existingFamily) {
      return res.status(200).json({
        status: false,
        message: "You are already a member or owner of a family!"
      });
    }

    // Deduct 30 diamonds
    user.diamond = currentDiamonds - 30;
    await user.save();

    // Create Family
    const family = new Family();
    family.name = name.trim();
    family.bio = bio || announcement || "";
    family.announcement = announcement || bio || "";
    family.country = country || "India";
    family.image = req.file ? req.file.path : (req.body.image || null);
    family.ownerId = user._id;
    family.members = [
      {
        userId: user._id,
        role: "owner",
        joinedAt: new Date()
      }
    ];
    family.diamondsSpent = 30;
    family.level = 1;
    family.maxMembers = 50;

    // Create Transaction History
    const history = new History();
    history.userId = user._id;
    history.diamond = 30;
    history.type = 6; // 6: Family Creation
    history.isIncome = false;
    history.date = new Date().toLocaleString("en-US", { timeZone: "Asia/Kolkata" });

    await Promise.all([family.save(), history.save()]);

    return res.status(200).json({
      status: true,
      message: "Family created successfully!",
      remainingDiamonds: user.diamond,
      family
    });
  } catch (error) {
    console.error("createFamily error:", error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Get My Family
exports.getMyFamily = async (req, res) => {
  try {
    if (!req.query.userId) {
      return res.status(200).json({ status: false, message: "userId is required!" });
    }

    const family = await Family.findOne({ "members.userId": req.query.userId })
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVIP");

    if (!family) {
      return res.status(200).json({ status: false, message: "You are not in any family!", family: null });
    }

    return res.status(200).json({
      status: true,
      message: "Success!",
      family
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Get All Families (with Filters: hot, new, country)
exports.getFamilies = async (req, res) => {
  try {
    const { type, country } = req.query;
    let query = {};

    if (country && country !== "All" && country !== "Global") {
      query.country = new RegExp(`^${country}$`, "i");
    }

    let sort = { totalStars: -1, createdAt: -1 };
    if (type === "new") {
      sort = { createdAt: -1 };
    } else if (type === "hot") {
      sort = { "members.length": -1, totalStars: -1 };
    }

    const families = await Family.find(query)
      .populate("ownerId", "name profileImage image uniqueId")
      .sort(sort)
      .limit(50);

    const formatted = families.map((f) => ({
      _id: f._id,
      name: f.name,
      image: f.image || (f.ownerId ? f.ownerId.image || f.ownerId.profileImage : null),
      announcement: f.announcement || f.bio,
      country: f.country || "India",
      level: f.level || 1,
      totalStars: f.totalStars || 0,
      memberCount: f.members ? f.members.length : 1,
      maxMembers: f.maxMembers || 50,
      memberUserIds: (f.members || []).map((m) => (m.userId ? m.userId.toString() : "")).filter(Boolean),
      owner: f.ownerId
        ? {
            _id: f.ownerId._id,
            name: f.ownerId.name,
            image: f.ownerId.image || f.ownerId.profileImage
          }
        : null
    }));

    return res.status(200).json({
      status: true,
      message: "Success!",
      families: formatted
    });
  } catch (error) {
    console.error("getFamilies error:", error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Join Family (supports switchFamily=true to leave old family cleanly and join new one)
exports.joinFamily = async (req, res) => {
  try {
    const { userId, familyId, switchFamily } = req.body;
    if (!userId || !familyId) {
      return res.status(200).json({ status: false, message: "User ID and Family ID are required!" });
    }

    const [user, family] = await Promise.all([
      User.findById(userId),
      Family.findById(familyId)
    ]);

    if (!user || !family) {
      return res.status(200).json({ status: false, message: "User or Family not found!" });
    }

    const existingFamily = await Family.findOne({ "members.userId": user._id });
    if (existingFamily) {
      if (existingFamily._id.toString() === family._id.toString()) {
        const populatedSame = await Family.findById(family._id)
          .populate("ownerId", "name profileImage uniqueId image level")
          .populate("members.userId", "name profileImage uniqueId image diamond level isVIP");
        return res.status(200).json({
          status: true,
          alreadyMember: true,
          message: "You are already a member of this family!",
          family: populatedSame
        });
      }

      if (switchFamily === true || switchFamily === "true") {
        existingFamily.members = (existingFamily.members || []).filter(
          (m) => m.userId && m.userId.toString() !== user._id.toString()
        );
        if (existingFamily.members.length === 0) {
          await Family.findByIdAndDelete(existingFamily._id);
        } else {
          if (existingFamily.ownerId && existingFamily.ownerId.toString() === user._id.toString()) {
            existingFamily.ownerId = existingFamily.members[0].userId;
            existingFamily.members[0].role = "owner";
          }
          await existingFamily.save();
        }
      } else {
        return res.status(200).json({
          status: false,
          alreadyInOtherFamily: true,
          currentFamilyId: existingFamily._id,
          currentFamilyName: existingFamily.name,
          message: `You are already a member of ${existingFamily.name}!`
        });
      }
    }

    if (family.members.length >= (family.maxMembers || 50)) {
      return res.status(200).json({ status: false, message: "This family is already at full capacity!" });
    }

    family.members.push({
      userId: user._id,
      role: "member",
      joinedAt: new Date()
    });

    await family.save();

    const populatedFamily = await Family.findById(family._id)
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVIP");

    return res.status(200).json({
      status: true,
      message: "Joined family successfully!",
      family: populatedFamily
    });
  } catch (error) {
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!"
    });
  }
};

// Leave current family
exports.leaveFamily = async (req, res) => {
  try {
    const { userId, familyId } = req.body;
    if (!userId) {
      return res.status(200).json({ status: false, message: "userId is required!" });
    }

    const query = familyId
      ? { _id: familyId, "members.userId": userId }
      : { "members.userId": userId };
    const family = await Family.findOne(query);
    if (!family) {
      return res.status(200).json({ status: false, message: "You are not a member of any family." });
    }

    family.members = (family.members || []).filter(
      (m) => m.userId && m.userId.toString() !== userId.toString()
    );

    if (family.members.length === 0) {
      await Family.findByIdAndDelete(family._id);
    } else {
      if (family.ownerId && family.ownerId.toString() === userId.toString()) {
        family.ownerId = family.members[0].userId;
        family.members[0].role = "owner";
      }
      await family.save();
    }

    return res.status(200).json({ status: true, message: "Left family successfully!" });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};

// Get populated family details + members
exports.getFamilyDetails = async (req, res) => {
  try {
    const familyId = req.query.familyId || req.params.familyId;
    if (!familyId) {
      return res.status(200).json({ status: false, message: "familyId is required!" });
    }
    const family = await Family.findById(familyId)
      .populate("ownerId", "name profileImage uniqueId image level")
      .populate("members.userId", "name profileImage uniqueId image diamond level isVIP");
    if (!family) {
      return res.status(200).json({ status: false, message: "Family not found!" });
    }
    return res.status(200).json({ status: true, family });
  } catch (error) {
    return res.status(500).json({ status: false, message: error.message || "Internal Server Error!" });
  }
};
