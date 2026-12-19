const mongoose = require("mongoose");
const config = require("./backend/config");
const User = require("./backend/server/user/user.model");

async function checkUsers() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const totalUsers = await User.countDocuments();
    const approvedUsers = await User.countDocuments({ isApproved: true });
    const pendingUsers = await User.countDocuments({ isApproved: false });
    const missingFieldUsers = await User.countDocuments({ isApproved: { $exists: false } });

    console.log("Total Users:", totalUsers);
    console.log("Approved Users:", approvedUsers);
    console.log("Pending (isApproved: false):", pendingUsers);
    console.log("Missing isApproved field:", missingFieldUsers);

    if (missingFieldUsers > 0) {
        console.log("Updating users with missing isApproved field to false...");
        const result = await User.updateMany({ isApproved: { $exists: false } }, { $set: { isApproved: false } });
        console.log("Updated:", result.modifiedCount);
    }

    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}

checkUsers();
