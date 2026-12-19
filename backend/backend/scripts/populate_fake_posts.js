const mongoose = require("mongoose");
const path = require("path");
require("dotenv").config({ path: path.join(__dirname, "../.env") });

// Models
const User = require("../server/user/user.model");
const Post = require("../server/post/post.model");

const MONGO_URI = process.env.MONGO_URI || "mongodb://localhost:27017/kklive";

async function populateFakePosts() {
  try {
    console.log("Connecting to MongoDB...");
    await mongoose.connect(MONGO_URI);
    console.log("Connected successfully.");

    const fakeUsers = await User.find({ isFake: true });
    console.log(`Found ${fakeUsers.length} fake users.`);

    if (fakeUsers.length === 0) {
      console.log("No fake users found. Please create some fake users first.");
      process.exit(0);
    }

    const sampleImages = [
      "https://images.unsplash.com/photo-1503023345310-bd7c1de61c7d",
      "https://images.unsplash.com/photo-1544005313-94ddf0286df2",
      "https://images.unsplash.com/photo-1506794778202-cad84cf45f1d",
      "https://images.unsplash.com/photo-1531746020798-e6953c6e8e04",
      "https://images.unsplash.com/photo-1521119989659-a83eee488004",
    ];

    const sampleVideos = [
      "http://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4",
      "http://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4",
      "http://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4",
      "http://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4",
    ];

    const descriptions = [
      "Loving this new live stream app! 🚀",
      "Check out my latest video! #fun #live",
      "Stay positive and keep streaming. ✨",
      "Hello world! I'm live now. Join me!",
      "Life is beautiful. Enjoy every moment. ❤️",
    ];

    let postCount = 0;
    for (const user of fakeUsers) {
      // Create 2 posts for each fake user
      for (let i = 0; i < 2; i++) {
        const isVideo = Math.random() > 0.5;
        const post = new Post({
          userId: user._id,
          description: descriptions[Math.floor(Math.random() * descriptions.length)],
          postImage: sampleImages[Math.floor(Math.random() * sampleImages.length)],
          video: isVideo ? sampleVideos[Math.floor(Math.random() * sampleVideos.length)] : null,
          isFake: true,
          date: new Date().toISOString(),
        });

        await post.save();
        postCount++;
      }
    }

    console.log(`Successfully created ${postCount} fake posts.`);
    process.exit(0);
  } catch (err) {
    console.error("Error populating posts:", err);
    process.exit(1);
  }
}

populateFakePosts();
