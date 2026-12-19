const mongoose = require('mongoose');
const Post = require('./server/post/post.model');
require('dotenv').config();

mongoose.connect(process.env.MONGODB_URL || "mongodb://localhost:27017/kklive").then(async () => {
  const posts = await Post.find({ video: { $ne: null, $ne: "", $ne: "null" } }).select("video isFake createdAt").lean();
  console.log("Total posts with video: " + posts.length);
  process.exit(0);
});
