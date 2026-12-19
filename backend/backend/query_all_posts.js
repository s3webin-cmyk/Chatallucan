const mongoose = require('mongoose');
const Post = require('./server/post/post.model');
require('dotenv').config();

mongoose.connect(process.env.MONGO_URI || "mongodb://127.0.0.1:27017/tindo").then(async () => {
  const count = await Post.countDocuments({});
  const videoCount = await Post.countDocuments({ video: { $ne: null, $ne: "", $ne: "null" } });
  console.log("Total posts: " + count);
  console.log("Total video posts: " + videoCount);
  process.exit(0);
});
