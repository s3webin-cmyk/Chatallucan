import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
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
              _buildVipEconomyCard(context),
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
              Obx(() => controller.hideDiamondsForVip1.value
                  ? _buildSmallBalance("VIP Stars (⭐)", controller.vipStars)
                  : _buildSmallBalance("Diamonds", controller.diamonds)),
              _buildSmallBalance("VIP Coins", controller.vipCoins),
              GestureDetector(
                onTap: () {
                  controller.fetchWalletStats();
                },
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.refresh, color: Colors.white, size: 14),
                      SizedBox(width: 6),
                      Text("Refresh", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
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

  Widget _buildVipEconomyCard(BuildContext context) {
    return Obx(() {
      if (userVipLevel.value < 1) {
        return const SizedBox.shrink();
      }
      return Container(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFF10132A),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.amber.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.stars_rounded, color: Colors.amber, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "VIP Star & VIP Coin Exchange",
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              Obx(() => Text(
                    "⭐ ${controller.vipStars.value}  •  👛 ${controller.vipCoins.value}",
                    style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
                  )),
            ],
          ),
          SizedBox(height: 6),
          Text(
            "1 VIP Coin = 10 Diamonds  •  1 VIP Star = 100 Diamonds",
            style: TextStyle(color: Colors.white60, fontSize: 11),
          ),
          SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => controller.convertVipCurrency("diamondToStar", 1),
                icon: Icon(Icons.star, size: 15),
                label: Text("100💎 → 1⭐", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple, foregroundColor: Colors.white),
              ),
              ElevatedButton.icon(
                onPressed: () => controller.convertVipCurrency("diamondToVipCoin", 1),
                icon: Icon(Icons.account_balance_wallet, size: 15),
                label: Text("10💎 → 1 VIP Coin", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo, foregroundColor: Colors.white),
              ),
              ElevatedButton.icon(
                onPressed: () => controller.playStarGame(1),
                icon: Icon(Icons.casino, size: 15),
                label: Text("Play Game (1⭐)", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
              ),
            ],
          ),
        ],
      ),
    );
    });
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
