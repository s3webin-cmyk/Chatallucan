const mongoose = require("mongoose");
const config = require("./config");
const User = require("./server/user/user.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING);

const videoFiles = [
  "storage/alice_fixed.mp4",
  "storage/1773729369205WhatsApp-Video-2026-03-15-at-12.02.43.mp4",
  "storage/17730387707566003998-uhd_2160_3840_30fps.mp4",
  "storage/diana_fixed.mp4",
  "storage/1774006787588WhatsApp-Video-2026-03-15-at-12.03.28.mp4",
  "storage/17728862568746003998-uhd_2160_3840_30fps.mp4",
  "storage/charlie_fixed.mp4",
  "storage/bob_fixed.mp4"
];

async function seedFakeVideos() {
  try {
    // Find all users who are marked as fake
    const fakeUsers = await User.find({ isFake: true });
    console.log(`Updating ${fakeUsers.length} total fake users...`);
    
    for (let i = 0; i < fakeUsers.length; i++) {
        const user = fakeUsers[i];
        const videoIndex = i % videoFiles.length;
        user.video = videoFiles[videoIndex];
        
        // Ensure they have realistic coins
        user.coin = Math.floor(Math.random() * 45000) + 15000;
        
        // Ensure they have a country
        const countries = ["USA", "India", "UK", "Canada", "Australia", "Germany", "France", "Japan"];
        if (!user.country || user.country === "") {
            user.country = countries[Math.floor(Math.random() * countries.length)];
        }
        
        // Set them as "online" for better discoverability
        user.isOnline = true;
        
        await user.save();
    }
    
    console.log("All fake users have been robustly seeded!");
    process.exit(0);
  } catch (err) {
    console.error("Error seeding fake users:", err);
    process.exit(1);
  }
}

seedFakeVideos();
