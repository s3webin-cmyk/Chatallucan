import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import '../API_Models/createchat_topic_model.dart';
import 'app_url.dart';

class CreateChatTopicServices extends GetxService {
  Future<CreateChatTopicModel?> createChatTopic(
      {required String userId2}) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);
    final queryParameters = {"receiverId": userId2, "senderId": userID};
    final response = await http.post(
      Uri.https(
          url, Constant.createChatTopicUrl, queryParameters),
      headers: AuthHeaders.headers(),
    );
    if (response.statusCode == 200) {
      log("========>>>>${response.body}");
      return CreateChatTopicModel.fromJson(jsonDecode(response.body));
    } else {
      log("CreateChat Topic StatusCode:-${response.statusCode}");
    }
    return null;
  }
}
