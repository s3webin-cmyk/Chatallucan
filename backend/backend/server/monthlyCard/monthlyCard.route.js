const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyToken } = require("../../middleware/auth");

const MonthlyCardController = require("./monthlyCard.controller");

route.post("/create", AdminMiddleware, MonthlyCardController.createCard);
route.get("/", checkAccessWithSecretKey(), MonthlyCardController.getCards);
route.post("/purchase", verifyToken, MonthlyCardController.purchaseCard);

module.exports = route;
