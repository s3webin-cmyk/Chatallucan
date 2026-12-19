const mongoose = require("mongoose");
const config = require("../config");

const collectionsToRetain = [
  "admins",
  "stockrequests",
  "salaries",
  "coinsells",
  "withdraws",
  "settings",
  "coinplans",
  "vipplans",
  "flags",
  "gifts",
  "banners",
  "musics",
  "logins"
];

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");
    const db = mongoose.connection.db;

    console.log("=== RETAINED COLLECTION COUNTS ===");
    for (const name of collectionsToRetain) {
      try {
        const count = await db.collection(name).countDocuments();
        console.log(`- ${name}: ${count}`);
      } catch (e) {
        console.log(`- ${name}: not found or empty`);
      }
    }

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}
run();
