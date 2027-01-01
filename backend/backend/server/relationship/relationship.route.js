const express = require("express");
const route = express.Router();
const { verifyToken, verifyUserOrSecretKey } = require("../../middleware/auth");

const RelationshipController = require("./relationship.controller");

route.post("/add", verifyToken, RelationshipController.addRelationship);
route.get("/", verifyUserOrSecretKey, RelationshipController.getRelationships);

module.exports = route;
