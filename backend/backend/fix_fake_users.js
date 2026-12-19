const mongoose = require("mongoose");
const config = require("./config");
const Post = require("./server/post/post.model");
const User = require("./server/user/user.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    console.log("Connected to MongoDB. Creating Fake Users...");

    // Create 3 fake users
    const fakeUserData = [
      {
        name: "Evelyn Streamer",
        username: "evelyn_live",
        email: "evelyn@fake.kklive",
        password: "password123",
        isFake: true,
        isVerified: true,
        isApproved: true,
        profileImage: "https://kklive.webintez.com/storage/profile1.jpg", // A placeholder image link (you can see in Image 2 there is a profile image in the post table)
      },
      {
        name: "Max Power",
        username: "max_power",
        email: "max@fake.kklive",
        password: "password123",
        isFake: true,
        isVerified: true,
        isApproved: true,
        profileImage: "https://kklive.webintez.com/storage/profile2.jpg",
      },
      {
        name: "Lily Video",
        username: "lily_video",
        email: "lily@fake.kklive",
        password: "password123",
        isFake: true,
        isVerified: true,
        isApproved: true,
        profileImage: "https://kklive.webintez.com/storage/profile3.jpg",
      }
    ];

    const users = await User.insertMany(fakeUserData);
    console.log("Created Fake Users.");

    // Retrieve the posts that need updating
    const posts = await Post.find({ isFake: true });
    
    // Assign posts to the newly created users
    // Post 1, 2, 3 -> User 0
    // Post 4 -> User 1
    // Post 5 -> User 2
    for(let i = 0; i < posts.length; i++) {
        let uIndex = 0;
        if(i === 3) uIndex = 1;
        if(i === 4) uIndex = 2;
        
        posts[i].userId = users[uIndex]._id;
        await posts[i].save();
    }
    console.log("Updated Posts with Fake Users.");
    
    process.exit(0);
  })
  .catch(console.error);
