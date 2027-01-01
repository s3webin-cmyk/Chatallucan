import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/location_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class UserLocation extends GetxService {
  String country = "";
  static Future<LocationModel?> userLocation() async {
    try {
      final resposne = await http
          .get(Uri.parse(ApiUrl.userLocationURL))
          .timeout(const Duration(seconds: 4));

      if (resposne.statusCode == 200) {
        return LocationModel.fromJson(jsonDecode(resposne.body));
      }
    } catch (_) {}
    return null;
  }
}
