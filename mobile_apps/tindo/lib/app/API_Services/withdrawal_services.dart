import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/withdrawal_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import 'app_url.dart';

class WithdrawalServices extends GetxService {
  Future<WithdrawalModel?>? withdrawalServices(
      {required String paymentGateway, required String details, required int diamond}) async {
    final body = jsonEncode({
      "userId": userID,
      "paymentGateway": paymentGateway,
      "details": details,
      "diamond": "$diamond",
    });
    final response = await http.post(
      Uri.parse(Constant.BASE_URL + Constant.withdrawRequest),
      headers: AuthHeaders.headers(json: true),
      body: body,
    );
    log("Response body withdraw service :: ${response.body}");
    if (response.statusCode == 200) {
      var data = await jsonDecode(response.body);
      return WithdrawalModel.fromJson(data);
    } else {
      log("Withdrawal States Code :- ${response.statusCode}");
    }
    return null;
  }
}
