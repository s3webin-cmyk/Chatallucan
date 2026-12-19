// Loads the Firebase service-account key from a file (no secrets in source) into the Settings collection.
// Usage: node update_firebase_key.js [/path/to/firebase-admin.json]
const mongoose = require("mongoose");
const config = require("./config");
const Setting = require("./server/setting/setting.model");
const fs = require("fs");

const keyPath = process.argv[2] || "/home/webintez-api-kklive/royproduction-signing/firebase-admin.json";
const firebaseJSON = JSON.parse(fs.readFileSync(keyPath, "utf8"));

async function updateFirebaseKey() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING, {
      useNewUrlParser: true,
      useUnifiedTopology: true,
    });
    console.log("Connected to MongoDB.");

    const setting = await Setting.findOne().sort({ createdAt: -1 });
    if (!setting) {
      console.log("No setting found in DB.");
      process.exit(1);
    }

    setting.privateKey = firebaseJSON;
    await setting.save();
    console.log("Firebase private key updated successfully for project:", firebaseJSON.project_id);

    // Also update setting.js as per index.js logic
    const settingJSONStr = JSON.stringify(setting, null, 2);
    fs.writeFileSync("setting.js", `module.exports = ${settingJSONStr};`, "utf8");
    console.log("setting.js updated.");

    process.exit(0);
  } catch (error) {
    console.error("Error updating key:", error);
    process.exit(1);
  }
}

updateFirebaseKey();
