//JWT Token
const jwt = require("jsonwebtoken");

//Config
const config = require("../../config");

//Admin
const Admin = require("../admin/admin.model");

module.exports = async (req, res, next) => {
  try {
    const Authorization = req.get("Authorization");
    if (!Authorization) {
      return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
    }

    const decodeToken = await jwt.verify(Authorization, config.JWT_SECRET);

    const admin = await Admin.findById(decodeToken._id);
    if (!admin) {
      return res.status(403).json({ status: false, message: "Oops ! Admin doesn't exist!!!!" });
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
