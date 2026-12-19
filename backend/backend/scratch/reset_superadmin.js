const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");
const config = require("../config");
const Admin = require("../server/admin/admin.model");

async function resetSuperAdmin() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const email = "superadmin.tikiindia@gmail.com";
    const newPasswordText = "superadmin@2026";
    const hashedPassword = bcrypt.hashSync(newPasswordText, 10);

    // Find the superadmin
    const superAdmin = await Admin.findOne({ email: email });
    if (superAdmin) {
      console.log(`Found superadmin with email: ${email}. Setting password to: ${newPasswordText}`);
      superAdmin.password = hashedPassword;
      await superAdmin.save();
      console.log("Password updated successfully.");
    } else {
      console.log(`Super admin with email: ${email} not found. Creating a new one...`);
      const newAdmin = new Admin({
        name: "Super Admin",
        email: email,
        password: hashedPassword,
        role: 0, // Super Admin
        uniqueId: "00000000",
        purchaseCode: "BYPASSED",
        isActive: true,
        isBlock: false
      });
      await newAdmin.save();
      console.log("New Super Admin created successfully.");
    }

    process.exit(0);
  } catch (err) {
    console.error("Error updating superadmin:", err);
    process.exit(1);
  }
}

resetSuperAdmin();
