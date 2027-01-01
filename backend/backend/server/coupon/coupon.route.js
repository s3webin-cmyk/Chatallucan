const express = require("express");
const route = express.Router();
const AdminMiddleware = require("../middleware/admin.middleware");
const { verifyToken } = require("../../middleware/auth");

const CouponController = require("./coupon.controller");

route.post("/create", AdminMiddleware, CouponController.createCoupon);
route.get("/", AdminMiddleware, CouponController.getCoupons);
route.post("/apply", verifyToken, CouponController.applyCoupon);

module.exports = route;
