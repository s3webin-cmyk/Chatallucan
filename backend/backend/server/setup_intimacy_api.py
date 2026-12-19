import os

backend_path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend/server"
intimacy_dir = os.path.join(backend_path, "intimacyBond")
if not os.path.exists(intimacy_dir):
    os.makedirs(intimacy_dir)

model_code = """const mongoose = require("mongoose");

const intimacyBondSchema = new mongoose.Schema(
  {
    userId: { type: mongoose.Schema.Types.ObjectId, ref: "User", required: true },
    liveStreamingId: { type: mongoose.Schema.Types.ObjectId, ref: "LiveStreamingHistory", required: true },
    giftName: { type: String, default: "intimacy" },
    durationMinutes: { type: Number, enum: [5, 10], default: 5 },
    isActive: { type: Boolean, default: true },
    endTime: { type: Date }
  },
  {
    timestamps: true,
    versionKey: false,
  }
);

module.exports = mongoose.model("IntimacyBond", intimacyBondSchema);
"""

controller_code = """const IntimacyBond = require("./intimacyBond.model");
const dayjs = require("dayjs");

exports.createBond = async (req, res) => {
  try {
    const { userId, liveStreamingId, durationMinutes } = req.body;
    if (!userId || !liveStreamingId) {
      return res.status(200).json({ status: false, message: "userId and liveStreamingId are required" });
    }

    const endTime = dayjs().add(durationMinutes || 5, 'minute').toDate();

    const bond = new IntimacyBond({
      userId,
      liveStreamingId,
      durationMinutes: durationMinutes || 5,
      endTime
    });

    await bond.save();

    return res.status(200).json({
      status: true,
      message: "Intimacy Bond created successfully",
      bond
    });
  } catch (error) {
    console.error("createBond Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};

exports.getActiveBonds = async (req, res) => {
  try {
    const { liveStreamingId } = req.query;
    if (!liveStreamingId) {
      return res.status(200).json({ status: false, message: "liveStreamingId is required" });
    }

    const bonds = await IntimacyBond.find({
      liveStreamingId,
      isActive: true,
      endTime: { $gt: new Date() }
    });

    return res.status(200).json({ status: true, message: "Success", bonds });
  } catch (error) {
    console.error("getActiveBonds Error:", error);
    return res.status(500).json({ status: false, message: error.message });
  }
};
"""

route_code = """const express = require("express");
const route = express.Router();
const IntimacyBondController = require("./intimacyBond.controller");

route.post("/create", IntimacyBondController.createBond);
route.get("/active", IntimacyBondController.getActiveBonds);

module.exports = route;
"""

with open(os.path.join(intimacy_dir, "intimacyBond.model.js"), "w") as f:
    f.write(model_code)
with open(os.path.join(intimacy_dir, "intimacyBond.controller.js"), "w") as f:
    f.write(controller_code)
with open(os.path.join(intimacy_dir, "intimacyBond.route.js"), "w") as f:
    f.write(route_code)

# Register route in index.js
index_file = os.path.join(backend_path, "index.js")
with open(index_file, "r") as f:
    index_content = f.read()

if "IntimacyBondRoute" not in index_content:
    # Inject it before the generic error handler or simply at the end of routes
    injection = "const IntimacyBondRoute = require('./intimacyBond/intimacyBond.route');\napp.use('/intimacyBond', IntimacyBondRoute);\n\n"
    # let's find the last app.use route
    last_use = index_content.rfind("app.use('/roomTask'")
    if last_use != -1:
        end_of_line = index_content.find("\\n", last_use)
        if end_of_line != -1:
            index_content = index_content[:end_of_line+1] + injection + index_content[end_of_line+1:]
        else:
            index_content += "\\n" + injection
    else:
        # just put it near roomTask or something
        index_content = index_content.replace("const RoomTaskRoute = require('./roomTask/roomTask.route');", "const RoomTaskRoute = require('./roomTask/roomTask.route');\n" + injection)
    
    with open(index_file, "w") as f:
        f.write(index_content)

print("Intimacy API setup completed.")
