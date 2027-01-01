const express = require("express");
const route = express.Router();
const multer = require("multer");
const storage = require("../../util/multer");
const upload = multer({
  storage,
});

const CoinPlanController = require("./coinPlan.controller");

const checkAccessWithSecretKey = require("../../checkAccess");
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

//create coin plan [Backend]
route.post("/", AdminMiddleware, CoinPlanController.store);

//get coin plan [Backend]
route.get("/", AdminMiddleware, CoinPlanController.index);

//get coin plan [APP]
route.get("/appPlan", checkAccessWithSecretKey(), CoinPlanController.appPlan);

//update coin plan [Backend]
route.patch("/", AdminMiddleware, CoinPlanController.update);

//delete coin plan [Backend]
route.delete("/", AdminMiddleware, CoinPlanController.destroy);

//active deactivate coin plan [Backend]
route.put("/", AdminMiddleware, CoinPlanController.activeInactive);

//create Stripe PaymentIntent server-side [APP]
route.post("/createStripeIntent", verifyUserOrSecretKey, CoinPlanController.createStripeIntent);

//create coinHistory for android
route.post("/createHistory", verifyUserOrSecretKey, CoinPlanController.createHistory);

//all purchase coinHistory [Backend]
route.get("/purchaseHistory", AdminMiddleware, CoinPlanController.purchaseHistory);

module.exports = route;
