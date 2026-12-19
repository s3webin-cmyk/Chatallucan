const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");
const PayuController = require("./payu.controller");

// App (needs app secret key)
route.post("/initiate", checkAccessWithSecretKey(), PayuController.initiate);
route.get("/status", checkAccessWithSecretKey(), PayuController.status);

// PayU (public; each handler verifies PayU's signature / confirms with PayU)
route.all("/callback", PayuController.callback);
route.post("/webhook", PayuController.webhook);
route.get("/result", PayuController.result);

module.exports = route;
