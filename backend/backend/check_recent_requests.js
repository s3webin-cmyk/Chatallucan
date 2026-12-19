const mongoose = require("mongoose");
const config = require("./config");

require("./server/user/user.model");
const VerificationRequest = require("./server/verification/verification.model");

async function checkRecentRequests() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const requests = await VerificationRequest.find()
      .populate("userId", "name email")
      .sort({ createdAt: -1 })
      .limit(5);
    
    console.log("Recent 5 requests:", JSON.stringify(requests, null, 2));

    await mongoose.disconnect();
  } catch (err) {
    console.error(err);
  }
}

checkRecentRequests();
