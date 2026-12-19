import os

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/backend/route.js"

with open(path, "r", encoding="utf-8") as f:
    content = f.read()

new_routes = """
const AppAdminRoute = require("./server/appAdmin/appAdmin.route");
app.use("/appAdmin", AppAdminRoute);

"""

content = content.replace("module.exports = app;", new_routes + "module.exports = app;")

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Added AppAdminRoute")
