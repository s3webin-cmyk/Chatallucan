import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class HonorLevelScreen extends StatefulWidget {
  const HonorLevelScreen({Key? key}) : super(key: key);

  @override
  State<HonorLevelScreen> createState() => _HonorLevelScreenState();
}

class _HonorLevelScreenState extends State<HonorLevelScreen> {
  int _currentMonthValue = 54000;
  int _currentLevel = 1;
  List<dynamic> _tiers = [];
  bool _isLoading = true;
  final Set<int> _expandedLevels = {};

  final List<Map<String, dynamic>> _defaultTiers = [
    {
      "level": 1,
      "name": "H.1",
      "monthValue": 54000,
      "bgColor": 0xFFECEFF1,
      "borderColor": 0xFFCFD8DC,
      "badgeColor": 0xFF90A4AE,
      "badgeIcon": Icons.shield_outlined,
      "privileges": ["Unlock +1 Close Friend Seat (Total 4)", "Exclusive H.1 Silver Crest", "Profile Honor Glow Effect"]
    },
    {
      "level": 2,
      "name": "H.2",
      "monthValue": 92000,
      "bgColor": 0xFFE8F5E9,
      "borderColor": 0xFFA5D6A7,
      "badgeColor": 0xFF66BB6A,
      "badgeIcon": Icons.shield,
      "privileges": ["Unlock +2 Close Friend Seats (Total 5)", "Exclusive H.2 Emerald Crest", "Custom Message Bubble"]
    },
    {
      "level": 3,
      "name": "H.3",
      "monthValue": 180000,
      "bgColor": 0xFFFBE9E7,
      "borderColor": 0xFFFFCCBC,
      "badgeColor": 0xFFFF8A65,
      "badgeIcon": Icons.shield,
      "privileges": ["Unlock +3 Close Friend Seats (Total 6)", "Exclusive H.3 Bronze Crest", "Special Room Entrance Flash"]
    },
    {
      "level": 4,
      "name": "H.4",
      "monthValue": 313000,
      "bgColor": 0xFFF3E5F5,
      "borderColor": 0xFFE1BEE7,
      "badgeColor": 0xFFAB47BC,
      "badgeIcon": Icons.shield,
      "privileges": ["Unlock +4 Close Friend Seats (Total 7)", "Exclusive H.4 Purple Crest", "VIP Intimacy Boost x1.5"]
    },
    {
      "level": 5,
      "name": "H.5",
      "monthValue": 515000,
      "bgColor": 0xFFE1F5FE,
      "borderColor": 0xFFB3E5FC,
      "badgeColor": 0xFF29B6F6,
      "badgeIcon": Icons.shield,
      "privileges": ["Unlock +5 Close Friend Seats (Total 8)", "Exclusive H.5 Blue Shield", "Luxury Avatar Frame"]
    },
    {
      "level": 6,
      "name": "H.6",
      "monthValue": 890000,
      "bgColor": 0xFFE8EAF6,
      "borderColor": 0xFFC5CAE9,
      "badgeColor": 0xFF5C6BC0,
      "badgeIcon": Icons.shield,
      "privileges": ["Unlock +6 Close Friend Seats (Total 9)", "Exclusive H.6 Indigo Crest", "Special Gift Discount 5%"]
    },
    {
      "level": 7,
      "name": "H.7",
      "monthValue": 1600000,
      "bgColor": 0xFFFFF8E1,
      "borderColor": 0xFFFFE082,
      "badgeColor": 0xFFFFCA28,
      "badgeIcon": Icons.workspace_premium,
      "privileges": ["Unlock +7 Close Friend Seats (Total 10)", "Exclusive H.7 Amber Crest", "Global Room Entry Alert"]
    },
    {
      "level": 8,
      "name": "H.8",
      "monthValue": 4500000,
      "bgColor": 0xFFFBE9E7,
      "borderColor": 0xFFFFAB91,
      "badgeColor": 0xFFFF7043,
      "badgeIcon": Icons.workspace_premium,
      "privileges": ["Unlock +8 Close Friend Seats (Total 11)", "Exclusive H.8 Crimson Crest", "Top Gifter Crown"]
    },
    {
      "level": 9,
      "name": "H.9",
      "monthValue": 11450000,
      "bgColor": 0xFFFFFDE7,
      "borderColor": 0xFFFFF59D,
      "badgeColor": 0xFFFFD54F,
      "badgeIcon": Icons.military_tech,
      "privileges": ["Unlock +9 Close Friend Seats (Total 12)", "Exclusive H.9 Gold Crown", "Custom 3D Room Effect"]
    },
    {
      "level": 10,
      "name": "H.10",
      "monthValue": 28875000,
      "bgColor": 0xFFFFE0B2,
      "borderColor": 0xFFFFCC80,
      "badgeColor": 0xFFFFA726,
      "badgeIcon": Icons.military_tech,
      "privileges": ["Unlock +10 Close Friend Seats", "Exclusive H.10 Grandmaster Crest", "Full Room Priority VIP"]
    },
    {
      "level": 11,
      "name": "H.11",
      "monthValue": 73700000,
      "bgColor": 0xFFE0F2F1,
      "borderColor": 0xFFA7FFEB,
      "badgeColor": 0xFF26A69A,
      "badgeIcon": Icons.military_tech,
      "privileges": ["Unlock +11 Close Friend Seats", "Exclusive H.11 Emerald Emperor Crest", "Animated Fullscreen Entrance"]
    },
    {
      "level": 12,
      "name": "H.12",
      "monthValue": 298500000,
      "bgColor": 0xFFFFF9C4,
      "borderColor": 0xFFFFF176,
      "badgeColor": 0xFFFFEE58,
      "badgeIcon": Icons.military_tech,
      "privileges": ["Unlock +12 Close Friend Seats", "Exclusive H.12 Golden Legend Crest", "Server-wide Notification Broadcast"]
    },
    {
      "level": 13,
      "name": "H.13",
      "monthValue": 693000000,
      "bgColor": 0xFFFCE4EC,
      "borderColor": 0xFFF8BBD0,
      "badgeColor": 0xFFEC407A,
      "badgeIcon": Icons.star,
      "privileges": ["All Maximum Close Friend Seats Unlocked", "Exclusive H.13 Celestial Mythic Crest", "Dedicated VIP Concierge & 3D Halo"]
    }
  ];

  @override
  void initState() {
    super.initState();
    _fetchHonorDetails();
  }

  Future<void> _fetchHonorDetails() async {
    setState(() => _isLoading = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/honorLevelDetails?userId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          _currentMonthValue = data["currentMonthValue"] ?? 54000;
          _currentLevel = data["currentLevel"] ?? 1;
        }
      }
    } catch (_) {}
    _tiers = _defaultTiers;
    if (mounted) setState(() => _isLoading = false);
  }

  String _formatNumber(num number) {
    if (number >= 1000000) {
      return number.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
    }
    return number.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Honor Level",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFFFB300)))
          : ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              children: [
                const Text(
                  "Progress this month",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 14),

                ..._tiers.map((tier) {
                  final level = tier["level"] as int;
                  final name = tier["name"] as String;
                  final monthVal = tier["monthValue"] as int;
                  final bgColor = Color(tier["bgColor"] as int);
                  final borderColor = Color(tier["borderColor"] as int);
                  final badgeColor = Color(tier["badgeColor"] as int);
                  final isExpanded = _expandedLevels.contains(level);
                  final privileges = (tier["privileges"] as List<dynamic>?) ?? [];

                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor, width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Level Badge Icon (Images 3 & 4)
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(
                                    colors: [badgeColor.withOpacity(0.8), badgeColor],
                                  ),
                                  border: Border.all(color: Colors.white, width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: badgeColor.withOpacity(0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.shield, color: Colors.white, size: 16),
                                      Text(
                                        "$level",
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Info Column
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      "Month value: ${_formatNumber(monthVal)}",
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    RichText(
                                      text: TextSpan(
                                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                                        children: [
                                          const TextSpan(text: "You need "),
                                          TextSpan(
                                            text: _formatNumber(monthVal),
                                            style: const TextStyle(
                                              color: Color(0xFFFF8F00),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const TextSpan(text: " value to reach the next level"),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Expandable Privileges Dropdown (Images 3 & 4)
                        InkWell(
                          onTap: () {
                            setState(() {
                              if (isExpanded) {
                                _expandedLevels.remove(level);
                              } else {
                                _expandedLevels.add(level);
                              }
                            });
                          },
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.04),
                              borderRadius: const BorderRadius.only(
                                bottomLeft: Radius.circular(16),
                                bottomRight: Radius.circular(16),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  "Check the level privileges",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black54,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                                  color: Colors.black54,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (isExpanded)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: privileges.map((priv) {
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          priv.toString(),
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: Colors.black87,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
    );
  }
}
