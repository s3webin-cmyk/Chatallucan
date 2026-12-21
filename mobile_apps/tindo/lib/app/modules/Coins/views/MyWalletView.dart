import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import '../controllers/coins_controller.dart';
import 'StarPlansGrid.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class MyWalletView extends GetView<CoinsController> {
  const MyWalletView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<CoinsController>()) {
      Get.put(CoinsController());
    }
    return Scaffold(
      backgroundColor: Color(0xFF02021A), // [PRO v23] Premium Dark Indigo
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
        ),
        title: Text("Wallet", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _buildWalletCard(),
              SizedBox(height: 10),
              StarPlansGrid(),
              SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWalletCard() {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF821CED).withOpacity(0.8), Color(0xFF5621AD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF821CED).withOpacity(0.2),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Coins", style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 0.5)),
                  SizedBox(height: 8),
                  Obx(() => Text(
                    "${controller.stars.value}",
                    style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: -1),
                  )),
                ],
              ),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: AppMediaImage("assets/images/stars.png", height: 35, width: 35, fallback: Icon(Icons.stars, color: Colors.amber, size: 35)),
              ),
            ],
          ),
          SizedBox(height: 24),
          Container(
            height: 1,
            width: double.infinity,
            color: Colors.white.withOpacity(0.1),
          ),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSmallBalance("Diamonds", controller.diamonds),
              GestureDetector(
                onTap: () {
                   // Navigate to history if needed
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history, color: Colors.white, size: 14),
                      SizedBox(width: 6),
                      Text("History", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmallBalance(String label, RxInt balance) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white70, fontSize: 12)),
        SizedBox(height: 4),
        Obx(() => Text(
          "${balance.value}",
          style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
        )),
      ],
    );
  }
  // _buildTabs removed
}
