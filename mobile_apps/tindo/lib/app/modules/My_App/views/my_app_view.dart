import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:chat_all_u_can/app/WebPages/privacyPolicyWeb.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/coins_view.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messages_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/messages_view.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Golive_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/Broadcast_Screen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Request_Verification.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/show_post_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/QuickLogincontrooler.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/splash_screen_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/home_view.dart';
import 'package:chat_all_u_can/app/API_Services/userprofile_services.dart';
import 'package:chat_all_u_can/app/modules/home/views/PartyView.dart';
import 'package:chat_all_u_can/app/modules/home/views/VideoChatPanelView.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/AddPostScreen.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';

class MyApp extends StatefulWidget {
  final int? index;
  const MyApp({super.key, this.index});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final MyAppController controller = Get.isRegistered<MyAppController>()
      ? Get.find<MyAppController>()
      : Get.put(MyAppController());
  final MessagesController messagesController = Get.isRegistered<MessagesController>()
      ? Get.find<MessagesController>()
      : Get.put(MessagesController());
  final QuickLoginController quickLoginController = Get.isRegistered<QuickLoginController>()
      ? Get.find<QuickLoginController>()
      : Get.put(QuickLoginController());

  @override
  void initState() {
    super.initState();
    requestPermissionsSafely([
      Permission.camera,
      Permission.microphone,
      Permission.location,
      Permission.locationWhenInUse,
      Permission.storage,
    ]);

    // Deferring state changes to the end of the frame
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (widget.index != null) {
        controller.tabIndex = widget.index!;
      }
      await AgeVerificationDialog.ensureVerified();
      if (Get.isRegistered<SplashScreenController>()) {
        Get.find<SplashScreenController>().ensureGlobalSocketConnected();
      }
      await DeepLinkRoomService.init();
      await DeepLinkRoomService.markAppReady();
      // Session loading moved to main.dart to prevent race conditions in feed initialization
      // Removed automatic bottom sheet login trigger to use dedicated LoginView
    });
  }

  @override
  Widget build(BuildContext context) {
    return GetBuilder<MyAppController>(
      builder: (controller2) => Scaffold(
        backgroundColor: Colors.white,
        body: IndexedStack(
          index: controller.tabIndex.clamp(0, 4),
          children: [
            HomeView(initialTabIndex: 1), // Index 0: Home (Feed only)
            const PartyView(),            // Index 1: Party
            const VideoChatPanelView(),   // Index 2: Video Chat (directly after Party)
            MessagesView(),               // Index 3: Chat
            UserProfileView(),            // Index 4: Mine (Profile)
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              height: 68, // Consistent base height, SafeArea handles insets
              child: Row(
                children: [
                  Expanded(child: _navItem(0, AppImages.homefill, AppImages.homeunfill, "Home")),
                  Expanded(child: _navItem(1, null, null, "Party")),
                  Expanded(child: _navItem(2, null, null, "Video Chat", isVideoChat: true)),
                  Expanded(child: _navItem(3, AppImages.massagefill, AppImages.massageunfill, "Chat", hasNotification: true)),
                  Expanded(child: _navItem(4, null, null, "Mine", isProfile: true)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(
    int index,
    String? activeImg,
    String? inactiveImg,
    String label, {
    bool hasNotification = false,
    bool isProfile = false,
    bool isVideoChat = false,
  }) {
    bool isSelected = controller.tabIndex.clamp(0, 4) == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        controller.changeTabIndex(index);
        if (index == 3) messagesController.chatThumbList();
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Stack(
            children: [
              isProfile
                  ? Icon(isSelected ? Icons.person : Icons.person_outline,
                      size: 25, color: isSelected ? ThemeColor.pink : Colors.grey)
                  : isVideoChat
                      ? Icon(isSelected ? Icons.videocam_rounded : Icons.videocam_outlined,
                          size: 25, color: isSelected ? ThemeColor.pink : Colors.grey)
                      : activeImg != null
                          ? Image.asset(
                              isSelected ? activeImg : inactiveImg!,
                              height: 23,
                              color: isSelected ? ThemeColor.pink : Colors.grey,
                            )
                          : Icon(isSelected ? Icons.party_mode : Icons.party_mode_outlined,
                              size: 25, color: isSelected ? ThemeColor.pink : Colors.grey),
              if (hasNotification)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    height: 8,
                    width: 8,
                    decoration: BoxDecoration(
                      color: ThemeColor.pink,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isSelected ? ThemeColor.pink : Colors.grey,
              fontFamily: isSelected ? 'abold' : 'amidum',
            ),
          ),
        ],
      ),
    );
  }
}
