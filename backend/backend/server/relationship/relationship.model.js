const mongoose = require("mongoose");
const relationshipSchema = new mongoose.Schema({
  user1: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
  user2: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
  type: { type: String, enum: ["Bestie", "Soulmate", "Confidant"], default: "Bestie" },
  intimacyLevel: { type: Number, default: 1 },
}, { timestamps: true });
module.exports = mongoose.model("Relationship", relationshipSchema);
