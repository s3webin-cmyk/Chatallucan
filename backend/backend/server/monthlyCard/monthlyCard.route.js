const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");

const MonthlyCardController = require("./monthlyCard.controller");

route.post("/create", checkAccessWithSecretKey(), MonthlyCardController.createCard);
route.get("/", checkAccessWithSecretKey(), MonthlyCardController.getCards);
route.post("/purchase", checkAccessWithSecretKey(), MonthlyCardController.purchaseCard);

module.exports = route;
