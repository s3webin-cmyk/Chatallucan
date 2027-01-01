import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import '../API_Models/user_thumblist_model.dart';
import 'app_url.dart';

class UserThumbListService extends GetxService {
  Future<UserThumbListModel?> userThumblistService() async {
    // Guard: if userID is not yet set (user not logged in), skip the API call
    if (userID.isEmpty) {
      log("UserThumbListService: userID is empty, skipping API call");
      return null;
    }

    String url = Constant.getDomainFromURL(Constant.BASE_URL);
    final queryParameters = {"loginUserId": userID};

    final response = await http.get(Uri.https(url, Constant.userThumbListUrl, queryParameters),
        headers: AuthHeaders.headers());

    if (response.statusCode == 200) {
      log("User thumb list Data :: ${response.body}");
      final model = UserThumbListModel.fromJson(jsonDecode(response.body));
      // Return null if API says status:false so controller uses fallback data
      if (model.status == false) {
        log("UserThumbListService: API returned status:false — ${model.message}");
        return null;
      }
      return model;
    } else {
      log("User thumb list statuscode :: ${response.statusCode}");
    }
    return null;
  }
}

// https://work12.digicean.com/liveUser/liveHostList
