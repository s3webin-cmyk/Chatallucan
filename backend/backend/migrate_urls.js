/**
 * URL Migration Script
 * Replaces old domain https://kklive.webintez.com/ with new domain https://api.alivedream.in/
 * across all relevant MongoDB collections
 */

const mongoose = require("mongoose");
require("dotenv").config();

const OLD_URL = "https://kklive.webintez.com/";
const NEW_URL = "https://api.alivedream.in/";

const MONGO_URI = process.env.MONGO_URI || "mongodb://127.0.0.1:27017/tindo";

// Collections and their URL fields to migrate
const MIGRATIONS = [
  {
    collection: "verificationrequests",
    fields: ["documentImage", "selfieImage"],
  },
  {
    collection: "posts",
    fields: ["postImage", "video"],
  },
  {
    collection: "users",
    fields: ["profileImage", "thumbnail"],
  },
  {
    collection: "gifts",
    fields: ["image"],
  },
  {
    collection: "notifications",
    fields: ["image"],
  },
];

async function migrateField(collection, field) {
  const regex = new RegExp(OLD_URL.replace(/\//g, "\\/"), "g");
  
  const docs = await collection.find({ [field]: { $regex: OLD_URL, $options: "i" } }).project({ [field]: 1 }).toArray();
  
  if (docs.length === 0) {
    console.log(`  ✓ ${field}: No old URLs found`);
    return 0;
  }

  let updated = 0;
  for (const doc of docs) {
    if (doc[field] && typeof doc[field] === "string" && doc[field].includes(OLD_URL)) {
      const newValue = doc[field].replace(new RegExp(OLD_URL.replace(/\//g, "/"), "g"), NEW_URL);
      await collection.updateOne({ _id: doc._id }, { $set: { [field]: newValue } });
      updated++;
    }
  }

  console.log(`  ✓ ${field}: Updated ${updated} of ${docs.length} documents`);
  return updated;
}

async function run() {
  console.log(`\n🔗 Connecting to MongoDB: ${MONGO_URI}`);
  await mongoose.connect(MONGO_URI);
  console.log("✅ Connected!\n");
  console.log(`🔄 Migrating URLs from: ${OLD_URL}`);
  console.log(`                    to: ${NEW_URL}\n`);

  let totalUpdated = 0;

  for (const { collection: collectionName, fields } of MIGRATIONS) {
    console.log(`📦 ${collectionName}:`);
    const collection = mongoose.connection.collection(collectionName);
    
    for (const field of fields) {
      const count = await migrateField(collection, field);
      totalUpdated += count;
    }
  }

  console.log(`\n✅ Migration complete! Total documents updated: ${totalUpdated}`);
  await mongoose.disconnect();
  process.exit(0);
}

run().catch((err) => {
  console.error("❌ Migration failed:", err.message);
  process.exit(1);
});
