const mongoose = require("mongoose");

mongoose.connect("mongodb://localhost:27017/tindo", {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

const adminSchema = new mongoose.Schema({}, { strict: false });
const Admin = mongoose.model("Admin", adminSchema, "admins");

async function run() {
  const admins = await Admin.find({});
  console.log("Admins found:");
  console.log(admins);
  process.exit(0);
}

run();
