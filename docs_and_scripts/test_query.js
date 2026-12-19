require('./backend/node_modules/dotenv').config({ path: './backend/.env' });
const mongoose = require('./backend/node_modules/mongoose');
const config = require('./backend/config');

async function testQuery() {
  await mongoose.connect(process.env.MONGODB_CONNECTION_STRING || config.MONGODB_CONNECTION_STRING);
  const User = require('./backend/server/user/user.model');
  
  const loginUserObj = await User.findOne({});
  const loginUserId = loginUserObj._id;
  const blockUser = [];

  const fakeUserList = await User.aggregate([
    {
      $match: {
        $or: [
          { isFake: true }, 
          { 
            isFake: false, 
            isBlock: false, 
            _id: { $nin: blockUser, $ne: loginUserId }
          } 
        ]
      },
    },
    { $sample: { size: 60 } },
    {
      $addFields: {
        totalUser: 0,
        friends: "Follow",
        token: "",
        channel: "",
        liveStreamingId: "",
      },
    },
    {
      $project: {
        _id: 1,
        userId: { $toString: "$_id" },
        name: 1,
        country: 1,
        profileImage: 1,
        isFake: 1,
        video: 1,
      },
    },
  ]);

  console.log("Result Count:", fakeUserList.length);
  if (fakeUserList.length > 0) {
    console.log("First User:", JSON.stringify(fakeUserList[0], null, 2));
  }
  
  await mongoose.disconnect();
}

testQuery().catch(console.error);
