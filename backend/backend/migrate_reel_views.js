const mongoose = require("mongoose");
const config = require("./config");
const User = require("./server/user/user.model");
const Post = require("./server/post/post.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING, {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const db = mongoose.connection;
db.on("error", console.error.bind(console, "connection error:"));
db.once("open", async () => {
  console.log("Connected to MongoDB");

  try {
    const users = await User.find({});
    console.log(`Processing ${users.length} users...`);

    for (const user of users) {
      // Find all reel posts for this user
      const reelPosts = await Post.find({ userId: user._id, video: { $ne: null } });
      
      let totalReelViews = 0;
      reelPosts.forEach((post) => {
        totalReelViews += (post.views || 0);
      });

      let tier = "none";
      if (totalReelViews >= 100000) {
        tier = "gold";
      } else if (totalReelViews >= 10000) {
        tier = "blue";
      } else if (totalReelViews >= 1000) {
        tier = "ash";
      }

      user.totalReelViews = totalReelViews;
      user.verificationTier = tier;
      await user.save();
      
      console.log(`User ${user.name} updated: ${totalReelViews} Reel views -> Tier: ${tier}`);
    }

    console.log("Migration completed successfully!");
    process.exit(0);
  } catch (error) {
    console.error("Migration failed:", error);
    process.exit(1);
  }
});
