import 'dart:convert';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/getall_post_model.dart';
import 'package:chat_all_u_can/app/API_Models/post_giftsend_model.dart' as postgift;
import 'package:chat_all_u_can/app/API_Services/delet_post_services.dart';
import 'package:chat_all_u_can/app/API_Services/getall_post_services.dart';
import 'package:chat_all_u_can/app/API_Services/postgiftsend_service.dart';
import 'package:chat_all_u_can/app/API_Services/sendlike_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class UserPostController extends GetxController {
  GetAllPostModel? getAllPostModel;
  postgift.PostGiftSendServiceModel? postGiftSendServiceModel;
  var isLoding = true.obs;
  var postData;
  var commentCount = <int>[].obs;
  var giftshow = false.obs;
  @override
  void onInit() {
    // TODO: implement onInit
    super.onInit();
    getPost();
  }

  Future getPost() async {
    try {
      isLoding.value = true;
      var data = await GetAllPostServices()
          .getAllpostServices(postType: 1, secoundUserId: userID);
      
      if (data != null && data["userPost"] != null) {
        postData = data["userPost"];
        getAllPostModel = GetAllPostModel.fromJson(data);
        
        commentCount.clear();
        getAllPostModel!.userPost!.forEach((element) {
          int count = 0;
          if (element.comment != null) {
            count = int.tryParse(element.comment.toString()) ?? 0;
          }
          commentCount.add(count);
        });
      }
    } catch (e) {
      log("Error fetching user posts: $e");
    } finally {
      isLoding.value = false;
      update();
    }
  }

  /// ==== SendLike ==== \\\
  Future<void> sendLike(int index, String postID) async {
    postData[index]["isLike"] =
        postData[index]["isLike"] == false ? true : false;

    if (postData[index]["isLike"] == true) {
      getAllPostModel!.userPost![index].userLike!.add(UserLike(
          userId: userID,
          profileImage: userProfile.value,
          name: userName,
          postId: postID));
    } else {
      getAllPostModel!.userPost![index].userLike!.removeLast();
    }
    update();
    await SendLikeServices().sendLike(postData[index]["_id"].toString());
    // getPost();
    update();
  }

  /// ==== send gift === \\\\
  Future sendGift(
      {required String giftId,
      required String postId,
      required int index,
      required coin}) async {
    getAllPostModel!.userPost![index].userGift?.add(UserGift(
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

  //// ======= Delet Post Locally ========= \\\\\
  void removePostLocally(String postId) {
    if (postData != null) {
      postData.removeWhere((p) => p["_id"] == postId);
      update();
    }
  }

  //// ======= Delet Post ========= \\\\\
  Future deletePostIs(String postId) async {
    var data = await DeletePostService.deletePost(postId);
    if (data["status"] == true) {
      removePostLocally(postId);
      getPost();
    } else {
      log("====== ${data["status"]}");
    }
  }
}
