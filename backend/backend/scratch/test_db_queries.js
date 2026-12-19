const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    // Check the registered user specifically
    const testUser = await User.findOne({ email: "testsignup@example.com" });
    if (testUser) {
      console.log("Found test user in DB:", testUser.name);
      console.log("isApproved status:", testUser.isApproved);
      if (testUser.isApproved === true) {
        console.log("SUCCESS: Automatic approval is verified in the DB schema/record!");
      } else {
        console.error("FAIL: Test user isApproved is FALSE!");
      }
    } else {
      console.error("FAIL: Test user not found!");
    }

    // Emulate "all" query filter match logic
    const allQuery = { isFake: false };
    const allCount = await User.countDocuments(allQuery);
    console.log(`Total non-fake users in 'all' list: ${allCount}`);

    // Emulate "false" query filter match logic
    const pendingQuery = { isFake: false, isApproved: { $ne: true } };
    const pendingCount = await User.countDocuments(pendingQuery);
    console.log(`Total pending users: ${pendingCount}`);

    // Emulate "true" query filter match logic
    const approvedQuery = { isFake: false, isApproved: true };
    const approvedCount = await User.countDocuments(approvedQuery);
    console.log(`Total approved users: ${approvedCount}`);

    if (allCount !== (pendingCount + approvedCount)) {
      console.error("FAIL: Query counts mismatch!");
    } else {
      console.log("SUCCESS: Query filter logic matches perfectly!");
    }

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}
run();
