
import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Broadcast_Screen_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Golive_controller.dart';

class BroadCastScreen extends StatefulWidget {
  const BroadCastScreen({super.key});

  @override
  State<BroadCastScreen> createState() => _BroadCastScreenState();
}

class _BroadCastScreenState extends State<BroadCastScreen> {
  GoLiveController goLiveController = Get.put(GoLiveController());
  BroadcastScreenController broadcastScreenController = Get.put(BroadcastScreenController());
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final deviceRatio = Get.width / Get.height;
    return WillPopScope(
      onWillPop: () async {
        broadcastScreenController.cameraController?.pausePreview();
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GetBuilder<BroadcastScreenController>(
          builder: (controller) {
            return Center(
              child: (broadcastScreenController.cameraController != null)
                  ? Stack(
                      children: [
                        Transform.scale(
                          scale: 1 / broadcastScreenController.cameraController!.value.aspectRatio / deviceRatio,
                          child: Center(
                            child: CameraPreview(
                              broadcastScreenController.cameraController!,
                            ),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            children: [
                              const SizedBox(
                                height: 30,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                      broadcastScreenController.cameraController?.pausePreview();
                                      Get.back();
                                    },
                                    child: Container(
                                      height: 33,
                                      width: 33,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.black.withOpacity(0.2),
                                      ),
                                      child: Icon(Icons.close, color: ThemeColor.white),
                                    ),
                                  )
                                ],
                              ),
                              const Spacer(),
                              // Mode Selector (Centered above main controls)
                              if (isMultiLiveActive || isAudioBoardActive)
                                Column(
                                  children: [
                                    Obx(() {
                                      bool isStandard = !broadcastScreenController.isMultiLiveEnabled.value && !broadcastScreenController.isAudioLiveEnabled.value;
                                      return Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: ThemeColor.black54,
                                          borderRadius: BorderRadius.circular(30),
                                          border: Border.all(color: ThemeColor.blackOverlay, width: 1),
                                        ),
                                        child: SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Private Mode
                                              _buildModeOption(
                                                title: "Private",
                                                icon: Icons.lock_outline,
                                                isSelected: isStandard,
                                                onTap: () {
                                                  broadcastScreenController.isMultiLiveEnabled.value = false;
                                                  broadcastScreenController.isAudioLiveEnabled.value = false;
                                                },
                                              ),
                                              // Multi-Guest Mode
                                              if (isMultiLiveActive)
                                                _buildModeOption(
                                                  title: "Multi",
                                                  icon: Icons.groups,
                                                  isSelected: broadcastScreenController.isMultiLiveEnabled.value,
                                                  onTap: () {
                                                    broadcastScreenController.isMultiLiveEnabled.value = true;
                                                    broadcastScreenController.isAudioLiveEnabled.value = false;
                                                  },
                                                ),
                                              // Audio Board Mode
                                              if (isAudioBoardActive)
                                                _buildModeOption(
                                                  title: "Audio",
                                                  icon: Icons.mic,
                                                  isSelected: broadcastScreenController.isAudioLiveEnabled.value,
                                                  onTap: () {
                                                    broadcastScreenController.isAudioLiveEnabled.value = true;
                                                    broadcastScreenController.isMultiLiveEnabled.value = false;
                                                  },
                                                ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  GestureDetector(
                                    onTap: () {
                                    Get.bottomSheet(
                                      isScrollControlled: true,
                                      barrierColor: Colors.black54,
                                      Container(
                                        height: 240,
                                        padding: const EdgeInsets.only(bottom: 25),
                                        decoration: BoxDecoration(
                                            color: ThemeColor.blackback,
                                            borderRadius: const BorderRadius.only(
                                                topRight: Radius.circular(25), topLeft: Radius.circular(25))),
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          crossAxisAlignment: CrossAxisAlignment.center,
                                          children: [
                                            const SizedBox(height: 12),
                                            Align(
                                              alignment: Alignment.center,
                                              child: Container(
                                                height: 5,
                                                width: 60,
                                                decoration: BoxDecoration(
                                                  borderRadius: BorderRadius.circular(50),
                                                  color: Colors.white24,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              "Update Cover Photo",
                                              style: TextStyle(fontFamily: 'abold', fontSize: 18, color: ThemeColor.white),
                                            ),
                                            const SizedBox(height: 5),
                                            Divider(
                                              height: 1,
                                              color: ThemeColor.white10,
                                              thickness: 0.8,
                                            ),
                                            const SizedBox(height: 15),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 20),
                                              child: InkWell(
                                                onTap: () {
                                                  Get.back();
                                                  broadcastScreenController.cameraImage();
                                                },
                                                child: Container(
                                                  height: 54,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(15),
                                                    color: Colors.white.withOpacity(0.08),
                                                    border: Border.all(color: Colors.white10),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(Icons.camera_alt_outlined, color: ThemeColor.pink, size: 24),
                                                      const SizedBox(width: 15),
                                                      Text(
                                                        "Take a photo",
                                                        style: TextStyle(fontFamily: 'amidum', fontSize: 16, color: ThemeColor.white),
                                                      )
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 20),
                                              child: InkWell(
                                                onTap: () {
                                                  Get.back();
                                                  broadcastScreenController.pickImage();
                                                },
                                                child: Container(
                                                  height: 54,
                                                  alignment: Alignment.center,
                                                  decoration: BoxDecoration(
                                                    borderRadius: BorderRadius.circular(15),
                                                    color: Colors.white.withOpacity(0.08),
                                                    border: Border.all(color: Colors.white10),
                                                  ),
                                                  child: Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Icon(Icons.photo_library_outlined, color: ThemeColor.pink, size: 24),
                                                      const SizedBox(width: 15),
                                                      Text(
                                                        "Choose from gallery",
                                                        style: TextStyle(fontFamily: 'amidum', fontSize: 16, color: ThemeColor.white),
                                                      )
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(height: 10),
                                          ],
                                        ),
                                      ),
                                    );
                                    },
                                    child: Stack(
                                      children: [
                                        Obx(
                                          () => Container(
                                            height: Get.height / 7.2,
                                            width: Get.width / 3.8,
                                            decoration: (broadcastScreenController.proImage == null)
                                                ? BoxDecoration(
                                                    image: DecorationImage(
                                                        image: NetworkImage(userProfile.value), fit: BoxFit.cover),
                                                    color: ThemeColor.graymidum,
                                                    borderRadius: BorderRadius.circular(15),
                                                    border: Border.all(color: Colors.white24, width: 1),
                                                  )
                                                : BoxDecoration(
                                                    image: DecorationImage(
                                                        image: FileImage(broadcastScreenController.proImage!),
                                                        fit: BoxFit.cover),
                                                    color: ThemeColor.graymidum,
                                                    borderRadius: BorderRadius.circular(15),
                                                    border: Border.all(color: ThemeColor.pink, width: 1.5),
                                                  ),
                                            foregroundDecoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(15),
                                              gradient: LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [
                                                    Colors.transparent,
                                                    Colors.transparent,
                                                    Colors.black.withOpacity(0.4),
                                                    Colors.black.withOpacity(0.7),
                                                  ]),
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 10,
                                          left: 0,
                                          right: 0,
                                          child: Center(
                                            child: Text(
                                              "Update Cover",
                                              style: TextStyle(
                                                  color: ThemeColor.white, fontFamily: 'abold', fontSize: 13, shadows: [Shadow(color: Colors.black, blurRadius: 4)]),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () async {
                                      if (goLiveController.isLoading.value) return;
                                      // Step 1: Stop the camera and close this screen FIRST.
                                      // This releases the camera hardware before Agora tries to claim it.
                                      await broadcastScreenController.stopCamera();
                                      Get.back();
                                      // Step 2: Short delay to let the OS fully release the camera hardware.
                                      await Future.delayed(const Duration(milliseconds: 400));
                                      // Step 3: Now start the room.
                                      goLiveController.userGoLive(
                                        userId: userID,
                                        isMultiLive: broadcastScreenController.isMultiLiveEnabled.value,
                                        isAudioLive: broadcastScreenController.isAudioLiveEnabled.value,
                                        coverImage: broadcastScreenController.proImage,
                                      );
                                    },
                                    child: Container(
                                      alignment: Alignment.center,
                                      height: 52,
                                      width: Get.width / 2.2,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            ThemeColor.pink,
                                            ThemeColor.pink.withOpacity(0.85),
                                          ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: ThemeColor.pink.withOpacity(0.4),
                                            blurRadius: 15,
                                            offset: const Offset(0, 6),
                                          )
                                        ],
                                      ),
                                      child: Obx(
                                        () => Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            goLiveController.isLoading.value
                                                ? const Center(child: CupertinoActivityIndicator(color: ThemeColor.blackOverlay))
                                                : Row(
                                                    mainAxisAlignment: MainAxisAlignment.center,
                                                    children: [
                                                      Image.asset(
                                                        "Images/Center_Tab/video-camera.png",
                                                        color: ThemeColor.blackOverlay,
                                                        height: 25,
                                                        width: 25,
                                                      ),
                                                      const SizedBox(
                                                        width: 10,
                                                      ),
                                                      Text(
                                                        "GO LIVE",
                                                        style: TextStyle(
                                                          fontFamily: 'abold',
                                                          color: ThemeColor.white,
                                                          fontSize: 19,
                                                          letterSpacing: 1.2,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  GestureDetector(
                                    onTap: () {
                                      broadcastScreenController.switchCamera();
                                    },
                                    child: Container(
                                      height: Get.height / 17,
                                      width: Get.width / 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.black.withOpacity(0.3),
                                      ),
                                      padding: const EdgeInsets.all(10),
                                      child: Image.asset(
                                        "Images/Center_Tab/flipcamera.png",
                                        color: Colors.white,
                                      ),
                                    ),
                                  )
                                ],
                              ),
                              const SizedBox(
                                height: 10,
                              ),
                            ],
                          ),
                        ),
                        ),
                      ],
                    )
                  : Container(
                      height: Get.height,
                      width: Get.width,
                      color: Colors.black,
                    ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildModeOption({required String title, required IconData icon, required bool isSelected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: isSelected ? LinearGradient(colors: [ThemeColor.pink, ThemeColor.pink.withOpacity(0.8)]) : null,
          color: isSelected ? null : Colors.transparent,
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.white60, size: 18),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white60,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
