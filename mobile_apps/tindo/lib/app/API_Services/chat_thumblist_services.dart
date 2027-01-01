import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import '../API_Models/chat_thumblist_model.dart';
import 'app_url.dart';

class ChatThumbListServices extends GetxService {
  Future<ChatThumbListModel?> chatThumbList() async {
    try {
      String resolvedUserId = userID;
      if (resolvedUserId.isEmpty) {
        resolvedUserId = getstorage.read("userId") ?? getstorage.read("userID") ?? "";
      }
      String url = Constant.getDomainFromURL(Constant.BASE_URL);
      final queryParameters = {"userId": resolvedUserId};
      log("All messages list ::queryParameters $queryParameters");

      final response = await http.get(
        Uri.https(url, Constant.chatThumbListUrl, queryParameters),
        headers: AuthHeaders.headers(),
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        log("All messages list :: ${response.body}");
        return ChatThumbListModel.fromJson(jsonDecode(response.body));
      } else {
        log("Status Code:-${response.statusCode}");
      }
    } catch (e, stack) {
      log("chatThumbList service error: $e\n$stack");
    }
    return null;
  }
}
