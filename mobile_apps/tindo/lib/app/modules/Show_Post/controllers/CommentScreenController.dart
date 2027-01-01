import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/GetSingleController.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/SecoundUserPostController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/UserPostController.dart';

import '../../../API_Models/create_comment_model.dart';
import '../../../API_Services/create_comment_service.dart';
import '../../../API_Services/show_comment_service.dart';
import '../../../data/Model/RelateScreen_Model/RelateScreeen_Comment.dart';

class CommentScreenController extends GetxController {
  TextEditingController commentfield = TextEditingController();
  final ScrollController scrollController = ScrollController();
  ShowPostController showPostController = Get.put(ShowPostController());
  final UserPostController _userPostController = Get.put(UserPostController());
  GetSinglePostController singlePostController = Get.put(GetSinglePostController());
  SecoundPostController secoundPostController = Get.put(SecoundPostController());

  CreateCommentModel? createCommentModel;
  List? commentList;
  var isLoding = true.obs;

  @override
  void onClose() {
    commentfield.dispose();
    scrollController.dispose();
    super.onClose();
  }

  Future<void> sendComment({required String postId, required int index, required int postScreenType}) async {
    /// postScreenType = 0 ===>>Alll Post
    /// postScreenType = 1 ===>>LoginUser Post
    /// postScreenType = 2 ===>>SecoundUser Post
    final text = commentfield.text.trim();
    if (text.isEmpty) return;
    await sendComment1(comment: text, postId: postId);
    if (createCommentModel?.status != true) {
      return;
    }
    relatesCommentData.add(RelatesComment(
      userName: userName,
      userProfile: userProfile.value,
      date: "Just Now",
      userDiscription: text,
      totalViews: 0,
    ));
    if (postScreenType == 0) {
      if (index >= 0 && index < showPostController.commentCount.length) {
        showPostController.commentCount[index] = showPostController.commentCount[index] + 1;
      }
    } else if (postScreenType == 1) {
      if (index >= 0 && index < _userPostController.commentCount.length) {
        _userPostController.commentCount[index] = _userPostController.commentCount[index] + 1;
      }
    } else if (postScreenType == 2) {
      if (index >= 0 && index < secoundPostController.commentCount.length) {
        secoundPostController.commentCount[index] = secoundPostController.commentCount[index] + 1;
      }
    } else if (postScreenType == 3) {
      if (index >= 0 && index < singlePostController.commentCount.length) {
        singlePostController.commentCount[index] = singlePostController.commentCount[index] + 1;
      }
    }
    if (scrollController.hasClients) {
      scrollController.animateTo(scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
    commentfield.clear();
    update();
  }

  Future getUserlist(String postId) async {
    try {
      isLoding.value = true;
      var data = await ShowCommentService().showComment(postId);
      
      if (data != null && data["status"] == true) {
        relatesCommentData.clear();
        commentList = data["comment"];
        log("-------Comment Count: ${commentList?.length}");
        
        if (commentList != null) {
          commentList!.forEach((element) {
            relatesCommentData.add(RelatesComment(
                userName: "${element["name"]}",
                userProfile: "${element["profileImage"]}",
                date: "${element["date"]}",
                userDiscription: "${element["comment"]}",
                totalViews: element["totalViews"] ?? 0));
          });
        }
      } else {
        log("ShowPostController: API returned error or null for comments on post: $postId");
      }
    } catch (e) {
      log("CommentScreenController ERROR: $e");
    } finally {
      isLoding.value = false;
      update();
    }
  }

  Future sendComment1({required String comment, required String postId}) async {
    createCommentModel = await CreateCommentService.createComment(
      comment,
      postId,
    );

    log("Create Comment Data Is : ${jsonEncode(createCommentModel)}");
  }
}
