const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");

async function run() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const email = "sonalchakroborty108@gmail.com";
    
    // Find all users with this email (case-insensitive)
    const users = await User.find({ email: { $regex: new RegExp("^" + email.trim() + "$", "i") } });
    console.log(`Found ${users.length} user(s) matching ${email}:`);
    
    users.forEach((u, i) => {
      console.log(`User ${i+1}:`);
      console.log(`  ID: ${u._id}`);
      console.log(`  Name: ${u.name}`);
      console.log(`  Email: "${u.email}"`);
      console.log(`  Identity: "${u.identity}"`);
      console.log(`  isFake: ${u.isFake}`);
      console.log(`  isApproved: ${u.isApproved}`);
      console.log(`  isBlock: ${u.isBlock}`);
      console.log(`  loginType: ${u.loginType}`);
    });

    await mongoose.disconnect();
    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}
run();
