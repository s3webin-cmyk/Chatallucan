import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'package:http/http.dart' as http;

import 'package:flutter/cupertino.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/getall_post_model.dart';
import 'package:chat_all_u_can/app/API_Models/getgift_model.dart';
import 'package:chat_all_u_can/app/API_Models/post_giftsend_model.dart' as postgift;
import 'package:chat_all_u_can/app/API_Services/getgift_services.dart';
import 'package:chat_all_u_can/app/API_Services/sendlike_services.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

import '../../../API_Services/block_request_services.dart';
import '../../../API_Services/create_post_services.dart';
import '../../../API_Services/getall_post_services.dart';
import '../../../API_Services/userthumblist_service.dart';
import '../../../API_Services/postgiftsend_service.dart';
import '../../../API_Services/app_url.dart';
import '../../../API_Services/auth_headers.dart';
import '../../../API_Services/report_services.dart';
import '../../../API_Services/follow_request_services.dart';
import '../../../data/APP_variables/AppVariable.dart';

class ShowPostController extends GetxController {
  //TODO: Implement ShowPostController

  File? proImage;
  TextEditingController discription = TextEditingController();
  var postLoding = false.obs;

  /// gift ///
  var items = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50];
  var dropdownvalue = 1.obs;
  var selectedGiftIndex;
  SingingCharacter? character = SingingCharacter.sexualContent;
  var report = "sexual Content".obs;

  ///API///
  GetAllPostModel? getAllPostModel;
  var isLoding = true.obs;
  List postData = [];
  
  // Tab-specific data storage to prevent overwriting
  // Key 0: For You, Key 2: Story, etc.
  var typeSpecificData = <int, List>{}.obs;
  
  var videoOnlyData = <dynamic>[].obs;
  List listofPost = <UserPost>[].obs;
  var notData = false.obs;
  var currentFeedType = 0; // 0: For You, 2: Story

  var getGiftList = <Gift>[].obs;

  var showLikeList = <UserLike>[].obs;
  var commentCount = <int>[].obs;
  var giftLoading = true.obs;
  var giftshow = false.obs;

  postgift.PostGiftSendServiceModel? postGiftSendServiceModel;

  @override
  void onInit() {
    selectedGiftIndex = 0.obs;
    super.onInit();
    getPost();
  }

  Future getPost({int type = 0}) async {
    try {
      isLoding.value = true;
      notData.value = false;
      
      // Update tracking
      currentFeedType = type;
      
      // Safety check: wait for userID to be populated from storage if it's empty
      if (userID.isEmpty) {
        dev.log("ShowPostController: userID is empty, waiting...");
        await Future.delayed(const Duration(milliseconds: 1000));
        userID = getstorage.read("UserID") ?? "";
      }

      dev.log("Fetching posts for userID: $userID, Type: $type");
      Map<String, dynamic>? data = await GetAllPostServices().getAllpostServices(postType: type);
      
      if (data == null || data["userPost"] == null) {
        dev.log("ShowPostController: API returned null or invalid data");
        notData.value = true;
      } else {
        final rawPosts = data["userPost"];
        final List fetchedData = ((rawPosts is List) ? rawPosts : []).where((p) => p["isLive"] != true).toList();
        
        // Store in global list (for backward compatibility) and type-specific list
        postData = fetchedData;
        typeSpecificData[type] = fetchedData;
        
        dev.log("ShowPostController: Received ${fetchedData.length} posts for type $type");
        
        // Build the typed model (best effort — for liked state, comments, etc.)
        try {
          getAllPostModel = GetAllPostModel.fromJson(data);
        } catch (e) {
          dev.log("ShowPostController: Model parse warning (non-critical): $e");
        }
        
        // Populate commentCount from raw data directly
        commentCount.clear();
        for (int i = 0; i < fetchedData.length; i++) {
          final c = fetchedData[i]["comment"];
          commentCount.add(c is int ? c : (int.tryParse(c?.toString() ?? "0") ?? 0));
        }
        
        if (fetchedData.isEmpty) {
          dev.log("ShowPostController: fetchedData is empty after fetch");
          notData.value = true;
        } else {
          dev.log("ShowPostController: Loaded ${fetchedData.length} items successfully");
          notData.value = false;
        }

        // --- FEED SEGREGATION ---
        if (type == 0) {
          // For You: Include all posts so Vertical Feed can show them
          videoOnlyData.value = fetchedData.toList();
          dev.log("ShowPostController: 'For You' populated with ${videoOnlyData.length} total list items");
        } else if (type == 2) {
          // Story tab: Explicitly logs images/text data
          final storyPosts = fetchedData.where((p) => 
            (p["video"] == null || p["video"].toString().isEmpty) && 
            (p["isLive"] != true)
          ).toList();
          dev.log("ShowPostController: 'Story' tab populated with ${storyPosts.length} image/text items");
        }
        
        dev.log("ShowPostController: Feed refreshed for type $type");
      }
    } catch (e, stack) {
      dev.log("ShowPostController ERROR: $e");
      dev.log("Stacktrace: $stack");
      notData.value = true;
    } finally {
      isLoding.value = false;
      update();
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
    var data = await ReportServices()
        .postReportServices(postID: postID, report: report.value, image: postimage, reportType: "0");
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

  Future blockRequest({required String blockUser}) async {
    var data = await BlockRequestServices().blockRequestServices(blockUser);
    if (data!.status == true) {
      Get.back();
      getPost();
    }
  }

  Future send() async {
    postLoding.value = true;
    await CreatePostServices().createPostServices(discription.text, proImage!, null);
    postLoding.value = false;
    getPost();
    update();
    Get.back();
  }

  /// ==== SendLike ==== \\\
  Future<void> sendLike(int index, String postID) async {
    // Toggle like in raw postData (always available)
    bool isCurrentlyLiked = postData[index]["isLike"] == true;
    postData[index]["isLike"] = !isCurrentlyLiked;
    
    // Update numerical like count for instant feedback
    int currentLikes = postData[index]["like"] is int 
        ? postData[index]["like"] 
        : (int.tryParse(postData[index]["like"]?.toString() ?? "0") ?? 0);
    
    if (postData[index]["isLike"] == true) {
      postData[index]["like"] = currentLikes + 1;
    } else {
      postData[index]["like"] = currentLikes > 0 ? currentLikes - 1 : 0;
    }

    // Update typed model if available (for live like count display)
    if (getAllPostModel?.userPost != null && index < getAllPostModel!.userPost!.length) {
      final userPost = getAllPostModel!.userPost![index];
      final likes = userPost.userLike;
      if (likes != null) {
        if (postData[index]["isLike"] == true) {
          likes.add(UserLike(userId: userID, profileImage: userProfile.value, name: userName, postId: postID));
        } else if (likes.isNotEmpty) {
          likes.removeLast();
        }
      }
    }
    update();
    await SendLikeServices().sendLike(postData[index]["_id"].toString());
    update();
  }

  /// ==== FetchGiftList ==== \\\
  Future fetchGiftlist() async {
    try {
      giftLoading(true);
      var getGiftData = await GetGiftService.getGift();
      getGiftList.value = getGiftData.gift!;
      dev.log("Get Gift Data Is :- ${jsonEncode(getGiftData)}");
    } finally {
      giftLoading(false);
    }
  }

  /// ==== send gift === \\\\
  Future sendGift({required String giftId, required String postId, required int index, required coin}) async {
    final userPosts = getAllPostModel?.userPost;
    if (userPosts != null && index >= 0 && index < userPosts.length) {
      userPosts[index].userGift?.add(UserGift(
          gift: "", id: giftId, userId: userID, profileImage: userProfile.value, name: userName, postId: postId));
    }
    postGiftSendServiceModel = await PostGiftSendService.postGiftSend(
      giftId: giftId,
      userId: userID,
      postId: postId,
      coin: coin,
    );
    dev.log("Post Gift Data Is :- ${jsonEncode(postGiftSendServiceModel)}");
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

  Future<void> followUser(int index, String userToId) async {
    var data = await FollowRequestServices().followRequestServices(userToId);
    if (data?.status == true) {
      Fluttertoast.showToast(msg: "Followed successfully");
      // Update UI if needed
      update();
    }
  }

  Future<void> incrementViews(String postID, int index) async {
    try {
      // API call
      String url = Constant.BASE_URL;
      if (!url.endsWith("/")) url += "/";
      
      final fullUrl = "${url}post/incrementViews?postId=$postID";
      
      dev.log("Incrementing views for: $fullUrl");
      
      http.post(
        Uri.parse(fullUrl),
        headers: AuthHeaders.headers(),
      ).then((response) {
        dev.log("Increment Views Response: ${response.statusCode} - ${response.body}");
        if (response.statusCode == 200) {
          // Local update if views are displayed
          if (videoOnlyData[index]["views"] != null) {
            videoOnlyData[index]["views"] = (videoOnlyData[index]["views"] as int) + 1;
          }
          update();
        }
      });
    } catch (e) {
      dev.log("Error incrementing views: $e");
    }
  }
}
