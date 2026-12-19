const mongoose = require("mongoose");
const config = require("./config");
const LiveUser = require("./server/liveUser/liveUser.model");
const LiveStreamingHistory = require("./server/liveStreamingHistory/liveStreamingHistory.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    console.log("Connected to MongoDB. Clearing LiveUser...");
    await LiveUser.deleteMany({});
    console.log("Cleared LiveUser collection.");
    process.exit(0);
  })
  .catch((err) => {
    console.error(err);
    process.exit(1);
  });
