const jwt = require("jsonwebtoken");
const config = require("../config");
const User = require("../server/user/user.model");
const Admin = require("../server/admin/admin.model");

function extractBearerToken(req) {
    let raw = req.get("Authorization") || req.get("token") || req.headers.authorization || req.headers.token;
    if (!raw || typeof raw !== "string") return null;
    raw = raw.trim();
    if (!raw || raw === "null" || raw === "undefined") return null;
    if (/^Bearer\s+/i.test(raw)) {
        raw = raw.replace(/^Bearer\s+/i, "").trim();
    }
    return raw || null;
}

function isJwtError(error) {
    return (
        error &&
        (error.name === "JsonWebTokenError" ||
            error.name === "TokenExpiredError" ||
            error.name === "NotBeforeError")
    );
}

exports.extractBearerToken = extractBearerToken;

exports.verifyToken = async (req, res, next) => {
    try {
        const token = extractBearerToken(req);
        if (!token) {
            return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
        }

        let decodeToken;
        try {
            decodeToken = jwt.verify(token, config.JWT_SECRET);
        } catch (jwtErr) {
            return res.status(401).json({ status: false, error: jwtErr.message || "Invalid or expired token" });
        }

        if (!decodeToken || !decodeToken._id) {
            return res.status(401).json({ status: false, message: "Invalid token payload" });
        }

        const user = await User.findById(decodeToken._id);
        if (!user) {
            return res.status(404).json({ status: false, message: "User not found" });
        }
        if (user.isDeleted || user.isBlock) {
            return res.status(403).json({ status: false, message: "Account is blocked or deleted" });
        }

        req.user = user;
        next();
    } catch (error) {
        if (isJwtError(error)) {
            return res.status(401).json({ status: false, error: error.message || "Invalid token" });
        }
        return res.status(500).json({
            status: false,
            error: error.message || "Internal Server Error!!",
        });
    }
};

exports.verifyAdmin = async (req, res, next) => {
    try {
        const token = extractBearerToken(req);
        if (!token) {
            return res.status(403).json({ status: false, message: "Oops ! You are not Authorized!!!!" });
        }

        let decodeToken;
        try {
            decodeToken = jwt.verify(token, config.JWT_SECRET);
        } catch (jwtErr) {
            return res.status(401).json({ status: false, error: jwtErr.message || "Invalid or expired token" });
        }

        if (!decodeToken || !decodeToken._id) {
            return res.status(401).json({ status: false, message: "Invalid admin token payload" });
        }

        const admin = await Admin.findById(decodeToken._id);
        if (!admin) {
            return res.status(403).json({ status: false, message: "Admin not found or not authorized" });
        }
        if (admin.isBlock === true) {
            return res.status(403).json({ status: false, message: "Admin account is blocked." });
        }

        req.admin = admin;
        next();
    } catch (error) {
        if (isJwtError(error)) {
            return res.status(401).json({ status: false, error: error.message || "Invalid token" });
        }
        return res.status(500).json({
            status: false,
            error: error.message || "Internal Server Error!!",
        });
    }
};

/**
 * Strictly requires a valid JWT (User or Admin, binding req.user / req.admin and
 * preventing cross-user mutations when a User JWT is presented) by default.
 * Only when process.env.STRICT_CLIENT_AUTH === "false" does it allow legacy
 * secretKey header/query/body fallback.
 */
exports.verifyUserOrSecretKey = async (req, res, next) => {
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
            const targetId = req.query.userId || req.body?.userId;
            if (targetId && String(targetId) !== String(user._id)) {
                return res.status(403).json({ status: false, message: "Forbidden: cannot act on another user." });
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

/**
 * Accepts either a valid Admin JWT (sets req.admin) or a valid secretKey
 * (for in-app Owner/Co-Admin Flutter routes that verify resolveAppAdminContext).
 */
exports.verifyAdminOrSecretKey = async (req, res, next) => {
    try {
        const token = extractBearerToken(req);
        if (token) {
            let decodeToken;
            try {
                decodeToken = jwt.verify(token, config.JWT_SECRET);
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
            return next();
        }

        const key = req.headers.key || req.query.key || (req.body && req.body.key);
        if (key && key == config.secretKey) {
            return next();
        }
        return res.status(401).json({ status: false, error: "Unauthorized access" });
    } catch (error) {
        return res.status(500).json({ status: false, error: error.message || "Internal Server Error!!" });
    }
};

exports.requireAdminRole = (...allowedRoles) => (req, res, next) => {
    if (!req.admin || !allowedRoles.includes(Number(req.admin.role))) {
        return res.status(403).json({
            status: false,
            message: "Forbidden: insufficient admin role privileges.",
        });
    }
    next();
};
