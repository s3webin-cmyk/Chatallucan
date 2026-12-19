const mongoose = require('mongoose');
const LiveUser = require('./server/liveUser/liveUser.model');
require('dotenv').config();

mongoose.connect(process.env.MONGODB_URL || "mongodb://localhost:27017/kklive").then(async () => {
  const lives = await LiveUser.find({}).lean();
  console.log("Total live users: " + lives.length);
  process.exit(0);
});
