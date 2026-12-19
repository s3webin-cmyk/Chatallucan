const mongoose = require("mongoose");
const config = require("./config");
const Post = require("./server/post/post.model");
const User = require("./server/user/user.model");
const LiveUser = require("./server/liveUser/liveUser.model");
const Block = require("./server/block/block.model");
const Follow = require("./server/follow/follow.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING).then(async () => {
    const loginUser = "67f67756f778a4a589dc2064"; // Sample userID or replace with a real one
    const loginUserId = new mongoose.Types.ObjectId(loginUser);
    
    const [blocked1, blocked2, followedIds] = await Promise.all([
      Block.find({ from: loginUserId }).distinct("to"),
      Block.find({ to: loginUserId }).distinct("from"),
      Follow.find({ from: loginUserId }).distinct("to")
    ]);
    const blockedIds = [...blocked1, ...blocked2].map(id => id.toString());

    const highVideos = await Post.find({
      userId: { $nin: blockedIds },
      video: { $exists: true, $ne: "" },
      views: { $gte: 0 },
      isCollection: { $ne: true }
    }).populate("userId").sort({ createdAt: -1 }).limit(20);

    const fakeUsers = await User.aggregate([
        { $match: { isFake: true, video: { $ne: null, $ne: "" } } },
        { $sample: { size: 15 } }
    ]);

    console.log(JSON.stringify({
        highVideosCount: highVideos.length,
        fakeUsersCount: fakeUsers.length,
        followedCount: followedIds.length,
        blockedCount: blockedIds.length,
        fakeUsers: fakeUsers.map(u => ({ name: u.name, video: u.video }))
    }, null, 2));

    process.exit(0);
}).catch(err => {
    console.error(err);
    process.exit(1);
});
