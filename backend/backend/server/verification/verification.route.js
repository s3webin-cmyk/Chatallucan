const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });

const VerificationController = require("./verification.controller");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// [App] Create Verification Request
route.post(
    "/",
    verifyUserOrSecretKey,
    upload.fields([
        { name: "documentImage", maxCount: 1 },
        { name: "selfieImage", maxCount: 1 },
    ]),
    VerificationController.createRequest
);

// [Admin] Get All Verification Requests
route.get("/", AdminMiddleware, VerificationController.getRequests);

// [Admin] Update Status
route.patch("/", AdminMiddleware, VerificationController.updateStatus);

// [Admin] Delete Verification Request
route.delete("/", AdminMiddleware, VerificationController.deleteRequest);

module.exports = route;
