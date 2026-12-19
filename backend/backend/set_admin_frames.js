const mongoose = require("mongoose");
const User = require("./server/user/user.model");
const config = require("./config");

mongoose.connect(`mongodb://127.0.0.1:27017/kklive`, {
  useNewUrlParser: true,
  useUnifiedTopology: true,
});

async function main() {
  const admins = await User.find({ isAppAdmin: true });
  for (let admin of admins) {
    if (!admin.purchasedFrames.includes("frame_elite")) {
      admin.purchasedFrames.push("frame_elite");
    }
    admin.currentFrame = "frame_elite";
    await admin.save();
    console.log(`Assigned frame_elite to ${admin.email}`);
  }
  mongoose.disconnect();
}
main();
