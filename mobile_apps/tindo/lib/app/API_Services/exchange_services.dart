import 'dart:convert';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'app_url.dart';

class ExchangeServices extends GetxService {
  Future<bool> exchangeDiamondsToCoins(int diamonds) async {
    try {
      final body = jsonEncode({
        "userId": userID,
        "diamond": diamonds,
      });

      final response = await http.post(
        Uri.parse(Constant.BASE_URL + "redeem/exchange"),
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          "key": Constant.SECRET_KEY
        },
        body: body,
      );

      log("Response body exchange service :: ${response.body}");

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['status'] ?? false;
      } else {
        log("Exchange Status Code :- ${response.statusCode}");
      }
    } catch (e) {
      log("Error in exchangeDiamondsToCoins: $e");
    }
    return false;
  }
}
