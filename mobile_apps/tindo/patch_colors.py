import sys

file_path = "lib/app/modules/Show_Post/views/show_post_view.dart"
with open(file_path, "r") as f:
    content = f.read()

# Replace specific Colors.black occurrences with Colors.white
content = content.replace("color: Colors.black, // Ensure solid background per post", "color: Colors.white, // Ensure solid background per post")
content = content.replace("color: Colors.black, // Solid background to prevent bleed from above", "color: Colors.white, // Solid background to prevent bleed from above")
content = content.replace("color: Colors.black,\n                child: GestureDetector(", "color: Colors.white,\n                child: GestureDetector(")

# For the status bar in home_view.dart
home_file = "lib/app/modules/home/views/home_view.dart"
with open(home_file, "r") as f:
    home_content = f.read()

if "SystemUiOverlayStyle" not in home_content:
    import re
    home_content = home_content.replace(
        "appBar: PreferredSize(",
        "appBar: PreferredSize(\n        preferredSize: Size(Get.width, 0),\n        child: AppBar(elevation: 0, backgroundColor: Colors.white, systemOverlayStyle: SystemUiOverlayStyle.dark, toolbarHeight: 0),\n      ),\n      /*"
    )
    # wait, the appbar in home_view has elements. I shouldn't replace it completely.

with open(file_path, "w") as f:
    f.write(content)
