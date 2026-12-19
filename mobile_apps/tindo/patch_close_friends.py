import sys

file_path = "lib/app/modules/User_Profile/views/CloseFriendsScreen.dart"
with open(file_path, "r") as f:
    content = f.read()

import re

# We want to change the Follow Back logic to "Add" logic.
# Wait, let's just make it simpler.
content = content.replace('Text("Following"', 'Text("Added"')
content = content.replace('Text("Follow Back"', 'Text("Add"')
content = content.replace('Get.off(SecondUserProfileView(', 'Get.to(SecondUserProfileView(') # fix off to to

with open(file_path, "w") as f:
    f.write(content)
