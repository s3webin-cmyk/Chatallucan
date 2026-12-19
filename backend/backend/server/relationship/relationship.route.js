const express = require("express");
const route = express.Router();
const checkAccessWithSecretKey = require("../../checkAccess");

const RelationshipController = require("./relationship.controller");

route.post("/add", checkAccessWithSecretKey(), RelationshipController.addRelationship);
route.get("/", checkAccessWithSecretKey(), RelationshipController.getRelationships);

module.exports = route;
