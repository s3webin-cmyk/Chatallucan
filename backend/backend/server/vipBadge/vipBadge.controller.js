const VipBadge = require("./vipBadge.model");
const fs = require("fs");
const config = require("../../config");

// Get all VIP Badges
exports.index = async (req, res) => {
  try {
    const badges = await VipBadge.find().sort({ level: 1 });
    return res.status(200).json({ status: true, message: "Success", badges });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Create VIP Badge
exports.store = async (req, res) => {
  try {
    if (!req.body.level) return res.status(200).json({ status: false, message: "Level is required" });
    if (!req.file) return res.status(200).json({ status: false, message: "Image is required" });

    const existing = await VipBadge.findOne({ level: req.body.level });
    if (existing) {
      if (req.file) fs.unlinkSync(req.file.path);
      return res.status(200).json({ status: false, message: "Badge for this level already exists" });
    }

    const badge = new VipBadge();
    badge.level = req.body.level;
    const bURL = config.baseURL.endsWith("/") ? config.baseURL : config.baseURL + "/";
    badge.image = bURL + req.file.path;
    await badge.save();

    return res.status(200).json({ status: true, message: "VIP Badge created", badge });
  } catch (error) {
    console.log(error);
    if (req.file) fs.unlinkSync(req.file.path);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};

// Delete VIP Badge
exports.destroy = async (req, res) => {
  try {
    const badge = await VipBadge.findById(req.query.badgeId);
    if (!badge) return res.status(200).json({ status: false, message: "Badge not found" });

    if (badge.image) {
      const image_ = badge.image.split("storage/");
      if (image_ && image_[1] && fs.existsSync("storage/" + image_[1])) {
        fs.unlinkSync("storage/" + image_[1]);
      }
    }

    await badge.deleteOne();
    return res.status(200).json({ status: true, message: "VIP Badge deleted" });
  } catch (error) {
    console.log(error);
    return res.status(500).json({ status: false, error: error.message || "Server Error" });
  }
};
