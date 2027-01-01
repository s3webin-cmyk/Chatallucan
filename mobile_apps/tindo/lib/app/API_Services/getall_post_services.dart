import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class GetAllPostServices extends GetxService {
  /// postType == ALL==0 And ProfilePost==1
  getAllpostServices({required int postType, String? secoundUserId}) async {

    String url = Constant.getDomainFromURL(Constant.BASE_URL);
    Map<String, String> queryParameters = {};
    String path;
    if (postType == 0) {
      // 0: For You (mixed video/live)
      path = "/post/forYou";
    } else if (postType == 2) {
      // 2: Story Tab (permanent images)
      path = "/post/storiesFeed";
    } else {
      // 1 or default: Profile Post
      path = Constant.getPostUrl.startsWith("/") ? Constant.getPostUrl : "/${Constant.getPostUrl}";
      if (secoundUserId != null) {
        queryParameters["userId"] = secoundUserId;
      }
    }
    
    // Safety: Always include loginUser for block/permission checks
    queryParameters["loginUser"] = userID;
    
    // Construct URI cleanly to avoid double slashes
    String baseUrlClean = Constant.BASE_URL.endsWith("/") 
        ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
        : Constant.BASE_URL;
    String pathClean = path.startsWith("/") ? path : "/$path";
    
    Uri uri = Uri.parse("$baseUrlClean$pathClean").replace(queryParameters: queryParameters);

    log("Requesting Posts: $uri");

    final response = await http.get(uri, headers: AuthHeaders.headers());
    log("Constant.statusCode::::${response.statusCode}");

    if (response.statusCode == 200) {
      log("Constant.response::::${response.body}");

      log("Get All posts body ::  ${response.body}");
      return jsonDecode(response.body);
    } else {
      log("response statusCode := ${response.statusCode}");
    }
    return null;
  }
}
