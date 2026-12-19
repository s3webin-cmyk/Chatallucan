import re

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/Coins/controllers/coins_controller.dart"
with open(path, "r", encoding="utf-8") as f:
    content = f.read()

content = re.sub(r"razorpay\.[a-zA-Z]+\(.*?\);?", "", content)

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Patch 4 applied")
