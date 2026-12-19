const mongoose = require("mongoose");
const config = require("./config");

require("./server/user/user.model"); // Register User model
const VerificationRequest = require("./server/verification/verification.model");

async function checkAllRequests() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const requests = await VerificationRequest.find().populate("userId", "name");
    console.log("Total requests:", requests.length);
    console.log("Requests:", JSON.stringify(requests, null, 2));

    await mongoose.disconnect();
  } catch (err) {
    console.error(err);
  }
}

checkAllRequests();
