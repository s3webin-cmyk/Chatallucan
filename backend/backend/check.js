const mongoose = require("mongoose");
const User = require("./server/user/user.model");
const config = require("./config");
mongoose.connect(config.MONGODB_CONNECTION_STRING);
User.find({ $or: [{ isAppAdmin: true }, { isAdmin: true }, { type: { $in: ["admin", "superadmin"] } }] }).then(docs => {
    console.log("App Admins found:", docs.length);
    console.log(docs);
    process.exit(0);
}).catch(err => {
    console.log(err);
    process.exit(1);
});
