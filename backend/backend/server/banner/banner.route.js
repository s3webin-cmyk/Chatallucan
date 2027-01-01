const express = require("express");
const route = express.Router();

const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({ storage });

const BannerController = require("./banner.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");

//Create Banner Category [Backend]
route.post("/", AdminMiddleware, upload.single("image"), BannerController.store);

//Get Banner Category [Backend]
route.get("/", checkAccessWithSecretKey(), BannerController.index);

//Update Banner Category [Backend]
route.patch("/", AdminMiddleware, upload.single("image"), BannerController.update);

//Get Banner Category [Backend]
route.delete("/", AdminMiddleware, BannerController.delete);

module.exports = route;
