require('dotenv').config();
const mongoose = require("mongoose");
const User = require("./server/user/user.model");
const config = require("./config");

mongoose.connect(config.MONGODB_CONNECTION_STRING || process.env.MONGO_URI)
  .then(async () => {
    console.log("Connected to MongoDB.");

    const adminsToCreate = [
      { name: "App Admin 1", email: "admin1@test.com", password: "password123", isAppAdmin: true, loginType: 0 },
      { name: "App Admin 2", email: "admin2@test.com", password: "password123", isAppAdmin: true, loginType: 0 },
      { name: "App Admin 3", email: "admin3@test.com", password: "password123", isAppAdmin: true, loginType: 0 },
      { name: "App Admin 4", email: "admin4@test.com", password: "password123", isAppAdmin: true, loginType: 0 },
      { name: "App Admin 5", email: "admin5@test.com", password: "password123", isAppAdmin: true, loginType: 0 }
    ];

    for (const adminData of adminsToCreate) {
      const exists = await User.findOne({ email: adminData.email });
      if (!exists) {
        const adminUser = new User(adminData);
        await adminUser.save();
        console.log(`Created admin: ${adminData.email}`);
      } else {
        exists.isAppAdmin = true;
        await exists.save();
        console.log(`Updated existing user to admin: ${adminData.email}`);
      }
    }

    console.log("Seeding complete!");
    process.exit(0);
  })
  .catch(err => {
    console.error(err);
    process.exit(1);
  });
