import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/getsingle_post_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class GetSinglePostServices extends GetxService {
  Future<GetSinglePostModel?> getSinglepost(
      {required String secoundUserId, required String postID}) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);

    log("====USER ID = $userID postID===$postID");
    var queryParameters = {
      "loginUser": userID,
      "userId": secoundUserId,
      "postId": postID
    };

    final response = await http.get(
        Uri.https(
            url, Constant.getSinglePostUrl, queryParameters),
        headers: AuthHeaders.headers());

    if (response.statusCode == 200) {
      log("====>> ${response.body}");
      return GetSinglePostModel.fromJson(jsonDecode(response.body));
    } else {
      log("response statusCode := ${response.statusCode}");
    }
    return null;
  }
}
