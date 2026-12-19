const RoomBackpack = require("./roomBackpack.model");

exports.getInventory = async (req, res) => {
  try {
    const userId = req.query.userId;
    if (!userId) return res.status(200).json({ status: false, message: "Missing userId" });
    
    const items = await RoomBackpack.find({ userId });
    return res.status(200).json({ status: true, message: "Inventory fetched", items });
  } catch (error) {
    console.error(error);
    return res.status(500).json({ status: false, error: error.message });
  }
};
