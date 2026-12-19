const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });

const VerificationController = require("./verification.controller");
const checkAccessWithSecretKey = require("../../checkAccess");

// [App] Create Verification Request
route.post(
    "/",
    checkAccessWithSecretKey(),
    upload.fields([
        { name: "documentImage", maxCount: 1 },
        { name: "selfieImage", maxCount: 1 },
    ]),
    VerificationController.createRequest
);

// [Admin] Get All Verification Requests
route.get("/", checkAccessWithSecretKey(), VerificationController.getRequests);

// [Admin] Update Status
route.patch("/", checkAccessWithSecretKey(), VerificationController.updateStatus);

// [Admin] Delete Verification Request
route.delete("/", checkAccessWithSecretKey(), VerificationController.deleteRequest);

module.exports = route;
