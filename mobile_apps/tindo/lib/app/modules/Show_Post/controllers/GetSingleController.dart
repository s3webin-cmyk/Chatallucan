import 'dart:convert';
import 'dart:developer';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/getgift_model.dart';
import 'package:chat_all_u_can/app/API_Models/getsingle_post_model.dart';
import 'package:chat_all_u_can/app/API_Models/post_giftsend_model.dart' as postgift;
import 'package:chat_all_u_can/app/API_Services/block_request_services.dart';
import 'package:chat_all_u_can/app/API_Services/get_singlepost_services.dart';
import 'package:chat_all_u_can/app/API_Services/getgift_services.dart';
import 'package:chat_all_u_can/app/API_Services/postgiftsend_service.dart';
import 'package:chat_all_u_can/app/API_Services/report_services.dart';
import 'package:chat_all_u_can/app/API_Services/sendlike_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class GetSinglePostController extends GetxController {
  var selectedGiftIndex;
  var isLoding = true.obs;
  var giftLoading = true.obs;
  var isLike = false.obs;
  var giftshow = false.obs;
  var items = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50];
  var dropdownvalue = 1.obs;
  var commentCount = <int>[].obs;
  var getGiftList = <Gift>[].obs;
  SingingCharacter? character = SingingCharacter.sexualContent;
  var report = "sexual Content".obs;
  GetSinglePostModel? getSinglePostModel;
  postgift.PostGiftSendServiceModel? postGiftSendServiceModel;
  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    selectedGiftIndex = 0.obs;
  }

  Future getPost(
      {required String secounduserID, required String postID}) async {
    isLoding.value = true;
    var data = await GetSinglePostServices()
        .getSinglepost(secoundUserId: secounduserID, postID: postID);
    getSinglePostModel = data;
    isLike.value = getSinglePostModel!.userPost![0].isLike!;
    getSinglePostModel!.userPost!.forEach((element) {
      commentCount.add(element.comment!.toInt());
    });
    isLoding.value = false;
    update();
  }

  /////==== Block User ==== \\\\\
  Future blockRequest(
      {required String blockUser,
      required String secounduserID,
      required String postID}) async {
    var data = await BlockRequestServices().blockRequestServices(blockUser);
    if (data!.status == true) {
      Get.back();
      getPost(secounduserID: secounduserID, postID: postID);
    }
  }

  void reportRedio(SingingCharacter? value, int reportindex) {
    character = value;
    if (reportindex == 0) {
      report.value = "sexual Content";
    } else if (reportindex == 1) {
      report.value = "Violent Content";
    } else if (reportindex == 2) {
      report.value = "child abuse";
    } else if (reportindex == 3) {
      report.value = "spam";
    } else if (reportindex == 4) {
      report.value = "Other";
    }
    update();
  }

  Future sendReport({
    required String postID,
    required String postimage,
  }) async {
    var data = await ReportServices().postReportServices(
        postID: postID,
        report: report.value,
        image: postimage,
        reportType: "0");
    if (data!.status == true) {
      Fluttertoast.showToast(
          msg: "Send Report",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          timeInSecForIosWeb: 1,
          backgroundColor: ThemeColor.white,
          textColor: ThemeColor.blackback,
          fontSize: 16.0);
      Get.back();
    }
  }

  //// ==== SendLike ==== \\\\
  Future<void> sendLike(int index, String postID) async {
    isLike.value = isLike.value == false ? true : false;

    if (isLike.value == true) {
      getSinglePostModel!.userPost![index].userLike!.add(UserLike(
          userId: userID,
          profileImage: userProfile.value,
          name: userName,
          postId: postID));
    } else {
      getSinglePostModel!.userPost![index].userLike!.removeLast();
    }
    update();
    await SendLikeServices()
        .sendLike(getSinglePostModel!.userPost![index].id.toString());
    // getPost();
    update();
  }

  //// ==== FetchGiftList ==== \\\\
  Future fetchGiftlist() async {
    try {
      giftLoading(true);
      var getGiftData = await GetGiftService.getGift();
      getGiftList.value = getGiftData.gift!;
      log("Get Gift Data Is :- ${jsonEncode(getGiftData)}");
    } finally {
      giftLoading(false);
    }
  }

  /// ==== send gift === \\\\
  Future sendGift(
      {required String giftId,
      required String postId,
      required int index,
      required coin}) async {
    getSinglePostModel!.userPost![index].userGift?.add(UserGift(
        gift: "",
        id: giftId,
        userId: userID,
        profileImage: userProfile.value,
        name: userName,
        postId: postId));
    postGiftSendServiceModel = await PostGiftSendService.postGiftSend(
      giftId: giftId,
      userId: userID,
      postId: postId,
      coin: coin,
    );
    log("Post Gift Data Is :- ${jsonEncode(postGiftSendServiceModel)}");
  }

  setGift() async {
    giftshow.value = true;
    Get.back();
    update();
    await Future.delayed(const Duration(seconds: 1)).then((value) {
      giftshow.value = false;
    });

    update();
  }
}
