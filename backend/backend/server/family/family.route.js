const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const FamilyController = require("./family.controller");
const checkAccess = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

route.post("/create", verifyUserOrSecretKey, upload.single("image"), FamilyController.createFamily);
route.get("/my", checkAccess(), FamilyController.getMyFamily);
route.get("/all", checkAccess(), FamilyController.getFamilies);
route.get("/details", checkAccess(), FamilyController.getFamilyDetails);
route.post("/join", verifyUserOrSecretKey, FamilyController.joinFamily);
route.post("/leave", verifyUserOrSecretKey, FamilyController.leaveFamily);
route.post("/kick", verifyUserOrSecretKey, FamilyController.kickMember);
route.post("/toggleRoomAccess", verifyUserOrSecretKey, FamilyController.toggleFamilyRoomAccess);

module.exports = route;
