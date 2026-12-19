const mongoose = require("mongoose");
const config = require("./config");

async function listCollections() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const collections = await mongoose.connection.db.listCollections().toArray();
    console.log("Collections:", collections.map(c => c.name));

    await mongoose.disconnect();
  } catch (err) {
    console.error(err);
  }
}

listCollections();
