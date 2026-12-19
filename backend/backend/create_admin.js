const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");

mongoose.connect("mongodb://localhost:27017/tindo", {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const adminSchema = new mongoose.Schema({}, { strict: false });
const Admin = mongoose.model("Admin", adminSchema, "admins");

async function run() {
  const hash = await bcrypt.hash("password123", 10);
  
  await Admin.updateOne(
    { email: "admin@kklive.com" },
    {
      $set: {
        name: "Super Admin",
        email: "admin@kklive.com",
        password: hash,
        role: 0,
        isActive: true,
        isBlock: false,
        purchaseCode: "BYPASSED",
        uniqueId: "12345678"
      }
    },
    { upsert: true }
  );
  
  console.log("Admin admin@kklive.com with password 'password123' created/updated successfully.");
  process.exit(0);
}

run();
