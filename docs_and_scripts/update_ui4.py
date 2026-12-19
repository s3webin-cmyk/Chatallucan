import os

# Update user_profile_view.dart
file1 = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/user_profile_view.dart'
with open(file1, 'r') as f:
    content1 = f.read()

target1 = """                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 4),
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))
                                      ],
                                    ),
                                    child: CircleAvatar(
                                      radius: 40,
                                      backgroundColor: Colors.white,
                                      backgroundImage: CachedNetworkImageProvider(_resolveImageStatic(userProfile.value)),
                                    ),
                                  ),"""

replace1 = """                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))
                                      ],
                                    ),
                                    child: SVIPPendantWidget(
                                      imageUrl: _resolveImageStatic(userProfile.value),
                                      level: int.tryParse(userLevel.value.toString()) ?? 1,
                                      size: 80,
                                      frameId: profile?["currentFrame"]?.toString(),
                                    ),
                                  ),"""
if target1 in content1:
    content1 = content1.replace(target1, replace1)
    with open(file1, 'w') as f:
        f.write(content1)
    print("Updated user_profile_view.dart")
else:
    print("Could not find target block in user_profile_view.dart")


# Update admin_dashboard_view.dart
file2 = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/AdminDashboard/views/admin_dashboard_view.dart'
with open(file2, 'r') as f:
    content2 = f.read()

if "import 'package:alive_dream/app/modules/User_Profile/views/SVIP_Pendant_Widget.dart';" not in content2:
    content2 = content2.replace("import 'package:get/get.dart';", "import 'package:get/get.dart';\nimport 'package:alive_dream/app/modules/User_Profile/views/SVIP_Pendant_Widget.dart';")

target2 = """                    leading: CircleAvatar(
                      backgroundImage: NetworkImage(user["profileImage"] ?? "https://via.placeholder.com/150"),
                    ),"""

replace2 = """                    leading: SVIPPendantWidget(
                      imageUrl: user["profileImage"] ?? "https://via.placeholder.com/150",
                      level: int.tryParse((user["level"] ?? 1).toString()) ?? 1,
                      size: 40,
                      frameId: user["currentFrame"]?.toString(),
                    ),"""

if target2 in content2:
    content2 = content2.replace(target2, replace2)
    with open(file2, 'w') as f:
        f.write(content2)
    print("Updated admin_dashboard_view.dart")
else:
    print("Could not find target block in admin_dashboard_view.dart")
