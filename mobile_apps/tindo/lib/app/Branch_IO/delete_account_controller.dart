import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';

class DeleteAccountController extends GetxController {
  var isLoading = true.obs;

  static bool isDeleteSuccess(int statusCode, String body) {
    if (statusCode != 200) return false;
    try {
      final decoded = jsonDecode(body);
      return decoded is Map && decoded["status"] == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> deleteAccount(String userId) async {
    Get.dialog(barrierColor: Colors.transparent, const Center(
      child: CircularProgressIndicator(
        color: Colors.pinkAccent,
      ),
    ));
    try {
      String uri = Constant.getDomainFromURL(Constant.BASE_URL);
      final queryParameters = {"userId": userId};
      var url = Uri.https(uri, Constant.deleteAccount, queryParameters);
      log("Delete Account url ::$url");
      var response = await http.delete(url, headers: AuthHeaders.headers());
      log("delete Account Response :: ${response.body}");
      if (isDeleteSuccess(response.statusCode, response.body)) {
        AuthHeaders.clearToken();
        await Fluttertoast.showToast(
          msg: "Account Delete SuccessFully",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          timeInSecForIosWeb: 1,
          backgroundColor: Colors.black.withOpacity(0.35),
          textColor: Colors.white,
          fontSize: 16.0,
        );

        Get.offAll(const MyApp());
      } else {
        if (Get.isDialogOpen == true) Get.back();
        Fluttertoast.showToast(msg: "Failed to delete account");
      }
    } catch (e) {
      if (Get.isDialogOpen == true) Get.back();
      log("Api Response Error :: $e");
    }
  }
}
