import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class UserProfileServices extends GetxService {
  userProfileServices(String userId, String secoundUser) async {
    try {
      String url = Constant.getDomainFromURL(Constant.BASE_URL);
      final queryParameters = {"loginUserId": userId, "profileUserId": secoundUser};

      final response = await http.get(Uri.https(url, Constant.userProfileUrl, queryParameters),
          headers: AuthHeaders.headers()).timeout(const Duration(seconds: 15));
      
      if (response.statusCode == 200) {
        log("${response.statusCode}");
        log("Response Status code :: ${response.statusCode} Body :: ${response.body}");
        return jsonDecode(response.body);
      } else {
        log("UserProfile API Error: Status ${response.statusCode}");
        return null;
      }
    } catch (e) {
      log("UserProfile API Exception: $e");
      return null;
    }
  }
}
