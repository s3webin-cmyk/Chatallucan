const mongoose = require("mongoose");
const config = require("../config");
const User = require("../server/user/user.model");
const LiveUser = require("../server/liveUser/liveUser.model");

async function checkLiveUsers() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const totalLive = await LiveUser.countDocuments({});
    console.log("Total documents in LiveUser collection:", totalLive);

    const allLive = await LiveUser.find({}).populate("userId");
    allLive.forEach((l, idx) => {
      console.log(`[LiveUser ${idx}] ID: ${l._id}, Name: ${l.name}, userId: ${l.userId ? l.userId._id : 'null'}, createdAt: ${l.createdAt}`);
    });

    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}

checkLiveUsers();
