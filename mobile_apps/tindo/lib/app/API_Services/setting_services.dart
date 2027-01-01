import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../API_Models/setting_model.dart';
import 'app_url.dart';

class SettingService extends GetxService {
  static Future<Settingmodel?> settingService() async {
    try {
      final response = await http.get(
        Uri.parse(Constant.BASE_URL + Constant.settingUrl),
        headers: AuthHeaders.headers(),
      ).timeout(const Duration(seconds: 15));

      log("Setting api url :: ${Constant.BASE_URL + Constant.settingUrl}");
      log("Setting api body :: ${response.body}");

      if (response.statusCode == 200) {
        return Settingmodel.fromJson(jsonDecode(response.body));
      } else {
        log("Setting API Error: Status ${response.statusCode}");
        return null;
      }
    } catch (e) {
      log("Setting API Exception: $e");
      return null;
    }
  }
}
