//JWT Token
const jwt = require("jsonwebtoken");

//Config
const config = require("../../config");

//Admin
const Admin = require("../admin/admin.model");

module.exports = async (req, res, next) => {
  try {
    let Authorization = req.get("Authorization");
    if (!Authorization || Authorization === "null" || Authorization === "undefined") {
      return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
    }

    if (typeof Authorization === "string" && Authorization.startsWith("Bearer ")) {
      Authorization = Authorization.slice(7).trim();
    }

    let decodeToken;
    try {
      decodeToken = jwt.verify(Authorization, config.JWT_SECRET);
    } catch (jwtErr) {
      return res.status(401).json({ status: false, message: "Invalid or expired admin session token." });
    }

    if (!decodeToken || !decodeToken._id) {
      return res.status(401).json({ status: false, message: "Invalid admin token payload." });
    }

    const admin = await Admin.findById(decodeToken._id);
    if (!admin) {
      return res.status(403).json({ status: false, message: "Oops ! Admin doesn't exist!!!!" });
    }
    if (admin.isBlock === true) {
      return res.status(403).json({ status: false, message: "Admin account is blocked." });
    }
    req.admin = admin;
    next();
  } catch (error) {
    console.error("AdminMiddleware Error:", error);
    return res.status(500).json({
      status: false,
      message: error.message || "Internal Server Error!!",
    });
  }
};
