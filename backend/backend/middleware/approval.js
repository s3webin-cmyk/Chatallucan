exports.verifyApproval = async (req, res, next) => {
    try {
        if (!req.user) {
            return res.status(403).json({ status: false, message: "User context not found. Auth required!" });
        }

        if (!req.user.isApproved) {
            return res.status(403).json({ 
                status: false, 
                message: "Your account is not approved by SuperAdmin yet. Access to this feature is restricted." 
            });
        }

        next();
    } catch (error) {
        return res.status(500).json({
            status: false,
            error: error.message || "Internal Server Error!!",
        });
    }
};
