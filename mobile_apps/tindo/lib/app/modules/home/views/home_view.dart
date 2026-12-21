import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/show_post_view.dart';
import 'package:chat_all_u_can/app/modules/story/views/InstagramStoryTray.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../../My_App/controllers/my_app_controller.dart';
import 'notification_screen.dart';
import 'package:chat_all_u_can/app/modules/home/views/search_user_final.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class HomeView extends StatefulWidget {
  final int initialTabIndex;
  const HomeView({Key? key, this.initialTabIndex = 1}) : super(key: key);

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  MyAppController myAppController = Get.put(MyAppController());

  String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: PreferredSize(
          preferredSize: Size(Get.width, 56),
          child: SafeArea(
            child: AppBar(
              toolbarHeight: 56,
              automaticallyImplyLeading: false,
              elevation: 0,
              backgroundColor: Colors.white,
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              title: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => Get.to(() => const UserProfileView()),
                    child: Obx(
                      () => Container(
                        height: 36,
                        width: 36,
                        clipBehavior: Clip.hardEdge,
                        decoration: const BoxDecoration(shape: BoxShape.circle),
                        child: (userProfile.value.isEmpty || userProfile.value == "null")
                            ? CircleAvatar(
                                backgroundColor: Colors.grey.withOpacity(0.1),
                                radius: 18,
                                backgroundImage: (getstorage.read('Gender') == "male")
                                    ? AssetImage(AppImages.maleUser)
                                    : AssetImage(AppImages.femaleUser),
                              )
                            : CachedNetworkImage(
                                placeholder: (context, url) =>
                                    AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                fit: BoxFit.cover,
                                imageUrl: _resolveImageStatic(userProfile.value),
                                errorWidget: (context, url, error) =>
                                    AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    "Chat All U Can",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      fontFamily: 'abold',
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.search, size: 26, color: Colors.black87),
                    onPressed: () => Get.to(() => SearchUserFinal()),
                  ),
                  GestureDetector(
                    onTap: () => Get.to(() => const NotificationScreen()),
                    child: Stack(
                      alignment: Alignment.topRight,
                      children: [
                        const Icon(Icons.notifications_none_outlined,
                            size: 26, color: Colors.black87),
                        Obx(
                          () => unreadNotificationCount.value > 0
                              ? Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle),
                                  constraints: const BoxConstraints(
                                      minWidth: 10, minHeight: 10),
                                )
                              : const SizedBox.shrink(),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
        body: Column(
          children: [
            // Instagram-Style Stories Section (Image 4)
            const InstagramStoryTray(),
            Divider(height: 1, thickness: 0.8, color: Colors.grey.shade200),
            // Home Feed Posts
            const Expanded(
              child: ShowPostView(hideAppBar: true, postType: 0),
            ),
          ],
        ),
      ),
    );
  }
}
