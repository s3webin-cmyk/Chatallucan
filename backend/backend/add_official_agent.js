const mongoose = require("mongoose");
const bcrypt = require("bcryptjs");
require("dotenv").config();

// Define the schema here to avoid dependency issues during the one-off script
const adminSchema = new mongoose.Schema(
  {
    name: String,
    email: String,
    password: String,
    image: String,
    role: { type: Number, default: 1 }, 
    adminId: { type: mongoose.Schema.Types.ObjectId, ref: "Admin", default: null },
    uniqueId: { type: String, default: null },
    wallet: { type: Number, default: 0 },
    purchaseCode: { type: String, default: null },
    mobileNumber: { type: String, default: null },
    whatsappLink: { type: String, default: null },
    availableStock: { type: Number, default: 0 }, 
    isActive: { type: Boolean, default: true },
    isBlock: { type: Boolean, default: false },
  },
  { timestamps: true }
);

const Admin = mongoose.model("Admin", adminSchema);

async function addAgent() {
  try {
    console.log("Connecting to MongoDB...");
    await mongoose.connect(process.env.MONGO_URI);
    console.log("Connected successfully.");

    const agentEmail = "official001@alivedream.in";
    
    // Check if agent already exists
    const existing = await Admin.findOne({ email: agentEmail });
    if (existing) {
      console.log("Agent with this email already exists. Updating details...");
      existing.name = "Official Seller 001";
      existing.role = 2;
      existing.isActive = true;
      existing.isBlock = false;
      existing.availableStock = 1000000;
      existing.whatsappLink = "https://wa.me/1234567890";
      existing.mobileNumber = "+1234567890";
      existing.image = "https://ui-avatars.com/api/?name=Official+Seller+001&background=821CED&color=fff";
      await existing.save();
      console.log("Agent updated successfully.");
    } else {
      console.log("Creating new official agent...");
      const newAgent = new Admin({
        name: "Official Seller 001",
        email: agentEmail,
        password: bcrypt.hashSync("agent@2026", 10),
        role: 2,
        isActive: true,
        isBlock: false,
        availableStock: 1000000,
        whatsappLink: "https://wa.me/1234567890",
        mobileNumber: "+1234567890",
        uniqueId: "77777777",
        purchaseCode: "BYPASSED",
        image: "https://ui-avatars.com/api/?name=Official+Seller+001&background=821CED&color=fff"
      });
      await newAgent.save();
      console.log("Agent created successfully.");
    }

  } catch (error) {
    console.error("Error adding agent:", error);
  } finally {
    await mongoose.disconnect();
    console.log("Disconnected from MongoDB.");
    process.exit(0);
  }
}

addAgent();
