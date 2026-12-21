import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math';

import '../../../../API_Services/app_url.dart';
import '../../../../API_Services/setting_services.dart';
import '../../../../custom/app_media_widgets.dart';

class PKRewardsBottomSheet extends StatefulWidget {
  final String mongoID;
  const PKRewardsBottomSheet({Key? key, required this.mongoID}) : super(key: key);

  @override
  State<PKRewardsBottomSheet> createState() => _PKRewardsBottomSheetState();
}

class _PKRewardsBottomSheetState extends State<PKRewardsBottomSheet> {
  int _selectedChest = 0; // 0 = Copper, 1 = Silver, 2 = Gold, 3 = Diamond
  int _currentDiamond = 0;
  List<num> _chestGoals = [6000, 8000, 10000, 12000];
  bool _isLoading = true;

  final List<String> _chests = [
    'assets/copper_chest_1787651389571.jpg',
    'assets/silver_chest_1787651413111.jpg',
    'assets/gold_chest_1787651424778.jpg',
    'assets/diamond_chest_1787651437253.jpg',
  ];

  final List<Map<String, dynamic>> _rewards = [
    {
      'title': 'Copper Rewards',
      'items': [
        {'name': 'x100 Gems', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '1 Day'},
        {'name': 'Basic Ring', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '1 Day'},
      ]
    },
    {
      'title': 'Silver Rewards',
      'items': [
        {'name': 'x500 Gems', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '1 Day'},
        {'name': 'Silver Ring', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '1 Day'},
        {'name': 'Basic Border', 'image': 'assets/pk_border_reward_1787742117737.jpg', 'duration': '1 Day'},
      ]
    },
    {
      'title': 'Gold Rewards',
      'items': [
        {'name': 'x1500 Gems', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '3 Days'},
        {'name': 'Gold Ring', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '3 Days'},
        {'name': 'Magic Border', 'image': 'assets/pk_border_reward_1787742117737.jpg', 'duration': '3 Days'},
      ]
    },
    {
      'title': 'Diamond Rewards',
      'items': [
        {'name': 'x5000 Gems', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '7 Days'},
        {'name': 'Diamond Ring', 'image': 'assets/pk_ring_reward_1787742093802.jpg', 'duration': '7 Days'},
        {'name': 'Epic Border', 'image': 'assets/pk_border_reward_1787742117737.jpg', 'duration': '7 Days'},
      ]
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      // Fetch room profile for current diamonds
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status'] == true && data['profile'] != null) {
          _currentDiamond = data['profile']['currentDiamond'] ?? 0;
        }
      }
    } catch (e) {
      debugPrint("Error fetching PK rewards data: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _formatNumber(num number) {
    if (number >= 1000000) {
      return "${(number / 1000000).toStringAsFixed(1)}M";
    } else if (number >= 1000) {
      return "${(number / 1000).toStringAsFixed(1)}K";
    }
    return number.toString();
  }

  @override
  Widget build(BuildContext context) {
    double percentage = 0.0;
    num maxGoal = _chestGoals.isNotEmpty ? _chestGoals.last : 12000;
    if (maxGoal > 0) {
      percentage = (_currentDiamond / maxGoal).clamp(0.0, 1.0);
    }
    String percentText = "${(percentage * 100).toInt()}%";

    return Container(
      height: 600,
      decoration: const BoxDecoration(
        color: Color(0xFF2C1919),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Top Chests Row
          Container(
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: const BoxDecoration(
              color: Color(0xFF3E2323),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(4, (index) {
                num goal = index < _chestGoals.length ? _chestGoals[index] : 0;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedChest = index;
                    });
                  },
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: _selectedChest == index ? Colors.yellow : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: _selectedChest == index ? [
                            BoxShadow(color: Colors.yellow.withOpacity(0.5), blurRadius: 10, spreadRadius: 2)
                          ] : [],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: AppMediaImage(
                            _chests[index],
                            width: _selectedChest == index ? 70 : 50,
                            height: _selectedChest == index ? 70 : 50,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.card_giftcard, color: Colors.yellowAccent, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            _formatNumber(goal),
                            style: TextStyle(
                              color: _selectedChest == index ? Colors.yellow : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          
          const SizedBox(height: 20),

          // Power Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Power bar",
                      style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (_isLoading)
                      const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    double maxWidth = constraints.maxWidth;
                    double currentWidth = maxWidth * percentage;
                    return Stack(
                      children: [
                        Container(
                          height: 15,
                          width: maxWidth,
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: Colors.white24, width: 1),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          height: 15,
                          width: currentWidth > 0 ? currentWidth : 0,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Colors.white, Colors.blueAccent, Colors.purpleAccent],
                            ),
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: [
                              BoxShadow(color: Colors.purpleAccent.withOpacity(0.8), blurRadius: 10)
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                ),
                const SizedBox(height: 5),
                Text(percentText, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Rewards List
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              width: double.infinity,
              color: const Color(0xFF1E1010),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Rewards",
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 15),
                  Expanded(
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _rewards[_selectedChest]['items'].length,
                      itemBuilder: (context, index) {
                        var item = _rewards[_selectedChest]['items'][index];
                        return Container(
                          width: 140, // Fixed width for horizontal scrolling
                          margin: const EdgeInsets.only(right: 15),
                          decoration: BoxDecoration(
                            color: const Color(0xFF332020),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.yellow.withOpacity(0.5), width: 1),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(10),
                                      child: AppMediaImage(item['image'], width: 80, height: 80, fit: BoxFit.cover),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(item['name'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: const BoxDecoration(
                                    color: Colors.yellow,
                                    borderRadius: BorderRadius.only(topRight: Radius.circular(15), bottomLeft: Radius.circular(10)),
                                  ),
                                  child: Text(
                                    item['duration'],
                                    style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
