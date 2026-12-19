const mongoose = require("mongoose");
const config = require("./config");
const User = require("./server/user/user.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING);

async function checkFakeUsers() {
  const fakeUsers = await User.find({ isFake: true });
  console.log(`Total Fake Users: ${fakeUsers.length}`);
  const withVideo = fakeUsers.filter(u => u.video && u.video.length > 0);
  console.log(`Fake Users with Video: ${withVideo.length}`);
  if (withVideo.length > 0) {
    console.log("Example Video URL:", withVideo[0].video);
  }
  process.exit(0);
}

checkFakeUsers();
