require('./backend/node_modules/dotenv').config({ path: './backend/.env' });
const mongoose = require('./backend/node_modules/mongoose');
const config = require('./backend/config');

async function testQuery() {
  await mongoose.connect(process.env.MONGODB_CONNECTION_STRING || config.MONGODB_CONNECTION_STRING);
  const User = require('./backend/server/user/user.model');
  
  const fakeCount = await User.countDocuments({ isFake: true });
  const realCount = await User.countDocuments({ isFake: false });
  const fakeWithVideo = await User.countDocuments({ isFake: true, video: { $ne: null, $ne: "" } });
  
  console.log("Total Fake Users:", fakeCount);
  console.log("Fake Users WITH Video:", fakeWithVideo);
  console.log("Total Real Users:", realCount);
  
  await mongoose.disconnect();
}

testQuery().catch(console.error);
