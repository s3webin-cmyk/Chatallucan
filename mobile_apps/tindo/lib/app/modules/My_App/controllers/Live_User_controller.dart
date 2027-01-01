import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:developer';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

import '../../../API_Services/userprofile_services.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../../../data/Model/CenterTab_Model/HostComment_Model.dart';

class LiveUsercontroller extends GetxController {
  TextEditingController commentController = TextEditingController();
  CameraController? cameraController;
  //
  // Duration duration = Duration();
  // Timer? timer;
//
  bool isRearCameraSelected = true;
  var selectedGiftIndex;
  var selecteTab;

  ///
  var postData;
  var isLoding = true.obs;
  var isfollow = true.obs;

  //////  ==== TIMER ====  //////////
  RxInt hours = 0.obs;
  RxInt minutes = 0.obs;
  RxInt seconds = 0.obs;
  Timer? _timer;

  @override
  void onInit() {
    selectedGiftIndex = 0.obs;
    selecteTab = 1.obs;
    // TODO: implement onInit
    start();
    super.onInit();
  }

  void start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (seconds.value < 59) {
        seconds.value++;
      } else {
        seconds.value = 0;
        if (minutes.value < 59) {
          minutes.value++;
        } else {
          minutes.value = 0;
          hours.value++;
        }
      }
    });
  }

  void sendComment(
      {required String user,
      required String image,
      required String message,
      required String useRID,
      required int totalViews}) {
    dummyCommentList.add(HostComment(
      message: message,
      user: user,
      image: image,
      userID: useRID,
      totalViews: totalViews,
    ));
    commentController.clear();
    update();
  }

  Future profileget(String userID2) async {
    try {
      postData = await UserProfileServices().userProfileServices(userID, userID2);
      if (postData is Map &&
          postData["status"] == true &&
          postData["userProfile"] is Map) {
        final friends = postData["userProfile"]["friends"]?.toString() ?? "";
        isfollow.value = friends == "Following" || friends == "Friends";
      } else {
        isfollow.value = false;
      }
    } catch (e) {
      log("LiveUsercontroller profileget error: $e");
      isfollow.value = false;
    } finally {
      isLoding.value = false;
      update();
    }
  }

  Future<void> closeLive(String liveStreamingId, {String? liveUserMongoId, String? userId}) async {
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/") 
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
          : Constant.BASE_URL;
      final response = await http.post(
        Uri.parse("$baseUrlClean/liveUser/closeLive"),
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
        body: jsonEncode({
          "liveStreamingId": liveStreamingId,
          if (liveUserMongoId != null) "liveUserMongoId": liveUserMongoId,
          if (userId != null) "userId": userId,
        }),
      );
      if (response.statusCode == 200) {
        log("Live session closed successfully: $liveStreamingId");
      } else {
        log("Failed to close live session: ${response.body}");
      }
    } catch (e) {
      log("Error calling closeLive API: $e");
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    _timer = null;
    commentController.dispose();
    super.onClose();
  }
}
