const jwt = require("jsonwebtoken");
const config = require("../config");
const User = require("../server/user/user.model");
const Admin = require("../server/admin/admin.model");

exports.verifyToken = async (req, res, next) => {
    try {
        const Authorization = req.get("Authorization");
        if (!Authorization) {
            return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
        }

        const decodeToken = await jwt.verify(Authorization, config.JWT_SECRET);
        const user = await User.findById(decodeToken._id);
        if (!user) {
            return res.status(404).json({ status: false, message: "User not found" });
        }

        req.user = user;
        next();
    } catch (error) {
        return res.status(500).json({
            status: false,
            error: error.message || "Internal Server Error!!",
        });
    }
};

exports.verifyAdmin = async (req, res, next) => {
    try {
        const Authorization = req.get("Authorization");
        if (!Authorization) {
            return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
        }

        const decodeToken = await jwt.verify(Authorization, config.JWT_SECRET);
        const admin = await Admin.findById(decodeToken._id);
        if (!admin) {
            return res.status(403).json({ status: false, message: "Admin not found or not authorized" });
        }

        req.admin = admin;
        next();
    } catch (error) {
        return res.status(500).json({
            status: false,
            error: error.message || "Internal Server Error!!",
        });
    }
};
