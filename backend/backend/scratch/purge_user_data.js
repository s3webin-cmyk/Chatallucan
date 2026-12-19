const mongoose = require("mongoose");
const config = require("../config");

const collectionsToPurge = [
  "users",
  "posts",
  "follows",
  "usergifts",
  "messagerequests",
  "verificationrequests",
  "chattopics",
  "notifications",
  "histories",
  "likes",
  "comments",
  "liveviews",
  "redeems",
  "livestreaminghistories",
  "liveusers",
  "stories",
  "reports",
  "chats",
  "blocks",
  "withdrawrequests",
  "pkbattles",
  "families"
];

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const db = mongoose.connection.db;

    console.log("=== COLLECTION COUNTS BEFORE PURGE ===");
    for (const name of collectionsToPurge) {
      try {
        const count = await db.collection(name).countDocuments();
        console.log(`- ${name}: ${count}`);
      } catch (e) {
        console.log(`- ${name}: not found or empty`);
      }
    }

    console.log("\n=== PURGING COLLECTIONS ===");
    for (const name of collectionsToPurge) {
      try {
        const res = await db.collection(name).deleteMany({});
        console.log(`- ${name}: Deleted ${res.deletedCount} documents`);
      } catch (e) {
        console.log(`- ${name}: Error clearing: ${e.message}`);
      }
    }

    console.log("\n=== COLLECTION COUNTS AFTER PURGE ===");
    let allEmpty = true;
    for (const name of collectionsToPurge) {
      try {
        const count = await db.collection(name).countDocuments();
        console.log(`- ${name}: ${count}`);
        if (count > 0) allEmpty = false;
      } catch (e) {
        console.log(`- ${name}: 0 (collection removed)`);
      }
    }

    if (allEmpty) {
      console.log("\nVERIFICATION SUCCESS: All user and user-generated collections are now empty!");
    } else {
      console.error("\nVERIFICATION FAILURE: Some user collections still contain documents!");
    }

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error("Purge script failed:", err);
    process.exit(1);
  }
}

run();
