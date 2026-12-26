import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/APP_variables/VipConfig.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/MyWalletView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class VipCenterView extends StatefulWidget {
  const VipCenterView({Key? key}) : super(key: key);

  @override
  State<VipCenterView> createState() => _VipCenterViewState();
}

class _VipCenterViewState extends State<VipCenterView> {
  late PageController _pageController;
  late int viewedLevelIndex;
  final UserProfileController userProfileController = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);

  @override
  void initState() {
    super.initState();
    int currentLvl = userVipLevel.value;
    if (currentLvl < 1) currentLvl = 1;
    if (currentLvl > 16) currentLvl = 16;

    viewedLevelIndex = currentLvl - 1;
    _pageController = PageController(initialPage: viewedLevelIndex, viewportFraction: 0.5);
    if (userProfileController.profileData == null) {
      userProfileController.profileget();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      int activeVipLvl = userVipLevel.value;
      double activeExp = userVipExp.value;
      
      VipLevel viewedLevelConfig = VipConfig.levels[viewedLevelIndex];
      int unlockedPrivileges = VipConfig.privileges.where((p) => (viewedLevelIndex + 1) >= p.unlockLevel).length;

      return Scaffold(
        backgroundColor: const Color(0xFF1B1B28), // Dark VIP theme
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Get.back(),
          ),
          title: const Text("VIP Center", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.help_outline, color: Colors.white),
              onPressed: _showVipRulesDialog,
            )
          ],
        ),
        body: Stack(
          children: [
            SingleChildScrollView(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom + 120),
              child: Column(
                children: [
                  _buildTopProfileCard(activeVipLvl, activeExp),
                  const SizedBox(height: 20),
                  _buildVipCarousel(activeVipLvl),
                  const SizedBox(height: 20),
                  _buildDressingUpSection(viewedLevelConfig, activeVipLvl),
                  const SizedBox(height: 20),
                  _buildPrivilegesSection(unlockedPrivileges, viewedLevelIndex + 1),
                ],
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFF232332),
                    borderRadius: BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      Get.to(() => const MyWalletView());
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFD166), // Gold button
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text("Recharge now", style: TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
            )
          ],
        ),
      );
    });
  }

  void _showVipRulesDialog() {
    Get.defaultDialog(
      title: "VIP Rules & Milestones",
      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      backgroundColor: const Color(0xFF1E1B2E),
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text("• 1 Diamond recharge = 1 VIP EXP Point.", style: TextStyle(color: Colors.white70, fontSize: 13)),
            SizedBox(height: 6),
            Text("• Each VIP level requires multiples of 9,000 Points:", style: TextStyle(color: Colors.white70, fontSize: 13)),
            SizedBox(height: 4),
            Text("  - VIP 1: 9,000 Points (9,000 Diamonds)\n  - VIP 2: 18,000 Points (18,000 Diamonds)\n  - VIP 3: 27,000 Points\n  - VIP 16: 144,000 Points", style: TextStyle(color: Colors.amber, fontSize: 12)),
            SizedBox(height: 6),
            Text("• Unlocking VIP levels grants exclusive Entrance animations, Couple Cards, Avatar Frames, and Chat Bubbles to equip and use in the app.", style: TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
      ),
      textConfirm: "Understood",
      confirmTextColor: Colors.black,
      buttonColor: Colors.amber,
      onConfirm: () => Get.back(),
    );
  }

  Widget _buildTopProfileCard(int activeVipLvl, double activeExp) {
    VipLevel nextConfig;
    if (activeVipLvl < 1) {
      nextConfig = VipConfig.levels[0];
    } else if (activeVipLvl < 16) {
      nextConfig = VipConfig.levels[activeVipLvl];
    } else {
      nextConfig = VipConfig.levels[15];
    }

    double progress = 1.0;
    if (activeVipLvl < 16) {
      double prevReq = activeVipLvl > 0 ? VipConfig.levels[activeVipLvl - 1].reqExp : 0;
      double nextReq = nextConfig.reqExp;
      if (nextReq > prevReq) {
        progress = (activeExp - prevReq) / (nextReq - prevReq);
        if (progress < 0) progress = 0.0;
        if (progress > 1) progress = 1.0;
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF282838),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF3A3A4E),
                ),
                clipBehavior: Clip.hardEdge,
                child: userProfile.value.isNotEmpty && userProfile.value != "null"
                    ? AppMediaImage(
                        userProfile.value,
                        width: 50,
                        height: 50,
                        fit: BoxFit.cover,
                        fallback: const Icon(Icons.person, color: Colors.white70, size: 28),
                      )
                    : const Icon(Icons.person, color: Colors.white70, size: 28),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(userName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFFFB300), Color(0xFFFF6F00)]),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        activeVipLvl > 0 ? "VIP $activeVipLvl MEMBER" : "NON-VIP",
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    )
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text("${activeExp.toInt()}/${activeVipLvl < 16 ? nextConfig.reqExp.toInt() : 'Max'} Points", style: const TextStyle(color: Colors.white54, fontSize: 12)),
              Text("VIP $activeVipLvl", style: const TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.white12,
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.amber),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVipCarousel(int activeVipLvl) {
    return SizedBox(
      height: 270,
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            viewedLevelIndex = index;
          });
        },
        itemCount: 16,
        itemBuilder: (context, index) {
          bool isActive = index == viewedLevelIndex;
          double scale = isActive ? 1.0 : 0.72;
          double opacity = isActive ? 1.0 : 0.45;
          VipLevel levelConfig = VipConfig.levels[index];

          Color glowColor = Colors.cyanAccent;
          if (index == 1) glowColor = Colors.amber;
          if (index == 2) glowColor = Colors.purpleAccent;
          if (index == 3) glowColor = Colors.tealAccent;
          if (index >= 4) glowColor = Colors.redAccent;

          return TweenAnimationBuilder(
            tween: Tween<double>(begin: scale, end: scale),
            duration: const Duration(milliseconds: 300),
            builder: (context, double value, child) {
              return Transform.scale(
                scale: value,
                child: Opacity(
                  opacity: opacity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: isActive ? 160 : 110,
                        height: isActive ? 160 : 110,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: isActive ? [
                            BoxShadow(
                              color: glowColor.withOpacity(0.55),
                              blurRadius: 28,
                              spreadRadius: 6,
                            ),
                          ] : [],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(100),
                          child: AppMediaImage(
                            levelConfig.badgeImage,
                            fit: BoxFit.cover,
                            fallback: Icon(
                              Icons.workspace_premium,
                              color: isActive ? Colors.amber : Colors.grey,
                              size: isActive ? 80 : 60,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        levelConfig.title,
                        style: TextStyle(
                          color: isActive ? glowColor : Colors.white,
                          fontSize: isActive ? 22 : 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Exp ${levelConfig.reqExp.toInt()} Points",
                        style: const TextStyle(color: Colors.white54, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildDressingUpSection(VipLevel viewedLevelConfig, int activeVipLvl) {
    final dressingItems = VipConfig.getDressingItemsForLevel(viewedLevelIndex + 1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Level dressing up"),
          const SizedBox(height: 12),
          SizedBox(
            height: 105,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dressingItems.length,
              separatorBuilder: (ctx, idx) => const SizedBox(width: 10),
              itemBuilder: (ctx, idx) {
                final item = dressingItems[idx];
                return _buildDressingCard(item, viewedLevelIndex + 1, activeVipLvl);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDressingCard(VipDressingItem item, int level, int activeVipLvl) {
    bool isUnlocked = activeVipLvl >= level || isAppAdmin.value;

    return GestureDetector(
      onTap: () => _showDressingItemDialog(item, level, isUnlocked),
      child: Container(
        width: 82,
        height: 102,
        decoration: BoxDecoration(
          color: const Color(0xFF282838),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isUnlocked ? Colors.amber.withOpacity(0.5) : Colors.white12),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: AppMediaImage(item.image, fit: BoxFit.cover, width: 62, height: 62),
              ),
            ),
            if (item.hasPlay)
              Positioned(
                top: 5,
                right: 5,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(
                    color: Color(0xFF6B48FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.play_arrow, color: Colors.white, size: 12),
                ),
              ),
            if (!isUnlocked)
              Positioned(
                top: 5,
                left: 5,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.lock, color: Colors.white70, size: 10),
                ),
              ),
            Positioned(
              bottom: 4,
              child: Text(
                item.category,
                style: TextStyle(color: isUnlocked ? Colors.amber : Colors.white70, fontSize: 9, fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDressingItemDialog(VipDressingItem item, int level, bool isUnlocked) {
    Get.defaultDialog(
      title: "${item.title} (${item.category})",
      titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
      backgroundColor: const Color(0xFF1E1B2E),
      content: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isUnlocked ? Colors.amber : Colors.white24, width: 2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AppMediaImage(item.image, height: 130, fit: BoxFit.contain),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item.description,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isUnlocked ? Colors.green.withOpacity(0.2) : Colors.amber.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isUnlocked
                  ? "✓ Unlocked at VIP $level"
                  : "🔒 Requires VIP $level (${VipConfig.levels[level - 1].reqExp.toInt()} Diamonds)",
              style: TextStyle(
                color: isUnlocked ? Colors.greenAccent : Colors.amberAccent,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      textConfirm: isUnlocked ? "✨ Equip Now" : "💎 Recharge Now",
      confirmTextColor: Colors.black,
      buttonColor: isUnlocked ? const Color(0xFFFFD166) : Colors.amber,
      onConfirm: () async {
        Get.back();
        if (isUnlocked) {
          await _equipItem(item, level);
        } else {
          Get.to(() => const MyWalletView());
        }
      },
      textCancel: "Close",
      cancelTextColor: Colors.white54,
    );
  }

  Future<void> _equipItem(VipDressingItem item, int level) async {
    try {
      String itemType = item.category.toLowerCase().replaceAll(' ', '_');
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/equipVipItem"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userID,
          "itemType": itemType,
          "itemId": item.id,
          "vipLevel": level,
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: "🎉 ${item.title} Equipped Successfully!",
            backgroundColor: Colors.green,
            textColor: Colors.white,
          );
          if (itemType == "avatar_frame" || itemType == "frame") {
            getstorage.write("currentFrame", item.id);
            if (userProfileController.profileData?["userProfile"] != null) {
              userProfileController.profileData["userProfile"]["currentFrame"] = item.id;
            }
          } else if (itemType == "entrance" || itemType == "animation") {
            getstorage.write("equippedEntryAnimation", item.id);
            if (userProfileController.profileData?["userProfile"] != null) {
              userProfileController.profileData["userProfile"]["equippedEntryAnimation"] = item.id;
            }
          } else if (itemType == "chat_bubble" || itemType == "bubble") {
            getstorage.write("chatBubble", item.id);
            if (userProfileController.profileData?["userProfile"] != null) {
              userProfileController.profileData["userProfile"]["chatBubble"] = item.id;
            }
          } else if (itemType == "couple_card" || itemType == "card") {
            getstorage.write("coupleCard", item.id);
            if (userProfileController.profileData?["userProfile"] != null) {
              userProfileController.profileData["userProfile"]["coupleCard"] = item.id;
            }
          }
          userProfileController.profileget();
          setState(() {});
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to equip item");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error equipping item: $e");
    }
  }

  Widget _buildPrivilegesSection(int unlockedCount, int viewedLevel) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _buildSectionHeader("Privileges($unlockedCount/${VipConfig.privileges.length})"),
          const SizedBox(height: 15),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: VipConfig.privileges.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.88,
              crossAxisSpacing: 10,
              mainAxisSpacing: 15,
            ),
            itemBuilder: (context, index) {
              final privilege = VipConfig.privileges[index];
              final isUnlocked = viewedLevel >= privilege.unlockLevel;
              return _buildPrivilegeItem(privilege, isUnlocked);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(height: 1, width: 30, color: Colors.amber.withOpacity(0.5)),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        Container(height: 1, width: 30, color: Colors.amber.withOpacity(0.5)),
      ],
    );
  }

  Widget _buildPrivilegeItem(VipPrivilege privilege, bool isUnlocked) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isUnlocked ? const Color(0xFF282838) : Colors.transparent,
            border: Border.all(color: isUnlocked ? Colors.transparent : Colors.white12),
          ),
          child: Icon(privilege.icon, color: isUnlocked ? Colors.amber : Colors.white24, size: 30),
        ),
        const SizedBox(height: 8),
        Text(
          privilege.name,
          textAlign: TextAlign.center,
          maxLines: 2,
          style: TextStyle(color: isUnlocked ? Colors.white70 : Colors.white24, fontSize: 11),
        ),
      ],
    );
  }
}
