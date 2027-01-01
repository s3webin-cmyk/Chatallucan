const Follow = require("./follow.model");
const User = require("../user/user.model");
const Notification = require("../notification/notification.model");
const Block = require("../block/block.model");

const mongoose = require("mongoose");

const admin = require("../../util/privateKey");

exports.followRequest = async (req, res) => {
  try {
    if (!req.query.userFromId || !req.query.userToId) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.userFromId) || !mongoose.Types.ObjectId.isValid(req.query.userToId)) {
      return res.status(400).json({ status: false, message: "Invalid userFromId or userToId" });
    }
    if (req.user && String(req.query.userFromId) !== String(req.user._id)) {
      return res.status(403).json({ status: false, message: "Forbidden: cannot follow as another user." });
    }

    const userFromId = new mongoose.Types.ObjectId(req.query.userFromId);
    const userToId = new mongoose.Types.ObjectId(req.query.userToId);

    const [userFrom, userTo, followUser, followUser_] = await Promise.all([
      User.findById(userFromId),
      User.findById(userToId),
      Follow.findOne({
        $and: [{ from: userFromId }, { to: userToId }],
      }),
      Follow.findOne({
        $and: [{ to: userFromId }, { from: userToId }],
      }),
    ]);

    if (!userTo || !userFrom) {
      return res.status(200).json({ status: false, message: "User does not exists !" });
    }

    if (followUser) {
      await Follow.deleteOne({
        from: userFrom._id,
        to: userTo._id,
      });

      if (followUser_) {
        followUser_.friends = false;
        await followUser_.save();
      }

      return res.status(200).send({
        status: true,
        message: "UnFollow Successfully......! ",
        isFollow: false,
      });
    }

    //follow
    const followRequest = new Follow();
    followRequest.from = userFrom._id;
    followRequest.to = userTo._id;

    if (followUser_) {
      followRequest.friends = true;
      followUser_.friends = true;
      await followUser_.save();
    }

    await followRequest.save();

    res.status(200).json({
      status: true,
      message: "Follow Successfully......!",
      isFollow: true,
    });

    if (userTo.fcm_token !== null) {
      const adminPromise = await admin;

      const payload = {
        token: userTo.fcm_token,
        notification: {
          body: `${userFrom.name} Follow You`,
          title: userFrom.name,
          image: userFrom ? userFrom.profileImage : "",
        },
        data: {
          type: "ADMIN",
        },
      };

      try {
        const response = await adminPromise.messaging().send(payload);
        console.log("Successfully sent with response: ", response);

        const notification = new Notification();
        notification.receiverId = followRequest.to;
        notification.type = 0;
        notification.from = followRequest.from;
        notification.to = followRequest.to;
        notification.friends = followRequest.friends;
        notification.userId = followRequest.from;
        notification.title = userFrom.name;
        notification.message = `${userFrom.name} Follow You`;
        notification.image = userFrom.profileImage;
        await notification.save();
      } catch (error) {
        console.error("Error sending message:", error);
      }
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.showFriends = async (req, res) => {
  try {
    if (!req.query.userId || !req.query.type) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.userId)) {
      return res.status(400).json({
        status: false,
        message: "Invalid userId",
        userFollow: [],
      });
    }

    const userId = new mongoose.Types.ObjectId(req.query.userId);

    const [array1, array2] = await Promise.all([Block.find({ from: userId }).distinct("to"), Block.find({ to: userId }).distinct("from")]);

    const blockUser = [...array1, ...array2];

    var matchQuery, lookUp;
    if (req.query.type === "following") {
      matchQuery = { from: { $eq: new mongoose.Types.ObjectId(req.query.userId) } };
      lookUp = "to";
    } else if (req.query.type === "followers") {
      matchQuery = { to: { $eq: new mongoose.Types.ObjectId(req.query.userId) } };
      lookUp = "from";
    } else {
      return res.status(200).json({
        status: true,
        message: "Successfully Request Show......!",
        userFollow: [],
      });
    }

    const userFollow = await Follow.aggregate([
      {
        $match: matchQuery,
      },
      {
        $match: {
          $and: [{ from: { $nin: blockUser } }, { to: { $nin: blockUser } }],
        },
      },
      {
        $lookup: {
          from: "users",
          as: lookUp,
          localField: lookUp,
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: `$${lookUp}`,
          preserveNullAndEmptyArrays: true,
        },
      },
      {
        $project: {
          _id: 1,
          friends: 1,
          from: 1,
          to: 1,
          createdAt: 1,
          userId: `$${lookUp}._id`,
          totalViews: { $ifNull: [`$${lookUp}.totalViews`, 0] },
          name: { $ifNull: [`$${lookUp}.name`, "User"] },
          profileImage: { $ifNull: [`$${lookUp}.profileImage`, ""] },
          gender: { $ifNull: [`$${lookUp}.gender`, "male"] },
          age: { $ifNull: [`$${lookUp}.age`, 22] },
          level: { $ifNull: [`$${lookUp}.level`, 1] },
          uniqueId: { $ifNull: [`$${lookUp}.uniqueId`, ""] },
          isOnline: { $ifNull: [`$${lookUp}.isOnline`, false] },
        },
      },
    ]);

    return res.status(200).json({
      status: true,
      message: "Successfully Request Show......!",
      userFollow,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// [Backend]
exports.showList = async (req, res) => {
  try {
    if (!req.query.userId || !req.query.type) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.userId)) {
      return res.status(400).json({ status: false, message: "Invalid userId" });
    }
    if (req.query.type !== "following" && req.query.type !== "followers") {
      return res.status(400).json({ status: false, message: "Invalid type: must be following or followers" });
    }

    var matchQuery, lookUp, projectQuery;
    if (req.query.type === "following") {
      matchQuery = {
        $and: [{ from: { $eq: new mongoose.Types.ObjectId(req.query.userId) } }, { isBlock: false }],
      };
      lookUp = "to";
      projectQuery = {
        $project: {
          _id: 1,
          friends: 1,
          from: 1,
          userId: "$to._id",
          to: {
            _id: "$to._id",
            name: "$to.name",
            bio: "$to.bio",
            profileImage: "$to.profileImage",
            isOnline: "$to.isOnline",
            totalViews: { $ifNull: ["$to.totalViews", 0] },
            gender: "$to.gender",
            age: "$to.age",
            level: { $ifNull: ["$to.level", 1] },
            uniqueId: "$to.uniqueId",
          },
          name: "$to.name",
          bio: "$to.bio",
          profileImage: "$to.profileImage",
          isOnline: "$to.isOnline",
          totalViews: { $ifNull: ["$to.totalViews", 0] },
          gender: "$to.gender",
          age: "$to.age",
          level: { $ifNull: ["$to.level", 1] },
          uniqueId: "$to.uniqueId",
          createdAt: 1,
          post: { $size: "$post" },
          following: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.from", `$${lookUp}._id`],
                },
              },
            },
          },
          followers: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.to", `$${lookUp}._id`],
                },
              },
            },
          },
        },
      };
    } else if (req.query.type === "followers") {
      matchQuery = {
        $and: [{ to: { $eq: new mongoose.Types.ObjectId(req.query.userId) } }, { isBlock: false }],
      };
      lookUp = "from";
      projectQuery = {
        $project: {
          _id: 1,
          friends: 1,
          to: 1,
          userId: "$from._id",
          from: {
            _id: "$from._id",
            name: "$from.name",
            bio: "$from.bio",
            profileImage: "$from.profileImage",
            isOnline: "$from.isOnline",
            totalViews: { $ifNull: ["$from.totalViews", 0] },
            gender: "$from.gender",
            age: "$from.age",
            level: { $ifNull: ["$from.level", 1] },
            uniqueId: "$from.uniqueId",
          },
          name: "$from.name",
          bio: "$from.bio",
          profileImage: "$from.profileImage",
          isOnline: "$from.isOnline",
          totalViews: { $ifNull: ["$from.totalViews", 0] },
          gender: "$from.gender",
          age: "$from.age",
          level: { $ifNull: ["$from.level", 1] },
          uniqueId: "$from.uniqueId",
          createdAt: 1,
          post: { $size: "$post" },
          following: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.from", `$${lookUp}._id`],
                },
              },
            },
          },
          followers: {
            $size: {
              $filter: {
                input: "$follow",
                cond: {
                  $eq: ["$$this.to", `$${lookUp}._id`],
                },
              },
            },
          },
        },
      };
    }

    const userFollow = await Follow.aggregate([
      {
        $lookup: {
          from: "blocks",
          as: "isBlock",
          let: { from: "$from", to: "$to" },
          pipeline: [
            {
              $match: {
                $expr: {
                  $or: [
                    {
                      $and: [{ $eq: ["$$from", "$from"] }, { $eq: ["$$to", "$to"] }],
                    },
                    {
                      $and: [{ $eq: ["$$from", "$to"] }, { $eq: ["$$to", "$from"] }],
                    },
                  ],
                },
              },
            },
          ],
        },
      },
      {
        $addFields: {
          block: { $size: "$isBlock" },
        },
      },
      {
        $addFields: {
          isBlock: { $cond: [{ $gte: ["$block", 1] }, true, false] },
        },
      },
      {
        $match: matchQuery,
      },
      {
        $lookup: {
          from: "posts",
          as: "post",
          localField: lookUp,
          foreignField: "userId",
        },
      },
      {
        $lookup: {
          from: "follows",
          as: "follow",
          let: {
            fromId: `$${lookUp}`,
          },
          pipeline: [
            {
              $match: {
                $expr: {
                  $or: [{ $eq: ["$from", "$$fromId"] }, { $eq: ["$to", "$$fromId"] }],
                },
              },
            },
            {
              $lookup: {
                from: "blocks",
                as: "isBlock",
                let: { from: "$from", to: "$to" },
                pipeline: [
                  {
                    $match: {
                      $expr: {
                        $or: [
                          {
                            $and: [{ $eq: ["$$from", "$from"] }, { $eq: ["$$to", "$to"] }],
                          },
                          {
                            $and: [{ $eq: ["$$from", "$to"] }, { $eq: ["$$to", "$from"] }],
                          },
                        ],
                      },
                    },
                  },
                ],
              },
            },
            {
              $addFields: {
                block: { $size: "$isBlock" },
              },
            },
            {
              $addFields: {
                isBlock: { $cond: [{ $gte: ["$block", 1] }, true, false] },
              },
            },
            {
              $match: { isBlock: false },
            },
          ],
        },
      },
      {
        $lookup: {
          from: "users",
          as: lookUp,
          localField: lookUp,
          foreignField: "_id",
        },
      },
      {
        $unwind: {
          path: `$${lookUp}`,
          preserveNullAndEmptyArrays: true,
        },
      },

      projectQuery,
    ]);

    return res.status(200).json({
      status: true,
      message: "Successfully Request Show......!",
      userFollow,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.getInviteUsers = async (req, res) => {
  try {
    const { userId, type } = req.query;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }

    const currentUserId = new mongoose.Types.ObjectId(userId);
    const [b1, b2] = await Promise.all([
      Block.find({ from: currentUserId }).distinct("to"),
      Block.find({ to: currentUserId }).distinct("from"),
    ]);
    const blockedIdSet = new Set([...b1, ...b2].map((id) => id.toString()));
    const blockedOids = [...blockedIdSet]
      .filter((id) => mongoose.Types.ObjectId.isValid(id))
      .map((id) => new mongoose.Types.ObjectId(id));
    const isAllowedUser = (u) =>
      u != null &&
      u._id != null &&
      u.isDeleted !== true &&
      u.isBlock !== true &&
      !blockedIdSet.has(u._id.toString());

    let users = [];

    if (type === "followers") {
      const follows = await Follow.find({ to: currentUserId })
        .populate("from", "name profileImage image gender age uniqueId level isOnline isDeleted isBlock")
        .sort({ createdAt: -1 })
        .limit(50);
      users = follows.map((f) => f.from).filter(isAllowedUser);
    } else if (type === "friends") {
      const friends = await Follow.find({
        $or: [
          { from: currentUserId, friends: true },
          { to: currentUserId, friends: true },
        ],
      })
        .populate("from to", "name profileImage image gender age uniqueId level isOnline isDeleted isBlock")
        .sort({ updatedAt: -1 })
        .limit(50);

      const set = new Map();
      friends.forEach((f) => {
        const other = f.from && f.from._id.toString() !== currentUserId.toString() ? f.from : f.to;
        if (isAllowedUser(other) && other._id.toString() !== currentUserId.toString() && !set.has(other._id.toString())) {
          set.set(other._id.toString(), other);
        }
      });
      users = Array.from(set.values());
    }

    // If followers or friends tab is empty or for 'recently', fetch active users from DB
    if (type === "recently" || users.length === 0) {
      const recentUsers = await User.find({
        _id: { $ne: currentUserId, $nin: blockedOids },
        isDeleted: { $ne: true },
        isBlock: { $ne: true },
      })
        .select("name profileImage image gender age uniqueId level isOnline")
        .sort({ updatedAt: -1, createdAt: -1 })
        .limit(30);
      if (type === "recently") {
        users = recentUsers;
      } else if (users.length === 0) {
        users = recentUsers.slice(0, 10);
      }
    }

    const formatted = users.map((u) => ({
      _id: u._id,
      name: u.name || "User",
      profileImage: u.profileImage || u.image || "",
      gender: u.gender || "male",
      age: u.age || 24,
      uniqueId: u.uniqueId || "",
      level: u.level || 1,
      isOnline: u.isOnline || false,
    }));

    return res.status(200).json({
      status: true,
      message: "Success",
      users: formatted,
    });
  } catch (error) {
    console.error("getInviteUsers error:", error);
    return res.status(500).json({ status: false, message: error.message || "Server Error" });
  }
};

