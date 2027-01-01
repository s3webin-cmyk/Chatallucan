import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class RankingServices {
  static var client = http.Client();

  static Future<Map<String, dynamic>?> getRanking(String type) async {
    try {
      var response = await client.get(
        Uri.parse("${Constant.BASE_URL}${Constant.getRanking}?type=$type"),
        headers: AuthHeaders.headers(),
      );

      if (response.statusCode == 200) {
        log("Ranking $type Response: ${response.body}");
        return jsonDecode(response.body);
      } else {
        log("Ranking API Error: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      log("Ranking Exception: $e");
      return null;
    }
  }
}
