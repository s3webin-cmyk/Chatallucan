#!/usr/bin/env node
const mongoose = require("mongoose");
const config = require("./config");
const User = require("./server/user/user.model");
const Admin = require("./server/admin/admin.model");
const AppAdminEmail = require("./server/appAdmin/appAdminEmail.model");

const MONGO_URI = config.MONGODB_CONNECTION_STRING || process.env.MONGO_URI || "mongodb://127.0.0.1:27017/tindo";

async function main() {
  const args = process.argv.slice(2);
  const command = args[0] ? args[0].toLowerCase() : "list";
  const targetEmail = args[1] ? args[1].toLowerCase().trim() : null;

  await mongoose.connect(MONGO_URI, { useNewUrlParser: true, useUnifiedTopology: true });

  if (command === "add") {
    if (!targetEmail || !targetEmail.includes("@")) {
      console.error("Usage: node backend/manage_admins.js add <email>");
      process.exit(1);
    }

    // 1. Add or update AppAdminEmail
    await AppAdminEmail.findOneAndUpdate(
      { email: targetEmail },
      { $set: { email: targetEmail, label: "App Admin", addedBy: "cli" } },
      { upsert: true, new: true }
    );

    // 2. Mark existing user(s) as isAppAdmin
    const userUpdate = await User.updateMany(
      { email: { $regex: new RegExp(`^${targetEmail}$`, "i") } },
      { $set: { isAppAdmin: true } }
    );

    console.log(`\n✅ Successfully added admin email: ${targetEmail}`);
    console.log(`Updated ${userUpdate.modifiedCount || 0} existing user accounts with this email to isAppAdmin: true.\n`);
    process.exit(0);
  } else if (command === "remove") {
    if (!targetEmail) {
      console.error("Usage: node backend/manage_admins.js remove <email>");
      process.exit(1);
    }

    // 1. Remove from AppAdminEmail
    const res = await AppAdminEmail.deleteOne({ email: targetEmail });

    // 2. Unmark user isAppAdmin
    const userUpdate = await User.updateMany(
      { email: { $regex: new RegExp(`^${targetEmail}$`, "i") } },
      { $set: { isAppAdmin: false } }
    );

    console.log(`\n❌ Removed admin email: ${targetEmail} (Deleted: ${res.deletedCount})`);
    console.log(`Revoked isAppAdmin privileges for ${userUpdate.modifiedCount || 0} user accounts.\n`);
    process.exit(0);
  } else if (command === "list") {
    console.log("\n=======================================================");
    console.log("             KK LIVE ADMIN MANAGEMENT SYSTEM           ");
    console.log("=======================================================\n");

    const emailList = await AppAdminEmail.find().sort({ createdAt: -1 });
    console.log(`--- Configured App Admin Emails (${emailList.length}) ---`);
    if (emailList.length === 0) {
      console.log("No specific admin emails configured in AppAdminEmail yet.");
    } else {
      emailList.forEach((item, i) => {
        console.log(`  ${i + 1}. ${item.email} (Added: ${item.createdAt ? item.createdAt.toISOString() : "N/A"})`);
      });
    }

    console.log("\n--- Active App Admins in Users Collection ---");
    const activeAppAdmins = await User.find({ isAppAdmin: true }, "name email uniqueId isAppAdmin createdAt").lean();
    if (activeAppAdmins.length === 0) {
      console.log("No users currently flagged with isAppAdmin: true");
    } else {
      activeAppAdmins.forEach((u, i) => {
        console.log(`  ${i + 1}. [UID: ${u.uniqueId || "N/A"}] ${u.name || "Unnamed"} - ${u.email || "No Email"} (ID: ${u._id})`);
      });
    }

    console.log("\n--- SuperAdmins / Admins in Admin Collection ---");
    const systemAdmins = await Admin.find({}, "name email role isActive").lean();
    systemAdmins.forEach((a, i) => {
      const roleName = a.role === 0 ? "SuperAdmin" : a.role === 1 ? "Admin" : "Agent";
      console.log(`  ${i + 1}. [${roleName}] ${a.name} - ${a.email} (Active: ${a.isActive})`);
    });

    console.log("\nUsage instructions:");
    console.log("  To add an admin email:    node backend/manage_admins.js add <email>");
    console.log("  To remove an admin email: node backend/manage_admins.js remove <email>");
    console.log("  To view this list again:  node backend/manage_admins.js list\n");
    process.exit(0);
  } else {
    console.log("Unknown command. Valid commands: list, add <email>, remove <email>");
    process.exit(1);
  }
}

main().catch(err => {
  console.error("Error in manage_admins:", err);
  process.exit(1);
});
