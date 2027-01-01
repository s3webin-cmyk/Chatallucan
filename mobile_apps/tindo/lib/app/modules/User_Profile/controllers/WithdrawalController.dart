import 'dart:convert';
import 'dart:developer';

import 'package:flutter/cupertino.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/getwithdraw_service.dart';
import 'package:chat_all_u_can/app/API_Services/withdrawal_services.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

import '../../../API_Models/get_withdraw_model.dart';
import '../../../API_Models/get_withdraw_request_list.dart';
import '../../../API_Services/exchange_services.dart';
import '../../../API_Services/userprofile_services.dart';
import '../../../API_Services/app_url.dart';
import '../../../data/APP_variables/AppVariable.dart';
import 'package:http/http.dart' as http;

class WithdrawalController extends GetxController {
  GetWithdrawModel? getWithdrawModel;
  GetWithdrawRequestList? withdrawList;
  RxBool isLoading = false.obs;
  RxBool withdrawalLoading = false.obs;
  RxBool getWithdrawListLoading = false.obs;
  RxBool exchangeLoading = false.obs;
  @override

  void onInit() {
    // TODO: implement onInit
    super.onInit();
    getWithdrawal();
    getWithdrawList();
    getVerificationStatus();
  }

  Future getVerificationStatus() async {
    try {
      var profileData = await UserProfileServices().userProfileServices(userID, userID);
      if (profileData != null && profileData["status"] == true) {
        isVerified.value = parseSafeBool(profileData["userProfile"]["isVerified"]);
        log("Verification status refreshed: ${isVerified.value}");
      }
    } catch (e) {
      log("Error refreshing verification status: $e");
    }
  }

  final List dropdownValues = [];
  RxString selectedValue = "".obs;

  TextEditingController enterBankDetails = TextEditingController();
  TextEditingController enterAmount = TextEditingController(); // Added for specific amount

  Future getWithdrawal() async {
    try {
      isLoading.value = true;
      var data = await GetWithdrawService().getWithdrawService();
      getWithdrawModel = data;
      for (int i = 0; i < getWithdrawModel!.withdraw!.length; i++) {
        dropdownValues.add(getWithdrawModel!.withdraw![i].name.toString());
      }
      selectedValue.value = dropdownValues.isNotEmpty ? dropdownValues[0] : ""; // Set the selected value if the list is not empty

      // selectedValue.value = dropdownValues[0];
    } catch (e) {
      log("Get Withdrawal Error $e");
    } finally {
      isLoading.value = false;
    }
  }

  String getHintText() {
    final items = getWithdrawModel?.withdraw;
    if (items == null || items.isEmpty) {
      return "Select an option from the dropdown";
    }
    for (final withdraw in items) {
      if (withdraw.name == selectedValue.value) {
        return withdraw.details ?? "Select an option from the dropdown";
      }
    }
    return "Select an option from the dropdown";
  }

  @override
  void onClose() {
    enterBankDetails.dispose();
    enterAmount.dispose();
    super.onClose();
  }

  Future withdrawal() async {
    try {
      withdrawalLoading(true);
      log("userID :: $userID");
      log("User coin :: ${userDiamond.value}");
      log("enterBankDetails.text :: ${enterBankDetails.text}");
      log("v ${selectedValue.value}");
      if (enterBankDetails.text.isBlank != true && enterAmount.text.isNotEmpty) {
        int requestedAmount = int.tryParse(enterAmount.text) ?? 0;
        
        if (requestedAmount <= 0) {
          Fluttertoast.showToast(msg: "Please enter a valid amount!");
          return;
        }

        if (requestedAmount > userDiamond.value) {
          Fluttertoast.showToast(msg: "Insufficient coins!");
          return;
        }

        var data = await WithdrawalServices()
            .withdrawalServices(paymentGateway: selectedValue.value, diamond: requestedAmount, details: enterBankDetails.text);
        if (data!.status == true) {
          Fluttertoast.showToast(
              msg: "Request sent successfully!",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.CENTER,
              timeInSecForIosWeb: 1,
              backgroundColor: ThemeColor.pink,
              textColor: ThemeColor.white,
              fontSize: 16.0);
          Get.back();
        } else {
          Get.back();
          Fluttertoast.showToast(
              msg: "${data.message}",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.CENTER,
              timeInSecForIosWeb: 1,
              backgroundColor: ThemeColor.pink,
              textColor: ThemeColor.white,
              fontSize: 16.0);
        }
      } else {
        Fluttertoast.showToast(
            msg: "Enter your $selectedValue details!",
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.CENTER,
            timeInSecForIosWeb: 1,
            backgroundColor: ThemeColor.pink,
            textColor: ThemeColor.white,
            fontSize: 16.0);
      }
    } catch (e) {
      Fluttertoast.showToast(
          msg: "$e",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          timeInSecForIosWeb: 1,
          backgroundColor: ThemeColor.pink,
          textColor: ThemeColor.white,
          fontSize: 16.0);
    } finally {
      withdrawalLoading(false);
    }
  }

  Future getWithdrawList() async {
    try {
      getWithdrawListLoading(true);
      String uri = Constant.getDomainFromURL(Constant.BASE_URL);
      final params = {"userId": userID};
      var url = Uri.https(uri, Constant.getWithdrawList, params);
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json; charset=UTF-8',
          "key": Constant.SECRET_KEY,
        },
      );
      log("Response body getWithdrawList ::  ${response.body}");
      if (response.statusCode == 200) {
        var data = await jsonDecode(response.body);
        withdrawList = GetWithdrawRequestList.fromJson(data);
      } else {
        log("Withdrawal States Code :- ${response.statusCode}");
      }
      return null;
    } catch (e) {
      log("$e");
    } finally {
      getWithdrawListLoading(false);
    }
  }

  Future exchangeDiamonds(int coins) async {
    try {
      exchangeLoading(true);
      bool success = await ExchangeServices().exchangeDiamondsToCoins(coins);
      if (success) {
        Fluttertoast.showToast(
            msg: "Exchange successful!",
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.CENTER,
            backgroundColor: ThemeColor.pink,
            textColor: ThemeColor.white);
        
        // Refresh profile data to update coins/diamonds
        var profileData = await UserProfileServices().userProfileServices(userID, userID);
        if (profileData != null && profileData["status"] == true) {
          userCoins.value = profileData["userProfile"]["coin"] ?? 0;
          userDiamond.value = profileData["userProfile"]["diamond"] ?? 0;
          getstorage.write("userCoins", userCoins.value);
          getstorage.write("userDiamond", userDiamond.value);
        }
      } else {
        Fluttertoast.showToast(
            msg: "Exchange failed. Please try again.",
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.CENTER,
            backgroundColor: ThemeColor.pink,
            textColor: ThemeColor.white);
      }
    } catch (e) {
      log("Exchange Error $e");
    } finally {
      exchangeLoading(false);
    }
  }
}
