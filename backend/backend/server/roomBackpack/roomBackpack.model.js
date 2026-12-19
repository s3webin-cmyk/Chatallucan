const mongoose = require("mongoose");

const roomBackpackSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    itemType: { type: String, enum: ["gift", "frame", "effect"], required: true },
    itemId: { type: String, required: true }, // e.g. Gift ID
    quantity: { type: Number, default: 1 },
  },
  {
    timestamps: true,
  }
);

module.exports = mongoose.model("RoomBackpack", roomBackpackSchema);
