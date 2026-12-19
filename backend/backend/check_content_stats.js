const mongoose = require("mongoose");
const config = require("./config");

async function checkStats() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB");

    const Post = require("./server/post/post.model");
    const User = require("./server/user/user.model");

    const totalPosts = await Post.countDocuments();
    const realUserPosts = await Post.countDocuments({ isFake: { $ne: true } });
    const fakeUserPosts = await Post.countDocuments({ isFake: true });

    const totalUsers = await User.countDocuments();
    const realUsers = await User.countDocuments({ isFake: false });
    const fakeUsers = await User.countDocuments({ isFake: true });

    console.log("--- Content Statistics ---");
    console.log(`Total Posts: ${totalPosts}`);
    console.log(`Real User Posts: ${realUserPosts}`);
    console.log(`Fake User Posts: ${fakeUserPosts}`);
    console.log("--------------------------");
    console.log(`Total Users: ${totalUsers}`);
    console.log(`Real Users: ${realUsers}`);
    console.log(`Fake Users: ${fakeUsers}`);

    if (totalPosts > 0 && fakeUserPosts === 0) {
        console.log("WARNING: There are posts, but none are flagged as fake. Checking if posts belong to fake users...");
        const SamplePosts = await Post.find().limit(5).populate("userId");
        SamplePosts.forEach(p => {
            console.log(`Post ID: ${p._id}, User: ${p.userId?.name}, User isFake: ${p.userId?.isFake}`);
        });
    }

    process.exit(0);
  } catch (error) {
    console.error("Error checking stats:", error);
    process.exit(1);
  }
}

checkStats();
