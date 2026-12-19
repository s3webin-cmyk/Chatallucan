const mongoose = require("mongoose");
const config = require("./config");
const { showPost } = require("./server/post/post.controller");

mongoose.connect(config.MONGODB_CONNECTION_STRING, { useNewUrlParser: true, useUnifiedTopology: true })
  .then(async () => {
    const res = {
      status: function(code) { this.statusCode = code; return this; },
      json: function(data) { console.log(JSON.stringify(data, null, 2)); process.exit(0); }
    };
    
    const User = require("./server/user/user.model");
    const fakeUser = await User.findOne({ isFake: true });

    const req = {
      query: { loginUser: fakeUser._id.toString() }
    };
    
    await showPost(req, res);
  })
  .catch(console.error);
