const express = require("express");
const jwt = require("jsonwebtoken");
const route = express.Router();

const AppAdminController = require("./appAdmin.controller");
const config = require("../../config");
const User = require("../user/user.model");
const Admin = require("../admin/admin.model");
const { extractBearerToken } = require("../../middleware/auth");

// Strictly require valid JWT by default (binding req.admin / req.user without
// rejecting req.body.userId because /user/:action passes targetUserId as userId).
// Only allow legacy secretKey fallback when STRICT_CLIENT_AUTH === "false".
const requireAppAdminAuth = async (req, res, next) => {
  try {
    const token = extractBearerToken(req);
    if (token) {
      let decodeToken;
      try {
        decodeToken = jwt.verify(token, config.JWT_SECRET);
      } catch (jwtErr) {
        return res.status(401).json({ status: false, message: "Invalid or expired token." });
      }
      if (!decodeToken || !decodeToken._id) {
        return res.status(401).json({ status: false, message: "Invalid token payload." });
      }
      const admin = await Admin.findById(decodeToken._id);
      if (admin) {
        if (admin.isBlock === true) {
          return res.status(403).json({ status: false, message: "Admin account is blocked." });
        }
        req.admin = admin;
        return next();
      }
      const user = await User.findById(decodeToken._id);
      if (!user || user.isDeleted || user.isBlock) {
        return res.status(403).json({ status: false, message: "User not authorized." });
      }
      req.user = user;
      return next();
    }

    if (process.env.STRICT_CLIENT_AUTH === "false") {
      const key = req.headers.key || req.query.key || (req.body && req.body.key);
      if (key && key == config.secretKey) {
        return next();
      }
    }
    return res.status(401).json({ status: false, error: "Unauthorized access" });
  } catch (error) {
    return res.status(500).json({ status: false, error: error.message || "Internal Server Error!!" });
  }
};

route.use(requireAppAdminAuth);

// Verification & Info
route.get("/checkAdmin", AppAdminController.checkAdminStatus);
route.get("/users", AppAdminController.getUsers);
route.get("/user/inbox", AppAdminController.getUserInbox);
route.get("/myBalance", AppAdminController.getMyInventory);
route.get("/agents", AppAdminController.getAgents);
route.get("/listAdmins", AppAdminController.listAdmins);
route.get("/listAdminEmails", AppAdminController.listAdminEmails);

// Limited Admin / Owner Self-Balance Transfer
route.post("/transferOwn", AppAdminController.transferOwnBalance);

// Agent Management (Owner Only)
route.post("/createAgent", AppAdminController.createAgent);
route.post("/removeAgent", AppAdminController.removeAgent);
route.post("/assignUserToAgent", AppAdminController.assignUserToAgent);

// VIP & Coin Approvals (Owner Only)
route.post("/assignVipFrame", AppAdminController.assignVipFrame);
route.post("/approveCoins", AppAdminController.approveCoins);

// Admin Email & Permissions Management (Owner / Admins with canManageAdmins)
route.post("/addAdminEmail", AppAdminController.addAdminEmail);
route.post("/updateAdminPermissions", AppAdminController.updateAdminPermissions);
route.put("/updateAdminPermissions", AppAdminController.updateAdminPermissions);
route.post("/removeAdminEmail", AppAdminController.removeAdminEmail);

// Official Badge & Dressup
route.post("/toggleOfficialBadge", AppAdminController.toggleOfficialBadge);
route.post("/assignDressup", AppAdminController.assignDressup);
route.post("/updateLevels", AppAdminController.updateLevels);
route.post("/updateSquad", AppAdminController.updateSquad);

// Generic post route for user actions from the admin controller
route.post("/user/:action", (req, res, next) => {
  const { action } = req.params;
  req.body.targetUserId = req.body.targetUserId || req.body.userId;
  if (action === 'block') return AppAdminController.toggleBlockUser(req, res);
  if (action === 'delete') return AppAdminController.deleteUser(req, res);
  if (action === 'recover') return AppAdminController.recoverUser(req, res);
  if (action === 'update') return AppAdminController.updateUser(req, res);
  if (action === 'assignFrame') return AppAdminController.assignFrame(req, res);
  if (action === 'assignSkin') return AppAdminController.assignSkin(req, res);
  if (action === 'assignVip') return AppAdminController.assignVipFrame(req, res);
  if (action === 'approveCoins') return AppAdminController.approveCoins(req, res);
  if (action === 'assignAgent') return AppAdminController.assignUserToAgent(req, res);
  if (action === 'toggleOfficial' || action === 'officialBadge') return AppAdminController.toggleOfficialBadge(req, res);
  if (action === 'assignDressup') return AppAdminController.assignDressup(req, res);
  if (action === 'updateLevels') return AppAdminController.updateLevels(req, res);
  if (action === 'updateSquad') return AppAdminController.updateSquad(req, res);
  return res.status(404).json({status: false, message: "Action not found"});
});

module.exports = route;
