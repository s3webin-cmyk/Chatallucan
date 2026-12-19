import sys

file_path = "lib/app/modules/User_Profile/views/user_profile_view.dart"
with open(file_path, "r") as f:
    content = f.read()

# Add import
if "UserPostController" not in content:
    content = content.replace("import 'package:alive_dream/app/routes/app_pages.dart';", "import 'package:alive_dream/app/routes/app_pages.dart';\nimport 'package:alive_dream/app/modules/User_Profile/controllers/UserPostController.dart';\nimport 'package:alive_dream/app/modules/User_Profile/views/UserProfilePosts.dart';\nimport 'package:cached_network_image/cached_network_image.dart';")

# Add controller
if "UserPostController userPostController" not in content:
    content = content.replace("UserProfileController userProfileController = Get.put(UserProfileController());", "UserProfileController userProfileController = Get.put(UserProfileController());\n  UserPostController userPostController = Get.put(UserPostController());")

# Replace moments tab
old_moments = """  Widget _buildMomentsTab() {
    return GridView.builder(
      padding: const EdgeInsets.all(10),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: 3,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.grey.withOpacity(0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Icon(Icons.image, color: Colors.grey),
          ),
        );
      },
    );
  }"""

new_moments = """  Widget _buildMomentsTab() {
    return Obx(() {
      if (userPostController.isLoding.value) {
        return const Center(child: CircularProgressIndicator());
      }
      if (userPostController.postData == null || userPostController.postData.isEmpty) {
        return const Center(child: Text("No moments yet", style: TextStyle(color: Colors.grey)));
      }
      return GridView.builder(
        padding: const EdgeInsets.all(10),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: userPostController.postData.length > 9 ? 9 : userPostController.postData.length,
        itemBuilder: (context, index) {
          var post = userPostController.postData[index];
          String? imageUrl = post["postImage"] ?? post["coverImage"] ?? post["profileImage"];
          return GestureDetector(
            onTap: () {
              Get.to(() => const UserProfilePostScreen());
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: imageUrl != null && imageUrl.isNotEmpty 
                  ? CachedNetworkImage(
                      imageUrl: _resolveImageStatic(imageUrl), 
                      fit: BoxFit.cover,
                      errorWidget: (c,u,e) => const Center(child: Icon(Icons.image, color: Colors.grey)),
                    )
                  : const Center(child: Icon(Icons.videocam, color: Colors.grey)),
              ),
            ),
          );
        },
      );
    });
  }"""

content = content.replace(old_moments, new_moments)

with open(file_path, "w") as f:
    f.write(content)
