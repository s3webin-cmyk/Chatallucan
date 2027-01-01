const express = require("express");
const router = express.Router();
const ctrl = require("./pkBattle.controller");
const { verifyUserOrSecretKey } = require("../../middleware/auth");

// Require user JWT (or secret key in grace mode) on all PK Battle routes
router.use(verifyUserOrSecretKey);

// Matchmaking & Live Hosts
router.get("/activeHosts", ctrl.getActiveHosts);
router.get("/randomMatch", ctrl.getRandomMatch);
router.get("/punishments", ctrl.getPunishmentsList);

// Challenge Lifecycle
router.post("/challenge", ctrl.sendChallenge);
router.post("/accept", ctrl.acceptChallenge);
router.post("/addScore", ctrl.addScore);
router.post("/selectPunishment", ctrl.selectPunishment);
router.post("/completeBattle", ctrl.completeBattle);

// Stats, Challenges & Rewards
router.get("/userStats/:userId", ctrl.getUserStats);
router.get("/stats", ctrl.getUserStats);
router.post("/claimChallengeReward", ctrl.claimChallengeReward);
router.get("/:battleId", ctrl.getBattle);

module.exports = router;
