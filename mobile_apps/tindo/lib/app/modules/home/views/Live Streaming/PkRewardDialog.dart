import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';

import '../../../../data/APP_variables/AppVariable.dart';
import '../../../../custom/app_media_widgets.dart';

class PkRewardDialog extends StatelessWidget {
  final int diamondCount;
  final VoidCallback? onClaimed;

  const PkRewardDialog({
    Key? key,
    this.diamondCount = 4,
    this.onClaimed,
  }) : super(key: key);

  static void show(BuildContext context, {int diamondCount = 4, VoidCallback? onClaimed}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PkRewardDialog(diamondCount: diamondCount, onClaimed: onClaimed),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Center(
        child: Container(
          width: Get.width * 0.82,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          decoration: BoxDecoration(
            color: const Color(0xFF381F13), // Deep bronze-brown matching Image 4
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFF6D4026), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.6),
                blurRadius: 25,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Title: Congratulations!
              const Text(
                "Congratulations!",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 20),

              // 3D Purple Diamonds Cluster Image
              Stack(
                alignment: Alignment.center,
                children: [
                  // Radial gold/purple glow
                  Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFB388FF).withOpacity(0.35),
                          const Color(0xFFFFD54F).withOpacity(0.15),
                          Colors.transparent,
                        ],
                        stops: const [0.2, 0.6, 1.0],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    height: 120,
                    child: AppMediaImage(
                      "Images/icon_reward_diamonds.jpg",
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Label: diamond
              const Text(
                "diamond",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),

              // Amount: x 4
              Text(
                "x $diamondCount",
                style: const TextStyle(
                  color: Color(0xFFFFCA28), // Golden-yellow
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),

              // Golden "Get" Button
              GestureDetector(
                onTap: () {
                  // Wallet balances are authoritative server-side; never increment locally here.
                  Fluttertoast.showToast(
                    msg: diamondCount > 0
                        ? "🎉 PK Reward: $diamondCount Diamonds (synced from server)"
                        : "🎉 PK Battle completed!",
                    backgroundColor: const Color(0xFFFFB300),
                    textColor: Colors.black,
                  );

                  if (onClaimed != null) onClaimed!();
                  Navigator.of(context).pop();
                },
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFB74D), Color(0xFFFFA726)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFA726).withOpacity(0.5),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    "Get",
                    style: TextStyle(
                      color: Color(0xFF42210B),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
