require('./backend/node_modules/dotenv').config({ path: './backend/.env' });
const mongoose = require('./backend/node_modules/mongoose');
const config = require('./backend/config');
const User = require('./backend/server/user/user.model');
const LiveUser = require('./backend/server/liveUser/liveUser.model');

async function testLiveAggregation() {
  await mongoose.connect(process.env.MONGODB_CONNECTION_STRING || config.MONGODB_CONNECTION_STRING);
  
  const pipeline = [
    {
      $match: {},
    },
    {
      $lookup: {
        from: "users",
        localField: "userId",
        foreignField: "_id",
        as: "userDoc",
      },
    },
  ];
  
  const step1 = await LiveUser.aggregate(pipeline);
  console.log("Step 1 (after lookup):", JSON.stringify(step1, null, 2));

  pipeline.push({
    $unwind: {
      path: "$userDoc",
      preserveNullAndEmptyArrays: true,
    },
  });
  
  const step2 = await LiveUser.aggregate(pipeline);
  console.log("Step 2 (after unwind):", JSON.stringify(step2, null, 2));

  pipeline.push({
    $addFields: {
      isFake: { $ifNull: ["$userDoc.isFake", false] },
      video: { $ifNull: ["$userDoc.video", ""] },
    },
  });
  
  const step3 = await LiveUser.aggregate(pipeline);
  console.log("Step 3 (after addFields):", JSON.stringify(step3, null, 2));

  await mongoose.disconnect();
}

testLiveAggregation().catch(console.error);
