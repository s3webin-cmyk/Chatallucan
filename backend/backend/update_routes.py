import os

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend/route.js"

with open(path, "r", encoding="utf-8") as f:
    content = f.read()

# Routes that were accidentally deleted
restored_routes = """
const CommentRoute = require("./server/comment/comment.route");
app.use("/comment", CommentRoute);

const ReportRoute = require("./server/report/report.route");
app.use("/report", ReportRoute);

const BlockRoute = require("./server/block/block.route");
app.use("/block", BlockRoute);

const RedeemRoute = require("./server/redeem/redeem.route");
app.use("/redeem", RedeemRoute);

const NotificationRoute = require("./server/notification/notification.route");
app.use("/notification", NotificationRoute);

const DiamondRequestRoute = require("./server/diamondRequest/diamondRequest.route");
app.use("/diamondRequest", DiamondRequestRoute);

"""

content = content.replace("module.exports = app;", restored_routes + "module.exports = app;")

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Restored routes and added DiamondRequestRoute")
