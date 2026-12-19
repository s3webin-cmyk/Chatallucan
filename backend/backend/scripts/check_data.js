const mongoose = require("mongoose");
const path = require("path");
require("dotenv").config({ path: path.join(__dirname, "../.env") });

const User = require("../server/user/user.model");
const Post = require("../server/post/post.model");

const MONGO_URI = process.env.MONGO_URI || "mongodb://localhost:27017/kklive";

async function checkData() {
  try {
    await mongoose.connect(MONGO_URI);
    console.log("Connected to MongoDB.");

    const postCount = await Post.countDocuments();
    console.log("Total Posts:", postCount);

    const fakePostCount = await Post.countDocuments({ isFake: true });
    console.log("Fake Posts:", fakePostCount);

    const posts = await Post.find().limit(5).populate("userId");
    console.log("Sample Posts (first 5):");
    posts.forEach(p => {
      console.log(`- ID: ${p._id}, User: ${p.userId ? p.userId.name : 'NULL'}, isFake: ${p.isFake}, createdAt: ${p.createdAt}`);
    });

    const aggregatePosts = await Post.aggregate([
      { $match: { userId: { $ne: null } } },
      { $lookup: { from: "users", localField: "userId", foreignField: "_id", as: "user" } },
      { $limit: 5 }
    ]);
    console.log("Aggregation test (match + lookup) count:", aggregatePosts.length);

    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}

checkData();
