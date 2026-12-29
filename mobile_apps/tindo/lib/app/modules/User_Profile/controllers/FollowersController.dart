import 'dart:developer';

import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/followers_model.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';

import '../../../API_Services/followers_services.dart';

class FollowersController extends GetxController {
  List data = <UserFollow>[].obs;
  var isNoData = false.obs;

  @override
  void onInit() {
    // TODO: implement onInit
    followerUserList();
    super.onInit();
  }

  Future followerUserList() async {
    try {
      var data1 = await FollowersServices().followersServices("followers");
      if (data1 != null && data1["userFollow"] is List) {
        data = List.from(data1["userFollow"]);
      } else {
        data = [];
      }
      isNoData.value = data.isEmpty;
    } catch (e) {
      log("followerUserList error: $e");
      data = [];
      isNoData.value = true;
    }
    update();
  }

  Future followRequest(int index) async {
    final row = data[index];
    final targetId = (row["from"] is Map ? row["from"]["_id"] : (row["userId"] ?? row["from"]))?.toString() ?? "";
    if (targetId.isEmpty) return;
    FollowRequestServices().followRequestServices(targetId);
  }

  void isFollowss(int index) {
    data[index]["friends"] = data[index]["friends"] == false ? true : false;
    update();
  }
}
