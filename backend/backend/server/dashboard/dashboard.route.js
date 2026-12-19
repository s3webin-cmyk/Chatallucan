//Express
const express = require("express");
const route = express.Router();

const multer = require("multer");

// Create Storage Folder And Create Multer.js file and follow code..
const storage = require("../../util/multer");
const upload = multer({ storage });

// Post Controller Path
const dashboardController = require("./dashboard.controller");
const AdminMiddleware = require("../middleware/admin.middleware");

//Create Post API
route.get("/", AdminMiddleware, dashboardController.dashboard);

//Get Post API
route.get("/analytic", AdminMiddleware, dashboardController.analytic);

module.exports = route;
