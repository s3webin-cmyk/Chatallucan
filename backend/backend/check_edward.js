const mongoose = require("mongoose");
const config = require("./config");

const User = require("./server/user/user.model");
const VerificationRequest = require("./server/verification/verification.model");

async function checkVerification() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const user = await User.findOne({ name: { $regex: "Edward Bailey", $options: "i" } });
    if (!user) {
      console.log("User not found");
      return;
    }

    console.log("User found:", user._id, user.name, user.email);

    const requests = await VerificationRequest.find({ userId: user._id });
    console.log("Verification requests:", JSON.stringify(requests, null, 2));

    await mongoose.disconnect();
  } catch (err) {
    console.error(err);
  }
}

checkVerification();
