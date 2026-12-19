const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");

const CouponController = require("./coupon.controller");

route.post("/create", checkAccessWithSecretKey(), CouponController.createCoupon);
route.get("/", checkAccessWithSecretKey(), CouponController.getCoupons);
route.post("/apply", checkAccessWithSecretKey(), CouponController.applyCoupon);

module.exports = route;
