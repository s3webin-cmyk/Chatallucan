const User = require("../user/user.model");
const Block = require("./block.model");

const mongoose = require("mongoose");

exports.blockUser = async (req, res) => {
  try {
    if (!req.query.from || !req.query.to) {
      return res.status(200).json({ status: false, message: "Invalid Details" });
    }
    if (!mongoose.Types.ObjectId.isValid(req.query.from) || !mongoose.Types.ObjectId.isValid(req.query.to)) {
      return res.status(400).json({ status: false, message: "Invalid user ID" });
    }

    const actorId = req.user
      ? String(req.user._id)
      : (req.admin ? String(req.admin._id) : (req.query.actorId || req.body?.actorId || "").toString().trim());
    if (!req.admin && !actorId) {
      return res.status(401).json({ status: false, message: "actorId is required" });
    }
    const roomHostId = String(req.query.from);
    // Enforce Room Owner-only block/unblock unless authenticated admin
    if (!req.admin && actorId !== roomHostId) {
      const existingCheck = await Block.findOne({ from: req.query.from, to: req.query.to });
      if (existingCheck) {
        return res.status(403).json({
          status: false,
          message: "Only the Room Owner can remove a kicked/blocked person!",
        });
      }
      return res.status(403).json({
        status: false,
        message: "Forbidden: cannot block on behalf of another user.",
      });
    }

    const [userFrom, userTo] = await Promise.all([User.findById(req.query.from), User.findById(req.query.to)]);

    if (!userTo || !userFrom) {
      return res.status(200).json({ status: false, message: "User does not exists !" });
    }

    if (userFrom && userTo) {
      const blockUser = await Block.findOne({
        $and: [{ from: userFrom._id }, { to: userTo._id }],
      });

      if (blockUser) {
        const [data, blockUser_] = await Promise.all([
          Block.deleteOne({
            from: userFrom._id,
            to: userTo._id,
          }),

          Block.findOne({
            $and: [{ to: userFrom._id }, { from: userTo._id }],
          }),
        ]);

        if (blockUser_) {
          blockUser_.friends = false;
          await blockUser_.save();
        }

        return res.status(200).send({
          status: true,
          message: "Unblock Successfully......! ",
          isBlock: false,
        });
      }

      const blockUser_ = await Block.findOne({
        $and: [{ to: userFrom._id }, { from: userTo._id }],
      });

      const blockRequest = new Block();
      blockRequest.from = userFrom._id;
      blockRequest.to = userTo._id;

      if (blockUser_) {
        blockRequest.friends = true;
        blockUser_.friends = true;
        await blockUser_.save();
      }

      await blockRequest.save();

      return res.status(200).json({
        status: true,
        message: "Block Successfully......!",
        isBlock: true,
      });
    }
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

exports.showBlockUser = async (req, res) => {
  try {
    if (!req.query.userId || !mongoose.Types.ObjectId.isValid(req.query.userId)) {
      return res.status(400).json({ status: false, message: "Invalid Details" });
    }

    const userId = new mongoose.Types.ObjectId(req.query.userId);

    const [user, block] = await Promise.all([
      User.findById(userId),
      Block.aggregate([
        {
          $match: { from: userId },
        },
        {
          $lookup: {
            from: "users",
            as: "to",
            let: { userId: "$to" },
            pipeline: [
              {
                $match: { $expr: { $eq: ["$$userId", "$_id"] } },
              },
            ],
          },
        },
        {
          $unwind: {
            path: "$to",
            preserveNullAndEmptyArrays: true,
          },
        },
        {
          $project: {
            _id: 1,
            from: 1,
            to: "$to._id",
            profileImage: "$to.profileImage",
            name: "$to.name",
            uniqueId: "$to.uniqueId",
            gender: "$to.gender",
            age: "$to.age",
            isFake: "$to.isFake",
          },
        },
      ]),
    ]);

    if (!user) {
      return res.status(200).json({ status: false, message: "postId Doesn't Match" });
    }

    return res.status(200).json({
      status: true,
      message: "Success",
      block,
    });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
