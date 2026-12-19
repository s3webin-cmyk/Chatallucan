import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Models/vipplan_model.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class VipController extends GetxController {
  var isVipLoading = false.obs;
  var vipPlans = <VipPlan>[].obs;
  var selectedPlan = Rxn<VipPlan>();
  
  var rxIsVip = false.obs;
  var rxUserCoins = 0.obs;

  @override
  void onInit() {
    super.onInit();
    rxIsVip.value = isVip.value;
    rxUserCoins.value = userCoins.value;
    
    ever(userCoins, (val) => rxUserCoins.value = val);
    ever(isVip, (val) => rxIsVip.value = val);

    fetchVipPlans();
  }

  Future<void> fetchVipPlans() async {
    try {
      isVipLoading.value = true;
      final response = await http.get(
        Uri.parse(Constant.BASE_URL + Constant.vipPlanList),
        headers: {"key": Constant.SECRET_KEY},
      );

      if (response.statusCode == 200) {
        var data = VipPlanModel.fromJson(jsonDecode(response.body));
        if (data.status == true) {
          vipPlans.value = data.plans ?? [];
          if (vipPlans.isNotEmpty) {
            selectedPlan.value = vipPlans[0];
          }
        }
      }
    } catch (e) {
      debugPrint("Fetch VIP Plans Error: $e");
    } finally {
      isVipLoading.value = false;
    }
  }

  Future<void> purchaseVip() async {
    if (selectedPlan.value == null) {
      Fluttertoast.showToast(msg: "Please select a plan");
      return;
    }

    if (rxUserCoins.value < selectedPlan.value!.coin!) {
      Fluttertoast.showToast(msg: "Insufficient Stars! Please recharge.");
      return;
    }

    try {
      isVipLoading.value = true;
      final response = await http.post(
        Uri.parse(Constant.BASE_URL + Constant.purchaseVipUrl),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "userId": userID,
          "planId": selectedPlan.value!.id,
        }),
      );

      var data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['status'] == true) {
        isVip.value = true;
        userCoins.value -= selectedPlan.value!.coin!;
        Fluttertoast.showToast(msg: "VIP Purchased successfully!", backgroundColor: ThemeColor.pink);
        Get.back(); // Return to profile
      } else {
        Fluttertoast.showToast(msg: data['message'] ?? "Purchase failed");
      }
    } catch (e) {
      debugPrint("Purchase VIP Error: $e");
      Fluttertoast.showToast(msg: "An error occurred during purchase");
    } finally {
      isVipLoading.value = false;
    }
  }
}
