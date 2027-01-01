import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../API_Models/get_withdraw_model.dart';
import 'app_url.dart';

class GetWithdrawService extends GetxService {
  Future<GetWithdrawModel?> getWithdrawService() async {
    final response = await http.get(Uri.parse(Constant.BASE_URL + Constant.getWithdrawalUri), headers: AuthHeaders.headers());

    log("GetWithdrawService response :: ${response.body}");
    if (response.statusCode == 200) {
      return GetWithdrawModel.fromJson(jsonDecode(response.body));
    } else {
      log('GetWithdraw StatusCode :- ${response.statusCode}');
    }
    return null;
  }
}
