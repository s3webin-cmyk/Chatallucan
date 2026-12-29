import 'dart:developer';

import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'package:chat_all_u_can/app/API_Services/followingt_services.dart';

import '../../../API_Models/following_model.dart';

class FollowingScreenController extends GetxController {
  List<UserFollow> followingList = [];
  var status = false.obs;
  var isLoding = true.obs;
  var listNull = false.obs;
  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    followingUserList();
  }

  Future followingUserList() async {
    try {
      isLoding.value = true;
      var data = await FollowingServices().followingServices("following");
      log("=================$data");
      followingList = data?.userFollow ?? [];
      listNull.value = followingList.isEmpty;
    } catch (e) {
      log("followingUserList error: $e");
      followingList = [];
      listNull.value = true;
    } finally {
      isLoding.value = false;
    }
    update();
  }

  Future followRequest(int index) async {
    final targetId = followingList[index].to?.id?.toString() ?? "";
    if (targetId.isEmpty) return;
    var data = await FollowRequestServices().followRequestServices(targetId);
    if (data?.status == true) {
      followingUserList();
      status = false.obs;
      Get.back();
    }
  }
}
