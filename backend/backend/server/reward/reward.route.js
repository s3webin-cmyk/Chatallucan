const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");

const RewardController = require("./reward.controller");

route.post("/dailyCheckIn", checkAccessWithSecretKey(), RewardController.dailyCheckIn);
route.get("/getRewardStatus", checkAccessWithSecretKey(), RewardController.getRewardStatus);
route.post("/claimPKReward", checkAccessWithSecretKey(), RewardController.claimPKReward);
route.get("/getTruthDarePrompts", checkAccessWithSecretKey(), RewardController.getTruthDarePrompts);

module.exports = route;
