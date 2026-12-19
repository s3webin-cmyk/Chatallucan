import re

# 1. Fix user_profile_view.dart
path1 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/user_profile_view.dart"
with open(path1, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("userProfileController.userProfileData.value.userProfile", "userProfileController.getUserProfileModel?.userProfile")

with open(path1, "w", encoding="utf-8") as f:
    f.write(content)

# 2. Fix Refill_coin.dart
path2 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart"
with open(path2, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("$$amount", "\$$amount")

with open(path2, "w", encoding="utf-8") as f:
    f.write(content)

# 3. Fix coins_controller.dart
path3 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/Coins/controllers/coins_controller.dart"
with open(path3, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("late Razorpay razorpay;", "// late Razorpay razorpay;")

with open(path3, "w", encoding="utf-8") as f:
    f.write(content)

print("Patch 3 applied")
