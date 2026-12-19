const mongoose = require('mongoose');
const Post = require('./server/post/post.model');
const LiveUser = require('./server/liveUser/liveUser.model');
require('dotenv').config();

mongoose.connect(process.env.MONGO_URI || "mongodb://127.0.0.1:27017/tindo").then(async () => {
  const liveStreamCutoff = new Date(Date.now() - 24 * 60 * 60 * 1000);
  
  const highLive = await LiveUser.find({
    coin: { $gte: 0 },
    token: { $type: "string", $ne: "" },
    createdAt: { $gte: liveStreamCutoff }
  }).populate("userId");

  const highVideos = await Post.find({
    views: { $gte: 0 },
    isCollection: { $ne: true },
    video: { $type: "string", $ne: "", $ne: "null" }
  }).populate("userId").sort({ createdAt: -1 }).limit(20);

  let unifiedFeed = [];

  [...highLive].forEach(live => {
    unifiedFeed.push({
      _id: live._id,
      isLive: true,
    });
  });

  [...highVideos].forEach(post => {
    unifiedFeed.push({
      _id: post._id,
      video: post.video,
      isLive: false,
    });
  });

  console.log("Feed length: " + unifiedFeed.length);
  console.log(JSON.stringify(unifiedFeed, null, 2));
  process.exit(0);
});
