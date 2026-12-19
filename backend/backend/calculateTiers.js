const mongoose = require("mongoose");
const User = require("./server/user/user.model");
const Post = require("./server/post/post.model");
require("dotenv").config();

mongoose.connect("mongodb://127.0.0.1:27017/kklive", {
  useNewUrlParser: true,
  useUnifiedTopology: true,
}).then(async () => {
    console.log("Connected to MongoDB. Calculating tiers...");
    const users = await User.find({});
    for(let user of users) {
        const posts = await Post.find({ userId: user._id });
        let totalViews = 0;
        for(let p of posts) {
          totalViews += (p.views || 0);
        }
        
        user.totalViews = totalViews;
        await user.save();
    }
    console.log("Done updating tiers.");
    process.exit(0);
}).catch(err => {
    console.error("Error: ", err);
    process.exit(1);
});
