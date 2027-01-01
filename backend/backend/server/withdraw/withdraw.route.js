const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const WithdrawController = require("./withdraw.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");

//Create Banner Category [Backend]
route.post("/", AdminMiddleware, upload.single("image"), WithdrawController.store);

//Get Banner Category [Backend]
route.get("/", checkAccessWithSecretKey(), WithdrawController.index);

//Update Banner Category [Backend]
route.patch("/", AdminMiddleware, upload.single("image"), WithdrawController.update);

//Get Banner Category [Backend]
route.delete("/", AdminMiddleware, WithdrawController.delete);

module.exports = route;
