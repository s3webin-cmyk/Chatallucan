import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

import '../API_Models/follow_request_model.dart';
import '../data/APP_variables/AppVariable.dart';

class FollowRequestServices extends GetxService {
  Future<FollowRequestModel?> followRequestServices(String userToId) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);
    log("UserToID : $userToId userFromId : $userID");

    final queryParameters = {"userToId": userToId, "userFromId": userID};

    final response = await http.post(
      Uri.https(url, Constant.followRequestUrl, queryParameters),
      headers: AuthHeaders.headers(),
    );

    if (response.statusCode == 200) {
      log("========>>>>${response.body}");
      return FollowRequestModel.fromJson(jsonDecode(response.body));
    } else {
      log("StattusCode:-${response.statusCode}");
    }
    return null;
  }
}
