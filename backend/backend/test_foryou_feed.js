const mongoose = require("mongoose");
const config = require("./config");
const User = require("./server/user/user.model");
const PostController = require("./server/post/post.controller");

async function testFeed() {
  try {
    await mongoose.connect(config.MONGODB_CONNECTION_STRING);
    console.log("Connected to MongoDB");

    const sonal = await User.findOne({ email: "sonalchakroborty108@gmail.com" });
    if (!sonal) {
      console.log("Sonal not found!");
      process.exit(1);
    }
    console.log("Sonal ID:", sonal._id);

    // Call getForYouFeed
    const req = {
      query: {
        loginUser: sonal._id.toString()
      }
    };
    const res = {
      status: function(code) {
        this.statusCode = code;
        return this;
      },
      json: function(data) {
        console.log("Response Status:", this.statusCode);
        console.log("Response Posts length:", data.userPost.length);
        data.userPost.forEach((p, idx) => {
          console.log(`[Post ${idx}] ID=${p._id}, Name=${p.name}, isLive=${p.isLive}, postImage=${p.postImage}, video=${p.video}, coverImage=${p.coverImage}, isFake=${p.isFake}`);
        });
      }
    };

    await PostController.getForYouFeed(req, res);

    process.exit(0);
  } catch (err) {
    console.error(err);
    process.exit(1);
  }
}

testFeed();
