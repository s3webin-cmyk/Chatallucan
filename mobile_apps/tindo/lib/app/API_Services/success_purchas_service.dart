import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/success_purchase_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import 'app_url.dart';

class SuccessPurchasService extends GetxService {
   static Map<String, dynamic> buildPurchaseBody({
    String? coinPlanId,
    String? paymentGateway,
    int? customCoin,
    double? amount,
    String? paymentIntentId,
    String? paymentId,
    String? orderId,
    String? signature,
    String? purchaseToken,
    String? productId,
  }) {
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
    if (paymentIntentId != null && paymentIntentId.isNotEmpty) {
      bodyMap["paymentIntentId"] = paymentIntentId;
    }
    if (paymentId != null && paymentId.isNotEmpty) {
      bodyMap["paymentId"] = paymentId;
    }
    if (orderId != null && orderId.isNotEmpty) {
      bodyMap["orderId"] = orderId;
    }
    if (signature != null && signature.isNotEmpty) {
      bodyMap["signature"] = signature;
    }
    if (purchaseToken != null && purchaseToken.isNotEmpty) {
      bodyMap["purchaseToken"] = purchaseToken;
    }
    if (productId != null && productId.isNotEmpty) {
      bodyMap["productId"] = productId;
    }
    return bodyMap;
  }

   successPurchas({
    String? coinPlanId,
    String? paymentGateway,
    int? customCoin,
    double? amount,
    String? paymentIntentId,
    String? paymentId,
    String? orderId,
    String? signature,
    String? purchaseToken,
    String? productId,
  }) async {
    final url = Uri.parse(Constant.BASE_URL + Constant.successPurchaseUri);

    final headers = AuthHeaders.headers(json: true);

    final bodyMap = buildPurchaseBody(
      coinPlanId: coinPlanId,
      paymentGateway: paymentGateway,
      customCoin: customCoin,
      amount: amount,
      paymentIntentId: paymentIntentId,
      paymentId: paymentId,
      orderId: orderId,
      signature: signature,
      purchaseToken: purchaseToken,
      productId: productId,
    );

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
