const express = require("express");
const route = express.Router();

const RankingController = require("./ranking.controller");
const checkAccess = require("../../checkAccess");

route.get("/", checkAccess(), RankingController.getRankings);

module.exports = route;
