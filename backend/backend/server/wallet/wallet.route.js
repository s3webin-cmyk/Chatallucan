const express = require("express");
const route = express.Router();
const walletController = require("./wallet.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// [App]
route.use(verifyUserOrSecretKey);
route.get("/stats", walletController.getStats);
route.post("/exchange", walletController.exchange);
route.post("/convert", walletController.convertVipCurrency);
route.post("/playStarGame", walletController.playStarGame);
route.post("/withdraw", walletController.withdraw);

module.exports = route;
