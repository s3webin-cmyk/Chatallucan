const mongoose = require("mongoose");
const config = require("./config");
const Post = require("./server/post/post.model");
const User = require("./server/user/user.model");

mongoose.connect(config.MONGODB_CONNECTION_STRING, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    console.log("Connected to MongoDB.");
    
    const posts = await Post.find({});
    console.log("Found Posts:", posts.map(p => ({
        id: p._id, 
        userId: p.userId, 
        video: p.video,
        isFake: p.isFake
    })));

    const fakeUsers = await User.find({ isFake: true });
    console.log("Fake Users:", fakeUsers.map(u => ({ id: u._id, name: u.name, username: u.username })));

    process.exit(0);
  })
  .catch(console.error);
