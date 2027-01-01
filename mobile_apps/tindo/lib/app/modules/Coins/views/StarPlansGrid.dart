import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/coinsplan_services.dart';
import 'package:chat_all_u_can/app/API_Models/coinsplan_model.dart';
import 'package:chat_all_u_can/app/modules/Coins/controllers/coins_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/PaymentMethod/payu_pay.dart';

class StarPlansGrid extends StatefulWidget {
  const StarPlansGrid({Key? key}) : super(key: key);

  @override
  State<StarPlansGrid> createState() => _StarPlansGridState();
}

class _StarPlansGridState extends State<StarPlansGrid> {
  List<CoinPlan> _plans = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchPlans();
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

  void _buyPlan(CoinPlan plan) async {
    final coinCount = plan.coin?.toInt() ?? 1000;
    final inrPrice = plan.dollar?.toDouble() ?? (coinCount / 10).toDouble();

    if (!mounted) return;
    setState(() => _isLoading = true);
    final newBalance = await PayuService.payAndToast(
      coinPlanId: plan.id,
      amount: inrPrice,
    );
    if (mounted) {
      setState(() => _isLoading = false);
    }

    if (newBalance != null) {
      userCoins.value = newBalance.toInt();
      if (Get.isRegistered<CoinsController>()) {
        Get.find<CoinsController>().stars.value = newBalance.toInt();
        Get.find<CoinsController>().fetchWalletStats();
      }
      if (Get.isRegistered<UserProfileController>()) {
        Get.find<UserProfileController>().profileget();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final double tileExtent = 180 + (textScale > 1.0 ? (textScale - 1.0) * 60 : 0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.bolt, color: Colors.amber, size: 22),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Instant Recharge Packages",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            "Rate: ₹100 = 1,000 Diamonds • Instant delivery",
            style: TextStyle(color: Colors.white54, fontSize: 13),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayPlans.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              mainAxisExtent: tileExtent,
            ),
            itemBuilder: (context, index) {
              final plan = displayPlans[index];
              final coinCount = plan.coin?.toInt() ?? 1000;
              final inrPrice = plan.dollar?.toDouble() ?? (coinCount / 10).toDouble();
              final tag = plan.tag ?? "";

              return Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF1E1A38), Color(0xFF131024)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: index == 1 || index == 2 ? const Color(0xFF821CED).withOpacity(0.6) : Colors.white12,
                    width: 1.2,
                  ),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (tag.isNotEmpty)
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
                      )
                    else
                      const SizedBox(height: 14),
                    Column(
                      children: [
                        const Icon(Icons.diamond, color: Colors.cyanAccent, size: 30),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "$coinCount 💎",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: ElevatedButton(
                        onPressed: () => _buyPlan(plan),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF821CED),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          "₹${inrPrice.toInt()}",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
