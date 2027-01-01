const mongoose = require("mongoose");
const RoomBackpack = require("./roomBackpack.model");

exports.getInventory = async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId || !mongoose.Types.ObjectId.isValid(userId)) {
      return res.status(400).json({ status: false, message: "Valid userId is required" });
    }

    const items = await RoomBackpack.find({ userId });
    return res.status(200).json({ status: true, message: "Inventory fetched", items });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};
