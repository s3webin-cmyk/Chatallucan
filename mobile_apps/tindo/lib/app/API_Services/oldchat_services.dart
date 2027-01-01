import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/oldchat_model.dart';

import 'app_url.dart';

class OldChatServices extends GetxService {
  Future<OldChatModel?> oldChatServices({required String topicId}) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);
    final queryParameters = {"topicId": topicId};

    final response = await http.get(
      Uri.https(url, Constant.oldChatUri, queryParameters),
      headers: AuthHeaders.headers(),
    );
    if (response.statusCode == 200) {
      log("=======respons = ${response.body}");
      return OldChatModel.fromJson(jsonDecode(response.body));
    } else {
      log("response:-${response.statusCode}");
    }
    return null;
  }
}
