const mongoose = require("mongoose");
const User = require("./server/user/user.model");
const config = require("./config");

async function seedTags() {
  try {
    await mongoose.connect(`mongodb://127.0.0.1:27017/Achat`, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB");

    // Add 'Official' to admins
    const admins = await User.find({
      $or: [{ isAdmin: true }, { isAppAdmin: true }, { email: { $regex: "^admin", $options: "i" } }]
    });

    let count = 0;
    for (let admin of admins) {
      if (!admin.tags) {
        admin.tags = [];
      }
      if (!admin.tags.includes("Official")) {
        admin.tags.push("Official");
        // We'll also just give them a "VIP" tag to test "all kinds of tags"
        if (!admin.tags.includes("VIP")) {
            admin.tags.push("VIP");
        }
        await admin.save();
        count++;
      }
    }
    console.log(`Updated ${count} admins with 'Official' tag.`);
    process.exit(0);
  } catch (error) {
    console.error("Error:", error);
    process.exit(1);
  }
}

seedTags();
