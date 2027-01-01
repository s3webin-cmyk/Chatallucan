import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/coinsplan_services.dart';
import 'package:chat_all_u_can/app/API_Services/success_purchas_service.dart';
import 'package:chat_all_u_can/app/API_Models/coinsplan_model.dart';
import 'package:chat_all_u_can/app/API_Models/success_purchase_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/APP_variables/payment_releted.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/PaymentMethod/payu_pay.dart';

class CoinsView extends StatefulWidget {
  const CoinsView({Key? key}) : super(key: key);

  @override
  State<CoinsView> createState() => _CoinsViewState();
}

class _CoinsViewState extends State<CoinsView> {
  bool _isLoading = false;
  List<CoinPlan> _plans = [];
  
  // Custom amount controller
  final TextEditingController _customAmountController = TextEditingController();
  int _calculatedDiamonds = 1000;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
    _customAmountController.addListener(_onCustomAmountChanged);
  }

  void _onCustomAmountChanged() {
    final text = _customAmountController.text.trim();
    if (text.isNotEmpty) {
      final amt = int.tryParse(text) ?? 0;
      setState(() {
        _calculatedDiamonds = amt * 10; // 100 INR = 1000 Diamonds (1 INR = 10 Diamonds)
      });
    } else {
      setState(() {
        _calculatedDiamonds = 0;
      });
    }
  }

  @override
  void dispose() {
    _customAmountController.dispose();
    super.dispose();
  }

  Future<void> _fetchPlans() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final model = await CoinsPlanServices().coinsPlanSrevices();
      if (!mounted) return;
      if (model != null && model.coinPlan != null && model.coinPlan!.isNotEmpty) {
        setState(() {
          _plans = model.coinPlan!;
        });
      }
    } catch (e) {
      log("Error fetching plans: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _startPayuCheckout({required double inrAmount, String? planId, int? diamondCount}) async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    final newBalance = await PayuService.payAndToast(
      coinPlanId: planId,
      amount: inrAmount,
    );
    if (mounted) {
      setState(() => _isLoading = false);
    }

    if (newBalance != null) {
      userCoins.value = newBalance.toInt();
      if (Get.isRegistered<UserProfileController>()) {
        Get.find<UserProfileController>().profileget();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF100E1D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Recharge Coins & Diamonds",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF821CED)))
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Balance Header Cards
                    _buildBalanceCard(),
                    const SizedBox(height: 16),

                    // Exchange Rate Announcement Banner
                    _buildRateBanner(),
                    const SizedBox(height: 22),

                    // Packages Section Title
                    Row(
                      children: const [
                        Icon(Icons.flash_on_rounded, color: Colors.amber, size: 22),
                        SizedBox(width: 8),
                        Text(
                          "Direct Recharge Packages",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "Instant delivery via UPI / Cards / PayU",
                      style: TextStyle(color: Colors.white54, fontSize: 13),
                    ),
                    const SizedBox(height: 16),

                    // Plan Cards Grid / List
                    _buildPlansList(),
                    const SizedBox(height: 24),

                    // Custom Amount Section
                    _buildCustomAmountCard(),
                    const SizedBox(height: 24),

                    // Secure Payment Badge
                    _buildSecurityFooter(),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildBalanceCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2A1B54), Color(0xFF1B1536)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFF821CED).withOpacity(0.35)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF821CED).withOpacity(0.15),
            blurRadius: 16,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Row(
        children: [
          // Coins Balance
          Expanded(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Text("₹", style: TextStyle(color: Colors.amber, fontSize: 22, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("My Coins", style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 2),
                    Obx(() => Text(
                          "${userCoins.value}",
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        )),
                  ],
                ),
              ],
            ),
          ),
          Container(height: 36, width: 1, color: Colors.white12),
          const SizedBox(width: 12),
          // Diamonds Balance
          Expanded(
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.cyanAccent.withOpacity(0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.diamond, color: Colors.cyanAccent, size: 26),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("My Diamonds", style: TextStyle(color: Colors.white54, fontSize: 12)),
                    const SizedBox(height: 2),
                    Obx(() => Text(
                          "${userDiamond.value}",
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        )),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRateBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF821CED), Color(0xFF00B4DB)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF821CED).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: const [
          Icon(Icons.verified, color: Colors.white, size: 24),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Official Rate: ₹100 = 1,000 Diamonds",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
                SizedBox(height: 2),
                Text(
                  "1 INR = 10 Diamonds • 100% Instant Delivery",
                  style: TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansList() {
    // Default fallback packages if API is empty
    final displayPlans = _plans.isNotEmpty
        ? _plans
        : [
            CoinPlan(id: "p1", coin: 1000, dollar: 100, tag: "Starter"),
            CoinPlan(id: "p2", coin: 2000, dollar: 200, tag: "Popular"),
            CoinPlan(id: "p3", coin: 5000, dollar: 500, tag: "Best Value"),
            CoinPlan(id: "p4", coin: 10000, dollar: 1000, tag: "Diamond Pro"),
            CoinPlan(id: "p5", coin: 20000, dollar: 2000, tag: "VIP Elite"),
            CoinPlan(id: "p6", coin: 50000, dollar: 5000, tag: "Mega Bundle"),
          ];

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: displayPlans.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final plan = displayPlans[index];
        final coinCount = plan.coin?.toInt() ?? 1000;
        final inrPrice = plan.dollar?.toDouble() ?? (coinCount / 10).toDouble();
        final tag = plan.tag ?? "";

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1B1730),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: index == 1 || index == 2 ? const Color(0xFF821CED).withOpacity(0.6) : Colors.white12,
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              // Diamond icon badge
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF821CED), Color(0xFF5621AD)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.diamond, color: Colors.cyanAccent, size: 26),
              ),
              const SizedBox(width: 14),
              // Diamond count and tag
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          "$coinCount 💎",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        if (tag.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF8008),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tag,
                              style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "₹${inrPrice.toInt()} • Instant Recharge",
                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                  ],
                ),
              ),
              // Buy Button
              ElevatedButton(
                onPressed: () {
                  _startPayuCheckout(
                    inrAmount: inrPrice,
                    planId: plan.id,
                    diamondCount: coinCount,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF821CED),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  elevation: 4,
                ),
                child: Text(
                  "₹${inrPrice.toInt()}",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCustomAmountCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1730),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.tune_rounded, color: Colors.cyanAccent, size: 20),
              SizedBox(width: 8),
              Text(
                "Custom Amount Recharge",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            "Enter any INR amount to buy custom Diamonds (Rate: ₹1 = 10 💎)",
            style: TextStyle(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _customAmountController,
            keyboardType: TextInputType.number,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            decoration: InputDecoration(
              hintText: "Enter amount in ₹ (e.g. 350)",
              hintStyle: const TextStyle(color: Colors.white30, fontSize: 14),
              prefixIcon: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                child: Text("₹", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.06),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          if (_calculatedDiamonds > 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.cyanAccent.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(Icons.diamond, color: Colors.cyanAccent, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    "You will receive: $_calculatedDiamonds Diamonds 💎",
                    style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                final text = _customAmountController.text.trim();
                final amt = double.tryParse(text) ?? 0;
                if (amt < 10) {
                  Fluttertoast.showToast(msg: "Please enter a valid amount (Min ₹10)");
                  return;
                }
                _startPayuCheckout(
                  inrAmount: amt,
                  diamondCount: (amt * 10).toInt(),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00B4DB),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.payment, size: 18),
                  SizedBox(width: 8),
                  Text("Pay with PayU", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityFooter() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: const [
          Icon(Icons.security, color: Colors.greenAccent, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              "256-Bit Encrypted Payments powered by PayU. All purchases are credited immediately.",
              style: TextStyle(color: Colors.white54, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
