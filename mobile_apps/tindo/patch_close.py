import sys

file_path = "lib/app/modules/User_Profile/views/user_profile_view.dart"
with open(file_path, "r") as f:
    content = f.read()

content = content.replace("import 'package:alive_dream/app/modules/User_Profile/views/FollowersScreen.dart';", "import 'package:alive_dream/app/modules/User_Profile/views/FollowersScreen.dart';\nimport 'package:alive_dream/app/modules/User_Profile/views/CloseFriendsScreen.dart';")
content = content.replace("Get.to(() => const FollowersScreen()); // Should be Close Friends", "Get.to(() => const CloseFriendsScreen());")
content = content.replace("Get.to(() => const FollowersScreen());", "Get.to(() => const FollowersScreen());")

with open(file_path, "w") as f:
    f.write(content)
