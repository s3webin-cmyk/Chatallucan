const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");
const LiveUserController = require("../server/liveUser/liveUser.controller");

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    // 1. Find or create a user with isApproved = false
    const email = "unapproved_streamer@example.com";
    await User.deleteMany({ email: email });

    const user = new User({
      name: "Unapproved Test Streamer",
      email: email,
      isApproved: false, // Explicitly false!
      coin: 1000,
      diamond: 100,
      uniqueId: 99998888,
      isFake: false
    });
    await user.save();
    console.log("Created unapproved test user:", user.email, "isApproved:", user.isApproved);

    // Set settingJSON globally to bypass setup checks in userIsLive
    const Setting = require("../server/setting/setting.model");
    const setting = await Setting.findOne().sort({ createdAt: -1 });
    global.settingJSON = setting || { agoraKey: "test", agoraCertificate: "test", isFake: false };

    // 2. Emulate userIsLive call
    const req = {
      body: {
        userId: user._id.toString(),
        agoraUID: 12345
      },
      file: null
    };

    let responseStatus = null;
    let responseJson = null;

    const res = {
      status: function(code) {
        responseStatus = code;
        return this;
      },
      json: function(data) {
        responseJson = data;
        return this;
      }
    };

    console.log("Calling userIsLive...");
    await LiveUserController.userIsLive(req, res);

    console.log("Response status:", responseStatus);
    console.log("Response JSON:", JSON.stringify(responseJson, null, 2));

    if (responseStatus === 200 && responseJson && responseJson.status === true) {
      console.log("SUCCESS: Go live succeeded for an unapproved user!");
    } else {
      console.error("FAIL: Go live was blocked or failed!");
    }

    // Clean up
    await User.deleteOne({ _id: user._id });
    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error("Verification error:", err);
    process.exit(1);
  }
}

run();
