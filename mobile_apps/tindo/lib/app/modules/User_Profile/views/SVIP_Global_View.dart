import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'LevelBadge.dart';

class SVIPGlobalView extends StatefulWidget {
  const SVIPGlobalView({Key? key}) : super(key: key);

  @override
  State<SVIPGlobalView> createState() => _SVIPGlobalViewState();
}

class _SVIPGlobalViewState extends State<SVIPGlobalView> with TickerProviderStateMixin {
  late TabController _tabController;
  
  final List<SVIPData> svipTiers = [
    SVIPData(
      tier: "SVIP 1",
      minLevel: 51,
      color: const Color(0xFFFF8C00),
      bgGradient: [const Color(0xFFFFD194), const Color(0xFFFFB75E)],
      privileges: [
        Privilege("SVIP Badge", "Display your honorable identity", Icons.workspace_premium),
        Privilege("Prioritised Seat", "Priority sitting in chatroom", Icons.chair),
        Privilege("Return 3% stars", "Get exclusive recharge bonus", Icons.stars),
      ],
    ),
    SVIPData(
      tier: "SVIP 2",
      minLevel: 61,
      color: const Color(0xFFDAA520),
      bgGradient: [const Color(0xFFFFE259), const Color(0xFFFFA751)],
      privileges: [
        Privilege("SVIP Badge", "Display your honorable identity", Icons.workspace_premium),
        Privilege("SVIP Pendant", "Display your premium frame", Icons.filter_vintage),
        Privilege("Prioritised Seat", "Priority sitting in chatroom", Icons.chair),
        Privilege("Return 5% stars", "Get exclusive recharge bonus", Icons.stars),
        Privilege("Exclusive Service", "Dedicated customer support", Icons.headset_mic),
      ],
    ),
    SVIPData(
      tier: "SVIP 3",
      minLevel: 71,
      color: const Color(0xFFFF4500),
      bgGradient: [const Color(0xFFFF5F6D), const Color(0xFFFFC371)],
      privileges: [
        Privilege("SVIP Badge", "Display your honorable identity", Icons.workspace_premium),
        Privilege("SVIP Pendant", "Display your premium frame", Icons.filter_vintage),
        Privilege("Entry effect", "Cool entrance animation", Icons.auto_awesome),
        Privilege("Prioritised Seat", "Priority sitting in chatroom", Icons.chair),
        Privilege("Return 7% stars", "Get exclusive recharge bonus", Icons.stars),
        Privilege("Exclusive Service", "Dedicated customer support", Icons.headset_mic),
      ],
    ),
    SVIPData(
      tier: "SVIP 4",
      minLevel: 81,
      color: const Color(0xFF8A2BE2),
      bgGradient: [const Color(0xFF8E2DE2), const Color(0xFF4A00E0)],
      privileges: [
        Privilege("SVIP Badge", "Display your honorable identity", Icons.workspace_premium),
        Privilege("SVIP Pendant", "Display your premium frame", Icons.filter_vintage),
        Privilege("Entry effect", "Cool entrance animation", Icons.auto_awesome),
        Privilege("Prioritised Seat", "Priority sitting in chatroom", Icons.chair),
        Privilege("Return 10% stars", "Get exclusive recharge bonus", Icons.stars),
        Privilege("Exclusive Service", "Dedicated customer support", Icons.headset_mic),
      ],
    ),
    SVIPData(
      tier: "SVIP 5",
      minLevel: 91,
      color: const Color(0xFFFF1493),
      bgGradient: [const Color(0xFFF093FB), const Color(0xFFF5576C)],
      privileges: [
        Privilege("SVIP Badge", "Display your honorable identity", Icons.workspace_premium),
        Privilege("SVIP Pendant", "Display your premium frame", Icons.filter_vintage),
        Privilege("Special Entry", "Grand entrance animation", Icons.auto_fix_high),
        Privilege("Prioritised Seat", "Priority sitting in chatroom", Icons.chair),
        Privilege("Return 15% stars", "Get exclusive recharge bonus", Icons.stars),
        Privilege("Exclusive Service", "Dedicated customer support", Icons.headset_mic),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    int currentTierIndex = 0;
    int lvl = userLevel.value;
    if (lvl >= 91) currentTierIndex = 4;
    else if (lvl >= 81) currentTierIndex = 3;
    else if (lvl >= 71) currentTierIndex = 2;
    else if (lvl >= 61) currentTierIndex = 1;
    else if (lvl >= 51) currentTierIndex = 0;

    _tabController = TabController(length: 5, vsync: this, initialIndex: currentTierIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0C29),
      body: Stack(
        children: [
          // Background Gradient
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF24243E), Color(0xFF302B63), Color(0xFF0F0C29)],
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Top Header with Back Button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
                        onPressed: () => Get.back(),
                      ),
                      const Text(
                        "SVIP PRIVILEGES",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold', letterSpacing: 1.5),
                      ),
                    ],
                  ),
                ),
                
                // Tab Bar
                TabBar(
                  controller: _tabController,
                  isScrollable: false,
                  indicatorColor: Colors.amber,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white38,
                  labelStyle: const TextStyle(fontFamily: 'abold', fontSize: 13),
                  tabs: const [
                    Tab(text: "SVIP1"),
                    Tab(text: "SVIP2"),
                    Tab(text: "SVIP3"),
                    Tab(text: "SVIP4"),
                    Tab(text: "SVIP5"),
                  ],
                ),
                
                // Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: svipTiers.map((tier) => _buildTierView(tier)).toList(),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTierView(SVIPData tier) {
    bool isAchieved = userLevel.value >= tier.minLevel;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main SVIP Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(25),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: tier.bgGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: tier.color.withOpacity(0.5),
                  blurRadius: 15,
                  spreadRadius: 2,
                )
              ],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tier.tier,
                          style: const TextStyle(color: Colors.white, fontSize: 28, fontFamily: 'abold'),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Level ≥ ${tier.minLevel}",
                          style: TextStyle(color: Colors.white.withOpacity(0.9), fontSize: 16, fontFamily: 'amidum'),
                        ),
                      ],
                    ),
                    Icon(Icons.workspace_premium, color: Colors.white.withOpacity(0.5), size: 60),
                  ],
                ),
                const SizedBox(height: 30),
                
                // Status Section
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Icon(isAchieved ? Icons.check_circle : Icons.lock, color: Colors.white, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        isAchieved ? "Obtained" : "Not Obtained",
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontFamily: 'abold'),
                      ),
                      const Spacer(),
                      if (!isAchieved)
                        Text(
                          "Need ${tier.minLevel - userLevel.value} levels",
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 35),
          
          const Text(
            "Obtained Privileges",
            style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
          ),
          
          const SizedBox(height: 15),
          
          // Privileges List
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: tier.privileges.length,
            separatorBuilder: (c, i) => const SizedBox(height: 15),
            itemBuilder: (context, index) {
              final priv = tier.privileges[index];
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tier.color.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(priv.icon, color: tier.color, size: 24),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            priv.name,
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold'),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            priv.description,
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    Icon(isAchieved ? Icons.verified : Icons.lock_outline, color: isAchieved ? tier.color : Colors.white24, size: 20),
                  ],
                ),
              );
            },
          ),
          
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class SVIPData {
  final String tier;
  final int minLevel;
  final Color color;
  final List<Color> bgGradient;
  final List<Privilege> privileges;

  SVIPData({required this.tier, required this.minLevel, required this.color, required this.bgGradient, required this.privileges});
}

class Privilege {
  final String name;
  final String description;
  final IconData icon;

  Privilege(this.name, this.description, this.icon);
}
