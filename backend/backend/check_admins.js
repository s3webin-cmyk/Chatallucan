require("dotenv").config();
const mongoose = require("mongoose");
const Admin = require("./server/admin/admin.model");
const config = require("./config");

mongoose.connect(config.MONGODB_CONNECTION_STRING)
  .then(async () => {
    const admins = await Admin.find({});
    console.log("Current Admins/Agents in DB:");
    admins.forEach(a => {
      console.log(`- ${a.name} (${a.email}) | Role: ${a.role} | Wallet: ${a.wallet}`);
    });
    process.exit(0);
  })
  .catch(err => {
    console.error(err);
    process.exit(1);
  });
