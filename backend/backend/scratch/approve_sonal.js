const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const email = "sonalchakroborty108@gmail.com";
    const result = await User.updateOne(
      { email: { $regex: new RegExp("^" + email.trim() + "$", "i") } },
      { $set: { isApproved: true } }
    );

    console.log("Matched documents:", result.matchedCount);
    console.log("Modified documents:", result.modifiedCount);

    if (result.modifiedCount > 0) {
      console.log(`SUCCESS: Approved user with email: ${email}`);
    } else {
      console.log(`No updates made (user might already be approved or not found).`);
    }

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}
run();
