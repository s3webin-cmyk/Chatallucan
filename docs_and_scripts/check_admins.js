const mongoose = require("mongoose");
const User = require("./backend/server/user/user.model");
mongoose.connect("mongodb://127.0.0.1:27017/kklive"); // guessing db name from context
User.find({ isAppAdmin: true }).then(docs => {
    console.log("App Admins found:", docs.length);
    console.log(docs);
    process.exit(0);
}).catch(err => {
    console.log(err);
    process.exit(1);
});
