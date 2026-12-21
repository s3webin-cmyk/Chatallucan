import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/MyWalletView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/vip_controller.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class VIPView extends GetView<VipController> {
  VIPView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF02021A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF02021A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "VIP Membership",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
      ),
      body: Obx(() => SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFD946EF)]),
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: ThemeColor.pink.withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                   Icon(Icons.stars, color: Colors.white, size: 60),
                  const SizedBox(height: 20),
                  Text(
                    controller.rxIsVip.value ? "YOU ARE VIP" : "YOU ARE GUEST",
                    style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 16, fontFamily: 'amidum'),
                  ),
                  const SizedBox(height: 10),
                   Text(
                    controller.rxIsVip.value ? "Membership Active" : "Upgrade to VIP",
                    style: TextStyle(color: Colors.white, fontSize: 28, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () => Get.to(() => const MyWalletView()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: ThemeColor.pink,
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child:  Text(controller.rxIsVip.value ? "Recharge Coins" : "Purchase VIP", style: TextStyle(fontSize: 16, fontFamily: 'abold')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 25),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Choose Membership Plan",
                  style: TextStyle(color: Colors.white, fontSize: 20, fontFamily: 'abold'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Obx(() {
              if (controller.isVipLoading.value && controller.vipPlans.isEmpty) {
                return const Center(child: CircularProgressIndicator(color: ThemeColor.pink));
              }
              if (controller.vipPlans.isEmpty) {
                return const Center(
                  child: Text("No VIP plans available", style: TextStyle(color: ThemeColor.textGray)),
                );
              }
              return SizedBox(
                height: 180,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  itemCount: controller.vipPlans.length,
                  itemBuilder: (context, index) {
                    final plan = controller.vipPlans[index];
                    return Obx(() {
                      bool isSelected = controller.selectedPlan.value?.id == plan.id;
                      return GestureDetector(
                        onTap: () => controller.selectedPlan.value = plan,
                        child: Container(
                          width: 150,
                          margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            color: isSelected ? ThemeColor.pink.withOpacity(0.1) : ThemeColor.blacklight,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: isSelected ? ThemeColor.pink : ThemeColor.white10,
                                width: isSelected ? 2 : 1),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(plan.name ?? "VIP",
                                  style: TextStyle(
                                      color: isSelected ? ThemeColor.pink : Colors.white,
                                      fontSize: 16,
                                      fontFamily: 'abold')),
                              const SizedBox(height: 10),
                              Text("${plan.validity} Days",
                                  style: const TextStyle(color: ThemeColor.textGray, fontSize: 13)),
                              const SizedBox(height: 15),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  AppMediaImage("assets/images/stars.png", height: 16, width: 16,
                                      fallback: const Icon(Icons.stars, color: Colors.amber, size: 16)),
                                  const SizedBox(width: 5),
                                  Text("${plan.coin}",
                                      style: const TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold')),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    });
                  },
                ),
              );
            }),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                onPressed: () => controller.purchaseVip(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColor.pink,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 5,
                ),
                child: Obx(() => controller.isVipLoading.value
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Text("Purchase with Stars", style: TextStyle(fontSize: 18, fontFamily: 'abold'))),
              ),
            ),
            const SizedBox(height: 40),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 25),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Exclusive VIP Benefits",
                  style: TextStyle(color: Colors.white, fontSize: 20, fontFamily: 'abold'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            _buildBenefit(Icons.verified, "VIP Exclusive Badge", "A special gold badge next to your profile."),
            _buildBenefit(Icons.local_fire_department, "Special Entry Effects", "Unmatched entrance when joining a live."),
            _buildBenefit(Icons.message, "VIP Chat Bubble", "Premium chat bubbles to stand out in the crowd."),
            _buildBenefit(Icons.person_add_alt_1, "Anti-Kicked Feature", "VIPS cannot be kicked from live rooms."),
            const SizedBox(height: 40),
          ],
        ),
      )),
    );
  }

  Widget _buildBenefit(IconData icon, String title, String subtitle) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: ThemeColor.blacklight,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: ThemeColor.white10),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: ThemeColor.pink.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: ThemeColor.pink, size: 24),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold')),
                Text(subtitle, style: const TextStyle(color: ThemeColor.textGray, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
