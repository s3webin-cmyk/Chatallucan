const mongoose = require("mongoose");
require("dotenv").config({ path: "../.env" });

const mongoURI = process.env.MONGO_URI || "mongodb://127.0.0.1:27017/tindo";
const oldDomains = ["api.kklive.webintez.com", "kklive.webintez.com"];
const newDomain = "api.alivedream.in";

async function migrate() {
  try {
    console.log(`Connecting to MongoDB: ${mongoURI}`);
    await mongoose.connect(mongoURI);
    console.log("Connected successfully.");

    const Post = mongoose.model("Post", new mongoose.Schema({}, { strict: false }));
    const User = mongoose.model("User", new mongoose.Schema({}, { strict: false }));

    // 1. Update Posts
    console.log("Migrating Posts...");
    const posts = await Post.find({
      $or: [
        { postImage: { $regex: "webintez.com" } },
        { video: { $regex: "webintez.com" } }
      ]
    });

    console.log(`Found ${posts.length} posts to update.`);
    for (const post of posts) {
      let updatedPostImage = post.postImage;
      let updatedVideo = post.video;

      oldDomains.forEach(old => {
        if (updatedPostImage && updatedPostImage.includes(old)) {
          updatedPostImage = updatedPostImage.replace(old, newDomain).replace("http://", "https://");
        }
        if (updatedVideo && updatedVideo.includes(old)) {
          updatedVideo = updatedVideo.replace(old, newDomain).replace("http://", "https://");
        }
      });

      await Post.updateOne({ _id: post._id }, { 
        $set: { 
            postImage: updatedPostImage,
            video: updatedVideo
        } 
      });
    }

    // 2. Update Users
    console.log("Migrating Users...");
    const users = await User.find({
      $or: [
        { profileImage: { $regex: "webintez.com" } },
        { coverImage: { $regex: "webintez.com" } }
      ]
    });

    console.log(`Found ${users.length} users to update.`);
    for (const user of users) {
      let updatedProfileImage = user.profileImage;
      let updatedCoverImage = user.coverImage;

      oldDomains.forEach(old => {
        if (updatedProfileImage && updatedProfileImage.includes(old)) {
          updatedProfileImage = updatedProfileImage.replace(old, newDomain).replace("http://", "https://");
        }
        if (updatedCoverImage && updatedCoverImage.includes(old)) {
          updatedCoverImage = updatedCoverImage.replace(old, newDomain).replace("http://", "https://");
        }
      });

      await User.updateOne({ _id: user._id }, { 
        $set: { 
            profileImage: updatedProfileImage,
            coverImage: updatedCoverImage
        } 
      });
    }

    console.log("Migration complete!");
    process.exit(0);
  } catch (err) {
    console.error("Migration failed:", err);
    process.exit(1);
  }
}

migrate();
