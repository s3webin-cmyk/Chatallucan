import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/LevelBadge.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/SVIP_Global_View.dart';
import 'package:chat_all_u_can/app/modules/home/views/VerificationTick.dart';

class LevelView extends StatelessWidget {
  const LevelView({Key? key}) : super(key: key);

  static const List<int> thresholds = [
    0, 1000, 1100, 1200, 1300, 1400, 1500, 1600, 1700, 2000, 2200, // 0-10
    2500, 2700, 2900, 3100, 3300, 3500, 3700, 3900, 4400, 5000, // 11-20
    6000, 7000, 8000, 9000, 10000, 12000, 14000, 16000, 18000, 20000, // 21-30
    21000, 22000, 23000, 24000, 25000, 26000, 27000, 28000, 29000, 30000, // 31-40
    32000, 34000, 36000, 38000, 40000, 42000, 44000, 46000, 48000, 50000, // 41-50
    61000, 65000, 69000, 72000, 75000, 77000, 79000, 81000, 85000, 90000, // 51-60
    110000, 120000, 130000, 140000, 150000, 160000, 170000, 180000, 190000, 200000, // 61-70
    250000, 260000, 270000, 280000, 290000, 300000, 320000, 340000, 360000, 400000, // 71-80
    450000, 480000, 510000, 540000, 580000, 615000, 650000, 700000, 750000, 800000, // 81-90
    900000, 1000000, 1100000, 1200000, 1300000, 1500000, 1800000, 2100000, 2300000, 2500000 // 91-100
  ];

  @override
  Widget build(BuildContext context) {
    int currentLevel = userLevel.value;
    int currentPurchased = userPurchasedCoin.value;
    
    // Find next threshold
    int nextLevel = currentLevel < 100 ? currentLevel + 1 : 100;
    int nextThreshold = thresholds[nextLevel];
    int currentThreshold = thresholds[currentLevel];
    
    double progress = 0.0;
    if (currentLevel < 100) {
      int needed = nextThreshold - currentThreshold;
      int achieved = currentPurchased - currentThreshold;
      progress = (achieved / needed).clamp(0.0, 1.0);
    } else {
      progress = 1.0;
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Growth Level",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.to(() => const SVIPGlobalView()),
            child: const Text("SVIP", style: TextStyle(color: Colors.amber, fontFamily: 'abold')),
          )
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 30),
            
            // Level Badge Circle
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                   Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white10, width: 2),
                    ),
                  ),
                  Container(
                    width: 170,
                    height: 170,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: _getLevelColors(currentLevel),
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _getLevelColors(currentLevel).last.withOpacity(0.5),
                          blurRadius: 25,
                          spreadRadius: 2,
                        )
                      ],
                    ),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _getLevelTag(currentLevel),
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontFamily: 'abold', letterSpacing: 1.2),
                          ),
                          Text(
                            "$currentLevel",
                            style: const TextStyle(color: Colors.white, fontSize: 72, fontFamily: 'abold', height: 1),
                          ),
                          const Text(
                            "LEVEL",
                            style: TextStyle(color: Colors.white70, fontSize: 12, fontFamily: 'amidum'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Progress Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      LevelBadge(level: currentLevel, size: 22),
                      LevelBadge(level: nextLevel, size: 22),
                    ],
                  ),
                  const SizedBox(height: 15),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: ThemeColor.white10,
                      valueColor: AlwaysStoppedAnimation<Color>(_getLevelColors(currentLevel).last),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (currentLevel < 100)
                    Text(
                      "Purchase ${nextThreshold - currentPurchased} more stars to reach Level $nextLevel",
                      style: const TextStyle(color: Colors.white54, fontSize: 13),
                      textAlign: TextAlign.center,
                    )
                  else
                    const Text(
                      "Maximum Level Achieved! 🏆",
                      style: TextStyle(color: Colors.amber, fontSize: 14, fontFamily: 'abold'),
                    ),
                  
                  const SizedBox(height: 25),
                  
                  // Link to SVIP
                  GestureDetector(
                    onTap: () => Get.to(() => const SVIPGlobalView()),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [Colors.amber.shade700, Colors.orange.shade800]),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: const Center(
                        child: Text(
                          "View SVIP Privileges",
                          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 16),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 40),

            // Info Section
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(25),
              decoration: const BoxDecoration(
                color: ThemeColor.blacklight,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(30),
                  topRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "How to Level Up?",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "Your level increases automatically as you purchase stars from the recharge section. Higher levels unlock exclusive badges, entry effects, and special recognition in the community.",
                    style: TextStyle(color: Colors.white60, fontSize: 14, height: 1.5),
                  ),
                  
                  const SizedBox(height: 30),
                  
                  const Text(
                    "Next Milestones",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 15),
                  
                  // Milestone List
                  ...List.generate(5, (index) {
                    int milestoneLevel = ((currentLevel / 10).floor() + index + 1) * 10;
                    if (milestoneLevel > 100) return const SizedBox.shrink();
                    return _buildMilestoneItem(milestoneLevel);
                  }),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Color> _getLevelColors(int level) {
    if (level >= 91) return [const Color(0xFFFFD194), const Color(0xFFF5576C)]; // SVIP 5
    if (level >= 81) return [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)]; // SVIP 4
    if (level >= 71) return [const Color(0xFFFF5F6D), const Color(0xFFFFC371)]; // SVIP 3
    if (level >= 61) return [const Color(0xFFFFE259), const Color(0xFFFFA751)]; // SVIP 2
    if (level >= 51) return [const Color(0xFFFFD194), const Color(0xFFFFB75E)]; // SVIP 1
    if (level >= 41) return [Colors.purple, Colors.deepPurple]; // VIP
    if (level >= 31) return [Colors.blue, Colors.indigo]; // EXPERT
    if (level >= 21) return [Colors.green, Colors.teal]; // SENIOR
    if (level >= 11) return [Colors.orange, Colors.redAccent]; // JUNIOR
    return [const Color(0xFF94A3B8), const Color(0xFF475569)]; // ROOKIE
  }

  String _getLevelTag(int level) {
    if (level >= 91) return "SVIP 5";
    if (level >= 81) return "SVIP 4";
    if (level >= 71) return "SVIP 3";
    if (level >= 61) return "SVIP 2";
    if (level >= 51) return "SVIP 1";
    if (level >= 41) return "VIP";
    if (level >= 31) return "EXPERT";
    if (level >= 21) return "SENIOR";
    if (level >= 11) return "JUNIOR";
    return "ROOKIE";
  }

  Widget _buildMilestoneItem(int level) {
    int threshold = thresholds[level];
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getLevelColors(level).last.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _getLevelColors(level).last.withOpacity(0.5)),
            ),
            child: Text(
              "Level $level",
              style: TextStyle(color: _getLevelColors(level).last, fontSize: 12, fontFamily: 'abold'),
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Text(
              _getLevelTag(level),
              style: const TextStyle(color: Colors.white, fontSize: 15, fontFamily: 'amidum'),
            ),
          ),
          Text(
            "$threshold coins",
            style: const TextStyle(color: Colors.white38, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

