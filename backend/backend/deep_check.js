const mongoose = require("mongoose");
const config = require("./config");

const User = require("./server/user/user.model");
const VerificationRequest = require("./server/verification/verification.model");

async function deepCheck() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    // Search users by name part
    const users = await User.find({ name: { $regex: "Edward", $options: "i" } });
    console.log(`Found ${users.length} users with 'Edward' in name`);
    
    for (const user of users) {
      const reqs = await VerificationRequest.find({ userId: user._id });
      console.log(`User: ${user.name} (${user._id}) - Requests: ${reqs.length}`);
    }

    // Search verification requests by name part (in case it's different from user name)
    const reqsByName = await VerificationRequest.find({ name: { $regex: "Edward", $options: "i" } });
    console.log(`Found ${reqsByName.length} verification requests with 'Edward' in name`);

    await mongoose.disconnect();
  } catch (err) {
    console.error(err);
  }
}

deepCheck();
