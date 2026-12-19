import 'dart:convert';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/success_purchase_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import 'app_url.dart';

class SuccessPurchasService extends GetxService {
   successPurchas({String? coinPlanId, String? paymentGateway, int? customCoin, double? amount}) async {
    final url = Uri.parse(Constant.BASE_URL + Constant.successPurchaseUri);

    final headers = {
      'key': Constant.SECRET_KEY,
      "Content-Type": "application/json; charset=UTF-8",
    };

    final Map<String, dynamic> bodyMap = {
      'userId': userID,
      "paymentGateway": paymentGateway ?? "RAZORPAY",
    };
    if (coinPlanId != null && coinPlanId.isNotEmpty) {
      bodyMap["coinPlanId"] = coinPlanId;
    }
    if (customCoin != null && customCoin > 0) {
      bodyMap["customCoin"] = customCoin;
    }
    if (amount != null && amount > 0) {
      bodyMap["amount"] = amount;
    }

    final response = await http.post(url, headers: headers, body: jsonEncode(bodyMap));

    if (response.statusCode == 200) {
      var data = jsonDecode(response.body);
      log("Response Body :: ${response.body}");
      return SuccessPurchaseModel.fromJson(data);
    } else {
      throw Exception('Failed to record purchase.');
    }
  }
}
