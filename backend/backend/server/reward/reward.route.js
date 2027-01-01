const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

const RewardController = require("./reward.controller");

route.post("/dailyCheckIn", verifyUserOrSecretKey, RewardController.dailyCheckIn);
route.get("/getRewardStatus", checkAccessWithSecretKey(), RewardController.getRewardStatus);
route.post("/claimPKReward", verifyUserOrSecretKey, RewardController.claimPKReward);
route.get("/getTruthDarePrompts", checkAccessWithSecretKey(), RewardController.getTruthDarePrompts);

module.exports = route;
