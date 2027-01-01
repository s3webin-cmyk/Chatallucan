const express = require("express");
const route = express.Router();

const WithdrawRequestController = require("./withDrawRequest.controller");

const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//Get request [ adminPanel ]
route.get("/get", AdminMiddleware, WithdrawRequestController.adminIndex);

//Get requestAccept [ adminPanel ]
route.patch("/requestAccept", AdminMiddleware, WithdrawRequestController.requestAccept);

//Get requestDecline [ adminPanel ]
route.patch("/requestDecline", AdminMiddleware, WithdrawRequestController.requestDecline);

//Create Withdraw [Backend]
route.post("/", verifyUserOrSecretKey, WithdrawRequestController.store);

//Create Withdraw [adminPanel]
route.post("/createAdmin", AdminMiddleware, WithdrawRequestController.adminStore);

//Get Withdraw [adminPanel]
route.get("/adminGet", AdminMiddleware, WithdrawRequestController.adminGetWithdraw);

//Get request [app ]
route.get("/", verifyUserOrSecretKey, WithdrawRequestController.index);

//Update request [app]
route.patch("/", verifyUserOrSecretKey, WithdrawRequestController.update);

//Get request [app]
route.delete("/", verifyUserOrSecretKey, WithdrawRequestController.delete);

module.exports = route;
