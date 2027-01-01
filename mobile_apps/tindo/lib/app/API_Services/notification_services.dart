import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/notification_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class NotificationServices extends GetxService {
  Future<NotificationModel?> notificationServics() async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);

    final queryParameters = {"userId": userID};

    final response = await http.get(
      Uri.https(url, Constant.notificationUri, queryParameters),
      headers: AuthHeaders.headers(),
    );
    if (response.statusCode == 200) {
      return NotificationModel.fromJson(jsonDecode(response.body));
    } else {
      log("statusCode:- ${response.statusCode}");
    }
    return null;
  }

  Future markNotificationsAsRead() async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);

    final queryParameters = {"userId": userID};

    final response = await http.patch(
      Uri.https(url, "/notification/markRead", queryParameters),
      headers: AuthHeaders.headers(),
    );
    if (response.statusCode == 200) {
      log("Notifications marked as read");
    } else {
      log("markRead statusCode:- ${response.statusCode}");
    }
  }
}
