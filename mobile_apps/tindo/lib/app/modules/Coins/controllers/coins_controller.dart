import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../../../API_Services/app_url.dart';
import '../../../API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Models/wallet_stats_model.dart';
import 'package:chat_all_u_can/app/API_Models/agent_model.dart';
import '../../Splash_Screen/controllers/splash_screen_controller.dart';
import '../../../API_Models/success_purchase_model.dart';
import '../../../API_Services/success_purchas_service.dart';

import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:chat_all_u_can/app/PaymentMethod/payu_pay.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:chat_all_u_can/app/PaymentMethod/stripe_pay.dart';
import 'package:chat_all_u_can/app/data/APP_variables/payment_releted.dart';
import '../../../API_Services/coinsplan_services.dart';
import '../../../API_Models/coinsplan_model.dart';
import 'package:package_info_plus/package_info_plus.dart';

class CoinsController extends GetxController with GetSingleTickerProviderStateMixin {
  static String resolvePlanCurrency(dynamic plan) {
    final sym = (plan?.currencySymbol ?? "").toString().trim();
    switch (sym) {
      case '₹':
        return 'INR';
      case '€':
        return 'EUR';
      case '£':
        return 'GBP';
      case '\$':
        return 'USD';
      default:
        return 'USD';
    }
  }

  late TabController tabController;
  bool _tabControllerInitialized = false;
  
  var isLoading = false.obs;
  var walletStats = Rxn<WalletStatsModel>();
  var agents = <Agent>[].obs;
  
  // Current user balances
  var stars = 0.obs;
  var diamonds = 0.obs;
  var vipStars = 0.obs; // 1 VIP Star = 100 Diamonds
  var vipCoins = 0.obs; // 1 VIP Coin = 10 Diamonds
  var hideDiamondsForVip1 = false.obs;
  
  // Plans
  var directPlans = <WalletPlan>[].obs;
  var agentPackages = <WalletPlan>[].obs;
  
  // Multi-step Agent Flow
  var currentStep = 0.obs;
  var selectedPackage = Rxn<WalletPlan>();
  var selectedAgent = Rxn<Agent>();

  // Legacy variables for RefillCoin compatibility
  var paymentChoice1 = true.obs;
  var paymentChoice2 = false.obs;
  var paymentChoice3 = false.obs;
  var coinPlan = "".obs;
  var coins = <int>[].obs;
  var offer = <int>[].obs;
  var price = <double>[].obs;
  var coinsPlanModel = Rxn<dynamic>(); 
  
  // Payment Gateway Fallbacks
  late Razorpay razorpay;
  var selectedPlanId = "".obs;

  @override
  void onInit() {
    tabController = TabController(length: 2, vsync: this);
    _tabControllerInitialized = true;
    fetchWalletStats();
    fetchVerifiedAgents();
    fetchCoinPlans();
    
    // Initialize Razorpay
    razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleRazorSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorError);
    
    super.onInit();
  }

  Future<void> fetchCoinPlans() async {
    try {
      final model = await CoinsPlanServices().coinsPlanSrevices();
      if (model != null && model.coinPlan != null && model.coinPlan!.isNotEmpty) {
        coinsPlanModel.value = model;
        coins.clear();
        offer.clear();
        price.clear();
        for (var p in model.coinPlan!) {
          coins.add(p.coin?.toInt() ?? 0);
          offer.add(p.extraCoin?.toInt() ?? 0);
          price.add(p.dollar?.toDouble() ?? 0.0);
        }
      }
    } catch (e) {
      log("Error fetching coin plans: $e");
    }
  }

  @override
  void onClose() {
    if (_tabControllerInitialized) {
      tabController.dispose();
    }
    razorpay.clear();
    super.onClose();
  }

  void _handleRazorSuccess(PaymentSuccessResponse response) async {
    isLoading.value = true;
    SuccessPurchaseModel? data = await SuccessPurchasService().successPurchas(
      coinPlanId: selectedPlanId.value,
      paymentGateway: "RAZORPAY",
      paymentId: response.paymentId,
      orderId: response.orderId,
      signature: response.signature,
    );
    isLoading.value = false;
    
    if (data?.status == true) {
      stars.value += data?.history?.coin?.toInt() ?? 0;
      Fluttertoast.showToast(msg: "Payment Successful!");
      Get.back(); // Close payment sheet
    }
  }

  void _handleRazorError(PaymentFailureResponse response) {
    Fluttertoast.showToast(msg: "Payment Failed: ${response.message}");
  }

  static int parseSafeInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return num.tryParse(value.toString().trim())?.toInt() ?? fallback;
  }

  void applyWalletStatsResponse(dynamic rawJson) {
    if (rawJson is! Map) return;
    final map = Map<String, dynamic>.from(rawJson);
    final data = WalletStatsModel.fromJson(map);
    if (data.status == true) {
      walletStats.value = data;
      final dataMap = map["data"] is Map ? Map<String, dynamic>.from(map["data"]) : const <String, dynamic>{};
      stars.value = data.data?.stars ?? 0;
      diamonds.value = data.data?.coins ?? 0;
      vipStars.value = parseSafeInt(dataMap["starBalance"]);
      vipCoins.value = parseSafeInt(dataMap["vipCoinBalance"]);
      userVipStars.value = vipStars.value;
      userVipCoins.value = vipCoins.value;
      final vipLv = parseSafeInt(dataMap["vipLevel"], fallback: userVipLevel.value);
      hideDiamondsForVip1.value = dataMap["hideDiamondsForVip1"] == true || vipLv == 1;
      directPlans.assignAll(data.data?.directPlans ?? []);
      agentPackages.assignAll(data.data?.agentPackages ?? []);
    }
  }

  Future<void> fetchWalletStats() async {
    try {
      isLoading.value = true;
      final url = Uri.parse("${Constant.BASE_URL}${Constant.walletStats}?userId=$userID");
      final response = await http.get(url, headers: AuthHeaders.headers());

      if (response.statusCode == 200) {
        try {
           final rawJson = jsonDecode(response.body);
           applyWalletStatsResponse(rawJson);
        } catch (e) {
          log("Error parsing wallet stats: $e");
        }
      }
    } catch (e) {
      log("Error fetching wallet stats: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchVerifiedAgents() async {
    try {
      final url = Uri.parse("${Constant.BASE_URL}${Constant.getVerifiedAgents}");
      final response = await http.get(url, headers: AuthHeaders.headers());

      if (response.statusCode == 200) {
        try {
          var data = AgentModel.fromJson(jsonDecode(response.body));
          if (data.status == true) {
            agents.assignAll(data.agents ?? []);
          }
        } catch (e) {
          log("Error parsing agents: $e");
        }
      }
    } catch (e) {
      log("Error fetching verified agents: $e");
    }
  }

  Future<void> convertVipCurrency(String direction, int amount) async {
    try {
      isLoading.value = true;
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}wallet/convert"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "direction": direction, "amount": amount}),
      );
      final res = jsonDecode(response.body);
      if (res['status'] == true) {
        Fluttertoast.showToast(msg: res['message'] ?? "Converted!", backgroundColor: Colors.green);
        await fetchWalletStats();
      } else {
        Fluttertoast.showToast(msg: res['message'] ?? "Conversion failed");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Conversion error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<Map<String, dynamic>?> playStarGame(int starBet) async {
    try {
      isLoading.value = true;
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}wallet/playStarGame"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "starBet": starBet}),
      );
      final res = jsonDecode(response.body);
      Fluttertoast.showToast(msg: res['message'] ?? "Spin complete!");
      if (res['status'] == true) {
        await fetchWalletStats();
      }
      return res;
    } catch (e) {
      Fluttertoast.showToast(msg: "Game error: $e");
      return null;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> exchangeDiamonds(int amount) async {
    try {
      isLoading.value = true;
      
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}${Constant.exchangeDiamonds}"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "diamond": amount}),
      );

      var res = jsonDecode(response.body);
      if (res['status'] == true) {
        Fluttertoast.showToast(msg: "Exchange Successful!");
        fetchWalletStats(); // Refresh balances
      } else {
        Fluttertoast.showToast(msg: res['message'] ?? "Exchange Failed");
      }
    } catch (e) {
      log("Error exchanging coins: $e");
      Fluttertoast.showToast(msg: "An error occurred");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> submitWithdrawalRequest(int amount, String details) async {
    try {
      isLoading.value = true;
      
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}${Constant.withdrawDiamonds}"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "userId": userID, 
          "diamond": amount,
          "details": details,
          "paymentGateway": "Bank Transfer"
        }),
      );

      var res = jsonDecode(response.body);
      if (res['status'] == true) {
        Fluttertoast.showToast(msg: "Withdrawal Request Submitted!");
        await fetchWalletStats(); // Refresh balances
        Get.back(); // Go back to wallet
      } else {
        Fluttertoast.showToast(msg: res['message'] ?? "Request Failed");
      }
    } catch (e) {
      log("Error submitting withdrawal: $e");
      Fluttertoast.showToast(msg: "An error occurred");
    } finally {
      isLoading.value = false;
    }
  }

  void resetAgentFlow() {
    currentStep.value = 0;
    selectedPackage.value = null;
    selectedAgent.value = null;
  }

  void purchasePlan(dynamic plan) {
    if (plan == null) return;
    log("Purchasing direct plan: ${plan.sId} - ${plan.coin} Stars");
    showPaymentSheet(plan);
  }

  void showPaymentSheet(dynamic plan) {
    selectedPlanId.value = plan.sId ?? "";
    
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Color(0xFF0F0F25),
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 20)],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(2)),
            ),
            Text("Select Payment Method", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text("Store payment unavailable. Use gateways for testing.", style: TextStyle(color: Colors.white24, fontSize: 12)),
            SizedBox(height: 30),
            
            // PayU Option (UPI / Cards / Netbanking / Wallets)
            _buildGatewayTile(
              title: "PayU",
              subtitle: "UPI, Cards, Netbanking & Wallets",
              icon: Icons.account_balance,
              color: Colors.greenAccent,
              onTap: () async {
                Get.back();
                isLoading.value = true;
                final newBalance = await PayuService.payAndToast(coinPlanId: plan.sId ?? "");
                isLoading.value = false;
                if (newBalance != null) {
                  stars.value = newBalance.toInt();
                }
              },
            ),


            
            SizedBox(height: 15),
            
            // Stripe Option
            if (stripActive)
              _buildGatewayTile(
                title: "Stripe Pay",
                subtitle: "International Cards",
                icon: Icons.credit_card,
                color: Colors.purpleAccent,
                onTap: () async {
                  Get.back();
                  isLoading.value = true;
                  await StripeService().init();
                  await StripeService().stripePay(
                    isCoinPlan: true,
                    coin: plan.coin.toString(),
                    amount: plan.dollar.toString(),
                    currency: resolvePlanCurrency(plan),
                    coinPlanId: plan.sId ?? "",
                    isTest: true,
                  );
                  isLoading.value = false;
                },
              ),
            
            SizedBox(height: 20),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildGatewayTile({required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 24),
            ),
            SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text(subtitle, style: TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }
}
