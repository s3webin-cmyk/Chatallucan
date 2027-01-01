import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/liveend_history_model.dart';

import 'app_url.dart';

class LiveEndHistoryServices extends GetxService {
  Future<LiveEndHistoryModel?> liveEndServices(
      {required liveStreamingID}) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);

    final queryParameters = {
      "liveStreamingId": liveStreamingID,
    };
    final response = await http.get(
      Uri.https(url, Constant.liveEndHistoryUri, queryParameters),
      headers: AuthHeaders.headers(),
    );

    if (response.statusCode == 200) {
      log("========>>>>${response.body}");
      return LiveEndHistoryModel.fromJson(jsonDecode(response.body));
    } else {
      log("LiveStriminEnd StattusCode:-${response.statusCode}");
    }
    return null;
  }
}
