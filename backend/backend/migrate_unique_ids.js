const mongoose = require("mongoose");
const Admin = require("./server/admin/admin.model");
require("dotenv").config();

mongoose.connect(process.env.MONGO_URI, {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const generateUniqueId = () => {
  const randomChars = "0123456789";
  let uniqueId = "";
  for (let i = 0; i < 8; i++) {
    uniqueId += randomChars.charAt(Math.floor(Math.random() * randomChars.length));
  }
  return uniqueId;
};

const migrate = async () => {
  try {
    const admins = await Admin.find({ uniqueId: null });
    console.log(`Found ${admins.length} admins without uniqueId`);

    for (let admin of admins) {
      let isUnique = false;
      let newId = "";
      while (!isUnique) {
        newId = generateUniqueId();
        const existing = await Admin.findOne({ uniqueId: newId });
        if (!existing) isUnique = true;
      }
      admin.uniqueId = newId;
      await admin.save();
      console.log(`Assigned uniqueId ${newId} to admin ${admin.name}`);
    }
    console.log("Migration completed");
    process.exit(0);
  } catch (error) {
    console.error("Migration failed:", error);
    process.exit(1);
  }
};

migrate();
