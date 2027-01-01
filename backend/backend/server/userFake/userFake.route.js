//Express
const express = require("express");
const route = express.Router(); // call route using express.route

//multer ( For Images )
const multer = require("multer");

// Create Storage Folder And Create Multer.js file and follow code..
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

// User Controller Path
const UserFakeController = require("./userFake.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");

//create fakeUser
route.post(
  "/createUser",
  AdminMiddleware,
  upload.fields([
    { name: "profileImage", maxCount: 1 },
    { name: "video", maxCount: 1 },
  ]),
  UserFakeController.userCreate
);

//update fakeUser
route.patch(
  "/updatefakeUser",
  AdminMiddleware,
  upload.fields([
    { name: "profileImage", maxCount: 1 },
    { name: "video", maxCount: 1 },
  ]),
  UserFakeController.updatefakeUser
);

//delete fakeUser
route.delete("/deletefakeUser", AdminMiddleware, UserFakeController.deletefakeUser);

//isLive handel
route.put("/isLive", AdminMiddleware, UserFakeController.isLive);

route.post("/fakeUserCutCoin", AdminMiddleware, UserFakeController.fakeUserCutCoin);

//add User Fake Post
route.post("/addFakePost", AdminMiddleware, upload.fields([{ name: "postImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserFakeController.addFakePost);

//get User Fake Post
route.get("/userFakePost", checkAccessWithSecretKey(), UserFakeController.userFakePost);

//update User Fake Post
route.patch("/userFakeUpdatePost", AdminMiddleware, upload.fields([{ name: "postImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserFakeController.userFakeUpdatePost);

//delete User Fake Post
route.delete("/userFakeDeletePost", AdminMiddleware, UserFakeController.userFakeDeletePost);

//remove live video from fake user (leaves user intact)
route.delete("/removeVideo", AdminMiddleware, UserFakeController.removeFakeUserVideo);

module.exports = route;
