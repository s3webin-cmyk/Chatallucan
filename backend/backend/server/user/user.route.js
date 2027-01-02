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
const { verifyToken, verifyUserOrSecretKey } = require("../../middleware/auth");

//Login User API
route.post("/login", checkAccessWithSecretKey(), upload.single("profileImage"), UserController.userLogin);

//Email OTP Login APIs
route.post("/sendEmailOtp", checkAccessWithSecretKey(), UserController.sendEmailOtp);
route.post("/verifyEmailOtp", checkAccessWithSecretKey(), UserController.verifyEmailOtp);

//Signup User API
route.post("/signup", checkAccessWithSecretKey(), upload.single("profileImage"), UserController.userSignup);

//User Profile Image
route.get("/profile", checkAccessWithSecretKey(), UserController.userProfile);

//User Profile Image & Video Avatar
route.patch("/", verifyUserOrSecretKey, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.userProfileUpdate);
route.post("/deleteOrRecoverId", verifyUserOrSecretKey, UserController.deleteOrRecoverId);

route.get("/userGet", AdminMiddleware, UserController.userGet);

route.get("/search", AdminMiddleware, UserController.getUserByUniqueId);
route.get("/globalSearch", checkAccessWithSecretKey(), UserController.globalSearch);

route.get("/userGetProfile", AdminMiddleware, UserController.userProfileAdmin);

route.put("/isBlock", AdminMiddleware, UserController.isBlock);

//admin can add or less the Coin or diamond of user through admin panel
route.post("/addLessCoin", AdminMiddleware, UserController.addOrLessCoin);

//get gift [Backend]
route.get("/postDetails", checkAccessWithSecretKey(), UserController.postDetails);

route.delete("/deleteUserAccount", verifyUserOrSecretKey, UserController.deleteUserAccount);
route.delete("/delete", AdminMiddleware, UserController.deleteUserAccount);
route.patch("/update", AdminMiddleware, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.userProfileUpdate);
route.post("/add", AdminMiddleware, upload.fields([{ name: "profileImage", maxCount: 1 }, { name: "video", maxCount: 1 }]), UserController.addUserByAdmin);

route.delete("/deleteUserVideo", AdminMiddleware, UserController.deleteUserVideo);
route.put("/approve", AdminMiddleware, UserController.toggleApproval);
route.post("/purchaseVip", verifyUserOrSecretKey, UserController.purchaseVip);
route.post("/resetLevel", AdminMiddleware, UserController.resetLevel);

// [App] Frame & Animation Store
route.get("/frames", checkAccessWithSecretKey(), UserController.getFrames);
route.post("/buyFrame", verifyUserOrSecretKey, UserController.buyFrame);
route.post("/setFrame", verifyUserOrSecretKey, UserController.setFrame);
route.get("/animations", checkAccessWithSecretKey(), UserController.getAnimations);
route.post("/buyAnimation", verifyUserOrSecretKey, UserController.buyAnimation);
route.post("/setAnimation", verifyUserOrSecretKey, UserController.setAnimation);
route.get("/storeBubbles", checkAccessWithSecretKey(), UserController.getStoreBubbles);
route.post("/buyBubble", verifyUserOrSecretKey, UserController.buyBubble);
route.post("/setBubble", verifyUserOrSecretKey, UserController.setBubble);
route.post("/claimChestReward", verifyUserOrSecretKey, UserController.claimChestReward);


// [App] Close Friends
route.post("/addCloseFriend", verifyUserOrSecretKey, UserController.addCloseFriend);
route.post("/removeCloseFriend", verifyUserOrSecretKey, UserController.removeCloseFriend);
route.post("/requestCloseFriend", verifyUserOrSecretKey, UserController.requestCloseFriend);
route.post("/approveCloseFriend", verifyUserOrSecretKey, UserController.approveCloseFriend);
route.post("/rejectCloseFriend", verifyUserOrSecretKey, UserController.rejectCloseFriend);
route.get("/getCloseFriendRequests", verifyUserOrSecretKey, UserController.getCloseFriendRequests);

// [App] Recommended Users
route.get("/recommended", checkAccessWithSecretKey(), UserController.getRecommendedUsers);

// [App] Nearby and Visitors
route.put("/location", verifyToken, UserController.updateLocation);
route.get("/nearby", verifyToken, UserController.getNearbyUsers);
route.post("/visit", checkAccessWithSecretKey(), UserController.recordVisit);
route.get("/visitors", checkAccessWithSecretKey(), UserController.getVisitors);

// [App] Currency Transfer (Send Coins & Send Diamonds with 5% fee)
route.post("/transferCurrency", verifyUserOrSecretKey, UserController.directTransfer);
route.post("/directTransfer", verifyUserOrSecretKey, UserController.directTransfer);
route.post("/sendGift", verifyUserOrSecretKey, UserController.sendDirectGift);

// [App] Close Friends Dashboard & Honor Level
route.get("/closeFriendsDashboard", checkAccessWithSecretKey(), UserController.getCloseFriendsDashboard);
route.get("/honorLevelDetails", checkAccessWithSecretKey(), UserController.getHonorLevelDetails);
route.post("/inviteCloseFriend", verifyUserOrSecretKey, UserController.inviteCloseFriend);
route.get("/relationshipRanking", checkAccessWithSecretKey(), UserController.getRelationshipRanking);

// [App] 3D Avatar Dressup Store & Equipment
route.get("/dressups", checkAccessWithSecretKey(), UserController.getDressups);
route.post("/claimDressup", verifyUserOrSecretKey, UserController.claimDressup);
route.post("/buyDressup", verifyUserOrSecretKey, UserController.buyDressup);
route.post("/equipDressup", verifyUserOrSecretKey, UserController.equipDressup);
route.post("/equipOfficialBadge", verifyUserOrSecretKey, UserController.equipOfficialBadge);
route.post("/equipVipItem", verifyUserOrSecretKey, UserController.equipVipItem);

module.exports = route;

