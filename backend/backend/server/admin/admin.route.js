//express
const express = require("express");
const route = express.Router();

//multer
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });

const adminController = require("./admin.controller");

//admin middleware
const AdminMiddleware = require("../middleware/admin.middleware");
const { requireAdminRole } = require("../../middleware/auth");

//create admin
route.post("/signup", AdminMiddleware, upload.single("image"), adminController.store);

//admin login
route.post("/login", adminController.login);

//agent self signup
route.post("/agentSignup", upload.single("image"), adminController.agentSignup);

//update code
route.patch("/updateCode", AdminMiddleware, requireAdminRole(0), adminController.updateCode);

//get Profile
route.get("/adminData", AdminMiddleware, adminController.getAdminData);

//refresh session token
route.get("/refreshToken", AdminMiddleware, adminController.refreshToken);

//update email name
route.patch("/updateAdmin", AdminMiddleware, adminController.update);

//update admin Profile Image
route.patch("/updateImage", AdminMiddleware, upload.single("image"), adminController.updateImage);

//update admin Profile Image
route.put("/updatePassword", AdminMiddleware, adminController.updatePassword);

//Forget Password
route.post("/forgetPassword", adminController.forgotPassword);

//Set Password
route.post("/setPassword/:adminId", AdminMiddleware, adminController.setPassword);

//Get Admins List
route.get("/getAdmins", AdminMiddleware, adminController.getAdmins);

//Block Admin/Agent
route.patch("/adminBlock/:adminId", AdminMiddleware, adminController.adminBlock);

//Delete Admin/Agent
route.delete("/adminDelete/:adminId", AdminMiddleware, adminController.adminDelete);

//Update Admin/Agent details
route.patch("/adminUpdate/:adminId", AdminMiddleware, adminController.adminUpdate);

//Agent Stock Management
route.post("/requestStock", AdminMiddleware, adminController.requestStock);
route.get("/getStockRequests", AdminMiddleware, adminController.getStockRequests);
route.post("/approveStockRequest", AdminMiddleware, adminController.approveStockRequest);

//Get verified agents for users (App)
route.get("/getVerifiedAgents", adminController.getVerifiedAgents);

//Get available admins for mandatory room assignment (App)
route.get("/availableAdmins", adminController.getAvailableAdmins);

// App Admin Management (Superadmin only)
route.get("/getAppAdmins", AdminMiddleware, requireAdminRole(0), adminController.getAppAdmins);
route.post("/assignAppAdmin", AdminMiddleware, requireAdminRole(0), adminController.assignAppAdmin);
route.delete("/removeAppAdmin/:userId", AdminMiddleware, requireAdminRole(0), adminController.removeAppAdmin);
route.patch("/updateAppAdmin/:adminId", AdminMiddleware, requireAdminRole(0), adminController.updateAppAdmin);
route.get("/getAppAdminLogs", AdminMiddleware, requireAdminRole(0), adminController.getAppAdminLogs);

// App Agent Management (SuperAdmin only)
route.get("/getAppAgents", AdminMiddleware, requireAdminRole(0), adminController.getAppAgents);
route.post("/assignAppAgent", AdminMiddleware, requireAdminRole(0), adminController.assignAppAgent);
route.delete("/removeAppAgent/:userId", AdminMiddleware, requireAdminRole(0), adminController.removeAppAgent);
route.post("/assignUserToAgent", AdminMiddleware, requireAdminRole(0), adminController.assignUserToAgent);

module.exports = route;
