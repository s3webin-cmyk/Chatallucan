const express = require("express");
const route = express.Router();
const { verifyUserOrSecretKey } = require("../../middleware/auth");
const PayuController = require("./payu.controller");

// App (requires user JWT or secretKey in grace mode)
route.post("/initiate", verifyUserOrSecretKey, PayuController.initiate);
route.get("/status", verifyUserOrSecretKey, PayuController.status);

// PayU (public; each handler verifies PayU's signature / confirms with PayU)
route.all("/callback", PayuController.callback);
route.post("/webhook", PayuController.webhook);
route.get("/result", PayuController.result);

module.exports = route;
