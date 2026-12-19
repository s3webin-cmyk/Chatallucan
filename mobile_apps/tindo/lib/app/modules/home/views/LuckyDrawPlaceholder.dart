import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class LuckyDrawPlaceholder extends StatelessWidget {
  const LuckyDrawPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 250,
              width: 250,
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: ThemeColor.pink.withOpacity(0.05),
                shape: BoxShape.circle,
                border: Border.all(color: ThemeColor.pink.withOpacity(0.1), width: 2),
              ),
              child: const Icon(Icons.auto_awesome, color: ThemeColor.pink, size: 100),
            ),
            const SizedBox(height: 40),
            const Text(
              "Lucky Draw",
              style: TextStyle(color: Colors.white, fontSize: 28, fontFamily: 'abold', letterSpacing: 1.2),
            ),
            const SizedBox(height: 12),
            Container(
               padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
               decoration: BoxDecoration(
                 color: ThemeColor.pink,
                 borderRadius: BorderRadius.circular(20),
               ),
               child: const Text(
                 "COMING SOON",
                 style: TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'abold', letterSpacing: 2),
               ),
            ),
            const SizedBox(height: 30),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 50),
              child: Text(
                "Prepare for big prizes and exciting rewards! We are polishing the wheel for you.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white38, fontSize: 14, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
