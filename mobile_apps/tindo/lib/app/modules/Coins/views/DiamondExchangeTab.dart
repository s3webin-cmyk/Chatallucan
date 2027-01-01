import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import '../controllers/coins_controller.dart';

import 'WithdrawalRequestView.dart';

class DiamondExchangeTab extends StatefulWidget {
  const DiamondExchangeTab({super.key});

  @override
  State<DiamondExchangeTab> createState() => _DiamondExchangeTabState();
}

class _DiamondExchangeTabState extends State<DiamondExchangeTab> {
  CoinsController get controller =>
      Get.isRegistered<CoinsController>() ? Get.find<CoinsController>() : Get.put(CoinsController());

  final TextEditingController amountController = TextEditingController();

  @override
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Color(0xFF02021A), // Explicit background to prevent "ash" seepage
      padding: EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Diamond exchange form removed per request
          SizedBox(height: 20),

          // Withdraw Section
          Text("Withdraw Diamonds", style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
          SizedBox(height: 15),
          InkWell(
            onTap: () => Get.to(() => WithdrawalRequestView()),
            child: Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.05),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.account_balance_wallet_outlined, color: Colors.greenAccent, size: 24),
                  ),
                  SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Bank Withdrawal", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        Text("Request direct payout to your bank", style: TextStyle(color: Colors.white38, fontSize: 11, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 16),
                ],
              ),
            ),
          ),
          SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.white.withOpacity(0.05))),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text("OR", style: TextStyle(color: Colors.white10, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
        Expanded(child: Divider(color: Colors.white.withOpacity(0.05))),
      ],
    );
  }
}
