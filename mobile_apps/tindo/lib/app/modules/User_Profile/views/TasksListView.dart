import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Level_View.dart';

class TasksListView extends StatelessWidget {
  TasksListView({Key? key}) : super(key: key);

  final UserProfileController controller = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);

  @override
  Widget build(BuildContext context) {
    var profile = controller.profileData?["userProfile"] ?? {};
    int level = (profile["level"] ?? 1).toInt();
    int purchased = (profile["purchasedCoin"] ?? 0).toInt();
    int spent = (profile["spentCoin"] ?? 0).toInt();
    int views = (profile["totalViews"] ?? 0).toInt();
    int following = (profile["following"] ?? 0).toInt();

    // Thresholds from LevelView (I'll extract or use the first few)
    int nextLevel = level < 100 ? level + 1 : 100;
    int nextThreshold = LevelView.thresholds[nextLevel];

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Level Up Tasks", style: TextStyle(fontFamily: 'abold')),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current Level Status
              _levelStatusCard(level, purchased, nextThreshold),
              
              const SizedBox(height: 30),
              
              const Text("Active Missions", style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold')),
              const SizedBox(height: 15),
              
              // Task Categories
              _taskItem(
                icon: Icons.flash_on_rounded,
                color: Colors.amber,
                title: "Recharge Master",
                description: "Purchase stars to increase your growth level.",
                currentValue: purchased,
                targetValue: nextThreshold,
                unit: "Stars",
              ),
              
              _taskItem(
                icon: Icons.favorite_rounded,
                color: Colors.pink,
                title: "Generous Giver",
                description: "Spend stars on gifts and profile frames.",
                currentValue: spent,
                targetValue: 5000, // Hardcoded milestone
                unit: "Spent",
              ),
              
              _taskItem(
                icon: Icons.visibility_rounded,
                color: Colors.blue,
                title: "Influencer Journey",
                description: "Gain views on your reels and feed posts.",
                currentValue: views,
                targetValue: 1000, // Hardcoded milestone
                unit: "Views",
              ),
              
              _taskItem(
                icon: Icons.people_rounded,
                color: Colors.teal,
                title: "Social Butterfly",
                description: "Follow users to build your network.",
                currentValue: following,
                targetValue: 50, // Hardcoded milestone
                unit: "Following",
              ),

              const SizedBox(height: 30),
              
              // Tips Section
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.blue.withOpacity(0.1)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue),
                    SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        "Completing these tasks helps you unlock exclusive badges and premium features faster!",
                        style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _levelStatusCard(int level, int purchased, int nextThreshold) {
    double progress = (purchased / nextThreshold).clamp(0.0, 1.0);
    
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [const Color(0xFF1E293B), const Color(0xFF1A1A2E)]),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.emoji_events, color: Colors.amber, size: 30),
              ),
              const SizedBox(width: 20),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Current Level: $level", style: const TextStyle(color: Colors.white, fontSize: 20, fontFamily: 'abold')),
                  Text("XP: $purchased / $nextThreshold", style: const TextStyle(color: Colors.white54, fontSize: 13)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 25),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white10,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _taskItem({
    required IconData icon,
    required Color color,
    required String title,
    required String description,
    required int currentValue,
    required int targetValue,
    required String unit,
  }) {
    double progress = (currentValue / targetValue).clamp(0.0, 1.0);
    bool isComplete = progress >= 1.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: Colors.white, fontSize: 15, fontFamily: 'abold')),
                    Text(description, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  ],
                ),
              ),
              if (isComplete)
                const Icon(Icons.check_circle, color: Colors.green, size: 24),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
               Expanded(
                 child: ClipRRect(
                  borderRadius: BorderRadius.circular(5),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white10,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              const SizedBox(width: 15),
              Text("$currentValue / $targetValue $unit", style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}
