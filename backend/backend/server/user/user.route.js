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
const UserController = require("./user.controller");

const AdminMiddleware = require("../middleware/admin.middleware");
const checkAccessWithSecretKey = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//Login User API
route.post("/login", checkAccessWithSecretKey(), upload.single("profileImage"), UserController.userLogin);

//Signup User API
route.post("/signup", checkAccessWithSecretKey(), upload.single("profileImage"), UserController.userSignup);

//User Profile Image
route.get("/profile", checkAccessWithSecretKey(), UserController.userProfile);

//User Profile Image & Video Avatar
route.patch("/", verifyUserOrSecretKey, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.userProfileUpdate);
route.post("/deleteOrRecoverId", checkAccessWithSecretKey(), UserController.deleteOrRecoverId);

route.get("/userGet", AdminMiddleware, UserController.userGet);

route.get("/search", AdminMiddleware, UserController.getUserByUniqueId);
route.get("/globalSearch", checkAccessWithSecretKey(), UserController.globalSearch);

route.get("/userGetProfile", AdminMiddleware, UserController.userProfileAdmin);

route.put("/isBlock", AdminMiddleware, UserController.isBlock);

//admin can add or less the Coin or diamond of user through admin panel
route.post("/addLessCoin", AdminMiddleware, UserController.addOrLessCoin);

//get gift [Backend]
route.get("/postDetails", checkAccessWithSecretKey(), UserController.postDetails);

route.delete("/deleteUserAccount", checkAccessWithSecretKey(), UserController.deleteUserAccount);
route.delete("/delete", AdminMiddleware, UserController.deleteUserAccount);
route.patch("/update", AdminMiddleware, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.userProfileUpdate);
route.post("/add", AdminMiddleware, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.addUserByAdmin);

route.delete("/deleteUserVideo", AdminMiddleware, UserController.deleteUserVideo);
route.put("/approve", AdminMiddleware, UserController.toggleApproval);
route.post("/purchaseVip", checkAccessWithSecretKey(), UserController.purchaseVip);
route.post("/resetLevel", AdminMiddleware, UserController.resetLevel);

// [App] Frame & Animation Store
route.get("/frames", checkAccessWithSecretKey(), UserController.getFrames);
route.post("/buyFrame", checkAccessWithSecretKey(), UserController.buyFrame);
route.post("/setFrame", checkAccessWithSecretKey(), UserController.setFrame);
route.get("/animations", checkAccessWithSecretKey(), UserController.getAnimations);
route.post("/buyAnimation", checkAccessWithSecretKey(), UserController.buyAnimation);
route.post("/setAnimation", checkAccessWithSecretKey(), UserController.setAnimation);
route.get("/storeBubbles", checkAccessWithSecretKey(), UserController.getStoreBubbles);
route.post("/buyBubble", checkAccessWithSecretKey(), UserController.buyBubble);
route.post("/setBubble", checkAccessWithSecretKey(), UserController.setBubble);
route.post("/claimChestReward", verifyUserOrSecretKey, UserController.claimChestReward);


// [App] Close Friends
route.post("/addCloseFriend", checkAccessWithSecretKey(), UserController.addCloseFriend);
route.post("/removeCloseFriend", checkAccessWithSecretKey(), UserController.removeCloseFriend);
route.post("/requestCloseFriend", checkAccessWithSecretKey(), UserController.requestCloseFriend);
route.post("/approveCloseFriend", checkAccessWithSecretKey(), UserController.approveCloseFriend);
route.post("/rejectCloseFriend", checkAccessWithSecretKey(), UserController.rejectCloseFriend);
route.get("/getCloseFriendRequests", checkAccessWithSecretKey(), UserController.getCloseFriendRequests);

// [App] Recommended Users
route.get("/recommended", checkAccessWithSecretKey(), UserController.getRecommendedUsers);

// [App] Nearby and Visitors
route.put("/location", checkAccessWithSecretKey(), UserController.updateLocation);
route.get("/nearby", checkAccessWithSecretKey(), UserController.getNearbyUsers);
route.post("/visit", checkAccessWithSecretKey(), UserController.recordVisit);
route.get("/visitors", checkAccessWithSecretKey(), UserController.getVisitors);

// [App] Currency Transfer (Send Coins & Send Diamonds with 5% fee)
route.post("/transferCurrency", checkAccessWithSecretKey(), UserController.directTransfer);
route.post("/directTransfer", checkAccessWithSecretKey(), UserController.directTransfer);
route.post("/sendGift", verifyUserOrSecretKey, UserController.sendDirectGift);

// [App] Close Friends Dashboard & Honor Level
route.get("/closeFriendsDashboard", checkAccessWithSecretKey(), UserController.getCloseFriendsDashboard);
route.get("/honorLevelDetails", checkAccessWithSecretKey(), UserController.getHonorLevelDetails);
route.post("/inviteCloseFriend", checkAccessWithSecretKey(), UserController.inviteCloseFriend);
route.get("/relationshipRanking", checkAccessWithSecretKey(), UserController.getRelationshipRanking);

// [App] 3D Avatar Dressup Store & Equipment
route.get("/dressups", checkAccessWithSecretKey(), UserController.getDressups);
route.post("/claimDressup", checkAccessWithSecretKey(), UserController.claimDressup);
route.post("/buyDressup", checkAccessWithSecretKey(), UserController.buyDressup);
route.post("/equipDressup", checkAccessWithSecretKey(), UserController.equipDressup);
route.post("/equipOfficialBadge", checkAccessWithSecretKey(), UserController.equipOfficialBadge);
route.post("/equipVipItem", checkAccessWithSecretKey(), UserController.equipVipItem);

module.exports = route;

