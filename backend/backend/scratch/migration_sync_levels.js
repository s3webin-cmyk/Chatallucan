const mongoose = require("mongoose");
const config = require("../config");

const User = require("../server/user/user.model");
const { calculateLevel } = require("../util/levelConfig");

async function migrateLevels() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB for level sync migration...");

    const users = await User.find({}).lean();
    console.log(`Found ${users.length} users to sync.`);

    let updatedCount = 0;
    for (const user of users) {
      // Logic: Sync level to their SPENT coins as requested by user
      const correctLevel = calculateLevel(user.spentCoin || 0);
      
      if (user.level !== correctLevel) {
          await User.updateOne({ _id: user._id }, { $set: { level: correctLevel } });
          updatedCount++;
      }
    }

    console.log(`Migration complete. Updated levels for ${updatedCount} users.`);
    process.exit(0);
  } catch (error) {
    console.error("Migration failed:", error);
    process.exit(1);
  }
}

migrateLevels();
