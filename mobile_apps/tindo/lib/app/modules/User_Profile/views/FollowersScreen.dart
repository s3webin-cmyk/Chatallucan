import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/FollowersController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../home/views/VerificationTick.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class FollowersScreen extends StatefulWidget {
  const FollowersScreen({Key? key}) : super(key: key);

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  FollowersController followersController = Get.put(FollowersController());

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87, size: 22),
            onPressed: () => Get.back(),
          ),
          title: const Text(
            "Followers",
            style: TextStyle(fontFamily: 'abold', fontSize: 20, color: Colors.black87),
          ),
          centerTitle: false,
        ),
        body: NotificationListener<OverscrollIndicatorNotification>(
          onNotification: (overscroll) {
            overscroll.disallowIndicator();
            return false;
          },
          child: GetBuilder<FollowersController>(
            builder: (controller) => (followersController.data.isNotEmpty)
                ? ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    shrinkWrap: true,
                    itemCount: followersController.data.length,
                    separatorBuilder: (context, index) => const Divider(height: 20, color: Color(0xFFF1F3F5)),
                    itemBuilder: (context, index) {
                      final item = followersController.data[index]["from"];
                      if (item == null) return const SizedBox.shrink();
                      return GestureDetector(
                        onTap: () => Get.off(SecondUserProfileView(
                          userID: item["_id"] ?? "",
                        )),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey.shade300, width: 1),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: CachedNetworkImage(
                                  imageUrl: _resolveImage("${item["profileImage"]}"),
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.person, color: Colors.black26),
                                  ),
                                  errorWidget: (context, url, error) => Container(
                                    color: Colors.grey.shade100,
                                    child: const Icon(Icons.person, color: Colors.black26),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item["name"] ?? "User",
                                      style: const TextStyle(
                                        fontFamily: 'abold',
                                        fontSize: 16,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  VerificationTick(
                                    totalViews: item["totalViews"] ?? 0,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () {
                                if (followersController.data[index]["friends"] == true) {
                                  // Unfollow / Friends dialog
                                  showDialog(
                                    context: context,
                                    builder: (context) {
                                      return Dialog(
                                        backgroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 56,
                                                height: 56,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: Colors.red.shade50,
                                                ),
                                                child: const Icon(Icons.person_remove_rounded, color: Colors.redAccent, size: 28),
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                "Unfollow ${item["name"]}?",
                                                style: const TextStyle(
                                                  fontSize: 17,
                                                  fontFamily: 'abold',
                                                  color: Colors.black87,
                                                ),
                                                textAlign: TextAlign.center,
                                              ),
                                              const SizedBox(height: 24),
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: OutlinedButton(
                                                      onPressed: () => Get.back(),
                                                      style: OutlinedButton.styleFrom(
                                                        side: BorderSide(color: Colors.grey.shade300),
                                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                                      ),
                                                      child: const Text("Cancel", style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: ElevatedButton(
                                                      onPressed: () {
                                                        followersController.followRequest(index);
                                                      },
                                                      style: ElevatedButton.styleFrom(
                                                        backgroundColor: const Color(0xFFFF2D55),
                                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                                      ),
                                                      child: const Text("Unfollow", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                } else {
                                  followersController.followRequest(index);
                                }
                              },
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 18),
                                decoration: BoxDecoration(
                                  color: (followersController.data[index]["friends"] == true)
                                      ? const Color(0xFFFF2D55)
                                      : const Color(0xFF0095F6),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: (followersController.data[index]["friends"] == true)
                                          ? const Color(0xFFFF2D55).withOpacity(0.25)
                                          : const Color(0xFF0095F6).withOpacity(0.25),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    )
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  (followersController.data[index]["friends"] == true) ? "Friends" : "Follow Back",
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  )
                : Center(
                    child: AppMediaImage(AppImages.nodataImage,
                      height: 200,
                      width: 200,),
                  ),
          ),
        ),
      ),
    );
  }

  String _resolveImage(String url) {
    if (url.isEmpty) return "";
    if (url.startsWith("http")) return url;
    return "${Constant.BASE_URL}$url";
  }
}
