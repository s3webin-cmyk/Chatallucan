import 'dart:convert';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/getgift_services.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';

import '../../../API_Models/getgift_model.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class LiveStreamingController extends GetxController {
  var selectedGiftIndex;
  var items = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50];
  var dropdownvalue = 1.obs;
  var giftLoading = true.obs;
  var getGiftList = <Gift>[].obs;
  var viewerList = <dynamic>[].obs;
  @override
  void onInit() {
    selectedGiftIndex = 0.obs;
    // TODO: implement onInit
    super.onInit();
    fetchGiftlist();
  }

  Future fetchGiftlist() async {
    try {
      giftLoading(true);
      var getGiftData = await GetGiftService.getGift();
      if (getGiftData?.gift != null) {
        getGiftList.value = getGiftData!.gift!;
        log("Get Gift Data Is :- ${jsonEncode(getGiftData)}");
      } else {
        getGiftList.clear();
      }
    } catch (e) {
      log("Error fetching gift list: $e");
      getGiftList.clear();
    } finally {
      giftLoading(false);
    }
  }

  Future<void> closeLive(String liveStreamingId, {String? liveUserMongoId, String? userId, bool? isAdminClose}) async {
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
          if (isAdminClose != null) "isAdminClose": isAdminClose,
        }),
      );
      if (response.statusCode == 200) {
        log("Live session closed successfully: $liveStreamingId");
        
        // Refresh home live list
        try {
          if (Get.isRegistered<HomeController>()) {
            Get.find<HomeController>().thumbList();
          }
        } catch (e) {
          log("Error refreshing HomeController: $e");
        }
        // Refresh party live list
        try {
          if (Get.isRegistered<PartyController>()) {
            Get.find<PartyController>().fetchPartyData();
          }
        } catch (e) {
          log("Error refreshing PartyController: $e");
        }
      } else {
        log("Failed to close live session: ${response.body}");
      }
    } catch (e) {
      log("Error calling closeLive API: $e");
    }
  }

  Future<void> followUser(int index, String userToId) async {
    var data = await FollowRequestServices().followRequestServices(userToId);
    if (data?.status == true) {
      Fluttertoast.showToast(msg: "Followed successfully");
      update();
    }
  }

  Future<void> claimStreamingReward(String liveUserMongoId) async {
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/") 
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
          : Constant.BASE_URL;
      final response = await http.get(
        Uri.parse("$baseUrlClean/liveUser/claimReward?liveUserMongoId=$liveUserMongoId"),
        headers: {"key": Constant.SECRET_KEY},
      );
      var data = jsonDecode(response.body);
      if (data is Map && data["status"] == true) {
        Fluttertoast.showToast(
          msg: (data["message"] ?? "Reward claimed!").toString(),
          backgroundColor: ThemeColor.pink,
        );
        update();
      } else {
        Fluttertoast.showToast(
          msg: (data is Map ? data["message"] : null)?.toString() ?? "Unable to claim reward",
          backgroundColor: ThemeColor.red,
        );
      }
    } catch (e) {
      log("Error claiming reward: $e");
    }
  }
}
