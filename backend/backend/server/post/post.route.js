//Express
const express = require("express");
const route = express.Router(); // call route using express.route

//multer ( For Images )
const multer = require("multer");

// Create Storage Folder And Create Multer.js file and follow code..
const storage = require("../../util/multer");
const upload = multer({ storage });

// Post Controller Path
const PostController = require("./post.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//Create Post API
route.post("/", checkAccessWithSecretKey(), upload.fields([{ name: "postImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), PostController.addPost);

//Get Post API
route.get("/", checkAccessWithSecretKey(), PostController.showPost);

//Get For You Feed (Videos & Live)
route.get("/forYou", checkAccessWithSecretKey(), PostController.getForYouFeed);

//Get Story Feed (Permanent Photos & Text)
route.get("/storiesFeed", checkAccessWithSecretKey(), PostController.getStoryFeed);

//delete post
route.delete("/", verifyUserOrSecretKey, PostController.deletePost);

//publish post from collection
route.post("/publish", checkAccessWithSecretKey(), PostController.publishPost);

//update post
route.patch("/", verifyUserOrSecretKey, PostController.updatePost);

//get perticular post by postId
route.get("/postById", checkAccessWithSecretKey(), PostController.getPostById);

//increment views
route.post("/incrementViews", verifyUserOrSecretKey, PostController.incrementViews);

// Admin: moderation queue
route.get("/admin/flagged", AdminMiddleware, PostController.adminGetFlagged);
route.put("/admin/moderate/:id", AdminMiddleware, PostController.adminModerate);

// Admin: get all posts for a specific user
route.get("/admin/userPosts", AdminMiddleware, PostController.adminGetUserPosts);

module.exports = route;
