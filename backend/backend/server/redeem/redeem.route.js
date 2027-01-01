const express = require("express");
const router = express.Router();

const RedeemController = require("./redeem.controller");

const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// get redeem list [admin]
router.get("/", AdminMiddleware, RedeemController.index);

// get user redeem list
router.get("/user", verifyUserOrSecretKey, RedeemController.userRedeem);

// create redeem request
router.post("/", verifyUserOrSecretKey, RedeemController.store);

// exchange diamonds to coins
router.post("/exchange", verifyUserOrSecretKey, RedeemController.exchange);

// accept or decline the redeem request [admin]
router.patch("/:redeemId", AdminMiddleware, RedeemController.update);

module.exports = router;
