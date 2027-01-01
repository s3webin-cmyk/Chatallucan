const Story = require("./story.model");
const User = require("../user/user.model");
const Follow = require("../follow/follow.model");
const Block = require("../block/block.model");
const { baseURL } = require("../../config");
const mongoose = require("mongoose");
const fs = require("fs");

// Create Story
exports.createStory = async (req, res) => {
    try {
        if (!req.body.userId) {
            return res.status(200).json({ status: false, message: "Invalid Details" });
        }
        if (!req.files || (!req.files.image && !req.files.video)) {
            return res.status(200).json({ status: false, message: "Please upload a photo or video for the status/story" });
        }

        const user = await User.findById(req.body.userId);
        if (!user) {
            return res.status(200).json({ status: false, message: "User does not exists !" });
        }

        const story = new Story();
        story.userId = req.body.userId;
        if (req.files && req.files.image) {
            story.image = baseURL + req.files.image[0].path;
        }
        if (req.files && req.files.video) {
            story.video = baseURL + req.files.video[0].path;
        }
        if (req.body.musicTitle) {
            story.musicTitle = req.body.musicTitle;
        }
        if (req.body.musicUrl) {
            story.musicUrl = req.body.musicUrl;
        }
        if (req.files && req.files.audio) {
            story.musicUrl = baseURL + req.files.audio[0].path;
        }

        await story.save();

        return res.status(200).json({
            status: true,
            message: "Story Uploaded Successfully!",
            story,
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Get Stories (Following + Mine)
exports.getStories = async (req, res) => {
    try {
        if (!req.query.userId || !mongoose.Types.ObjectId.isValid(req.query.userId)) {
            return res.status(400).json({ status: false, message: "Valid User Id is required!" });
        }

        const userId = new mongoose.Types.ObjectId(req.query.userId);

        // Get following user IDs
        const following = await Follow.find({ from: userId }).distinct("to");

        // Get blocked users to exclude
        const [array1, array2] = await Promise.all([
            Block.find({ from: userId }).distinct("to"),
            Block.find({ to: userId }).distinct("from"),
        ]);
        const blockUser = [...array1, ...array2];

        const twentyFourHoursAgo = new Date(Date.now() - 24 * 60 * 60 * 1000);

        const stories = await Story.aggregate([
            {
                $match: {
                    userId: { $nin: blockUser },
                    createdAt: { $gte: twentyFourHoursAgo },
                },
            },
            {
                $sort: { createdAt: -1 },
            },
            {
                $lookup: {
                    from: "users",
                    localField: "userId",
                    foreignField: "_id",
                    as: "user",
                },
            },
            {
                $unwind: "$user",
            },
            {
                $group: {
                    _id: "$userId",
                    name: { $first: "$user.name" },
                    profileImage: { $first: "$user.profileImage" },
                    stories: {
                        $push: {
                            _id: "$_id",
                            image: "$image",
                            video: "$video",
                            musicTitle: "$musicTitle",
                            musicUrl: "$musicUrl",
                            viewers: "$viewers",
                            createdAt: "$createdAt",
                        },
                    },
                },
            },
            {
                $project: {
                    _id: 1,
                    name: 1,
                    profileImage: 1,
                    stories: 1,
                },
            },
        ]);

        // Sort so user's own stories are first, then followings, then others
        const followingStrings = following.map(id => id.toString());
        stories.sort((a, b) => {
            const aId = a._id.toString();
            const bId = b._id.toString();
            if (aId === req.query.userId) return -1;
            if (bId === req.query.userId) return 1;
            const aIsFollowing = followingStrings.includes(aId);
            const bIsFollowing = followingStrings.includes(bId);
            if (aIsFollowing && !bIsFollowing) return -1;
            if (!aIsFollowing && bIsFollowing) return 1;
            return 0;
        });

        return res.status(200).json({
            status: true,
            message: "Stories retrieved successfully!",
            stories,
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// View Story
exports.viewStory = async (req, res) => {
    try {
        if (!req.body.userId || !req.body.storyId) {
            return res.status(200).json({ status: false, message: "Invalid Details" });
        }

        const story = await Story.findById(req.body.storyId);
        if (!story) {
            return res.status(200).json({ status: false, message: "Story not found!" });
        }

        if (!story.viewers.includes(req.body.userId)) {
            story.viewers.push(req.body.userId);
            await story.save();
        }

        return res.status(200).json({
            status: true,
            message: "Story viewed successfully!",
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};

// Delete Story
exports.deleteStory = async (req, res) => {
    try {
        if (!req.query.storyId) {
            return res.status(200).json({ status: false, message: "Story Id is required!" });
        }

        const story = await Story.findById(req.query.storyId);
        if (!story) {
            return res.status(200).json({ status: false, message: "Story not found!" });
        }

        // Delete files
        if (story.image) {
            const imagePath = story.image.split("storage")[1];
            if (imagePath && fs.existsSync("storage" + imagePath)) {
                fs.unlinkSync("storage" + imagePath);
            }
        }
        if (story.video) {
            const videoPath = story.video.split("storage")[1];
            if (videoPath && fs.existsSync("storage" + videoPath)) {
                fs.unlinkSync("storage" + videoPath);
            }
        }

        await Story.deleteOne({ _id: story._id });

        return res.status(200).json({
            status: true,
            message: "Story deleted successfully!",
        });
    } catch (error) {
        console.log(error);
        return res.status(500).json({ status: false, error: error.message || "Server Error" });
    }
};
