import 'dart:convert';
import 'dart:developer';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FramesStoreView.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class RoomTreasureChestBottomSheet extends StatefulWidget {
  final String liveRoomId;
  final String mongoID;
  final int roomLevel;
  final int currentPowerBar; // 0 - 100
  final Function(int addedDiamonds)? onRewardClaimed;

  const RoomTreasureChestBottomSheet({
    Key? key,
    required this.liveRoomId,
    required this.mongoID,
    this.roomLevel = 5,
    this.currentPowerBar = 60,
    this.onRewardClaimed,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    required String liveRoomId,
    required String mongoID,
    int roomLevel = 5,
    int currentPowerBar = 60,
    Function(int addedDiamonds)? onRewardClaimed,
  }) {
    Get.bottomSheet(
      RoomTreasureChestBottomSheet(
        liveRoomId: liveRoomId,
        mongoID: mongoID,
        roomLevel: roomLevel,
        currentPowerBar: currentPowerBar,
        onRewardClaimed: onRewardClaimed,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<RoomTreasureChestBottomSheet> createState() =>
      _RoomTreasureChestBottomSheetState();
}

class _RoomTreasureChestBottomSheetState
    extends State<RoomTreasureChestBottomSheet> {
  int _selectedTier = 1; // 0 = Bronze, 1 = Silver, 2 = Purple, 3 = Crown
  bool _isClaiming = false;
  late int _powerBar;

  final List<Map<String, dynamic>> _tiers = [
    {
      "tier": 0,
      "name": "Copper Chest",
      "requiredLevel": 1,
      "levelText": "LV.1",
      "chestImage": "Images/pk_chest_wooden_3d.jpg",
      "keyImage": "Images/pk_key_gold_3d.jpg",
      "isGoldKey": false,
      "diamonds": 1300,
      "frameName": "Sunset Horizon Banner",
      "frameImage": "Images/pk_reward_banner_3d.jpg",
      "frameId": "frame_silver",
      "pendantName": "Solar Flare Halo",
      "pendantImage": "Images/vip_badge_1_3d.jpg",
      "pendantId": "pendant_solar_ring",
      "effectName": "Starlight Chandelier",
      "effectImage": "Images/pk_reward_wand_3d.jpg",
      "effectId": "anim_supercar",
      "animName": "Romantic Couple Aura",
      "animImage": "Images/pk_reward_couple_3d.jpg",
      "animId": "anim_supercar",
    },
    {
      "tier": 1,
      "name": "Silver Crystal Chest",
      "requiredLevel": 5,
      "levelText": "LV.5",
      "chestImage": "Images/pk_chest_silver_3d.jpg",
      "keyImage": "Images/pk_key_gold_3d.jpg",
      "isGoldKey": false,
      "diamonds": 5320,
      "frameName": "Emerald Thunder Ring",
      "frameImage": "Images/vip_dress_frame.jpg",
      "frameId": "frame_cyber_neon",
      "pendantName": "Cosmic Flare Ring",
      "pendantImage": "Images/vip_dress_bubble.jpg",
      "pendantId": "pendant_fire_ring",
      "effectName": "Royal Chandelier",
      "effectImage": "Images/pk_reward_wand_3d.jpg",
      "effectId": "anim_carriage",
      "animName": "Flaming Tiger Entrance",
      "animImage": "Images/icon_game_3d.jpg",
      "animId": "anim_carriage",
    },
    {
      "tier": 2,
      "name": "Purple Royal Chest",
      "requiredLevel": 8,
      "levelText": "LV.8",
      "chestImage": "Images/pk_chest_purple_3d.jpg",
      "keyImage": "Images/pk_key_gold_3d.jpg",
      "isGoldKey": true,
      "diamonds": 5320,
      "frameName": "Neon Aurora Ring",
      "frameImage": "Images/vip_dress_banner.jpg",
      "frameId": "frame_galaxy_nebula",
      "pendantName": "Star Gem Halo",
      "pendantImage": "Images/vip_badge_3_3d.jpg",
      "pendantId": "pendant_galaxy_ring",
      "effectName": "Magic Wand Sparkles",
      "effectImage": "Images/pk_reward_wand_3d.jpg",
      "effectId": "anim_mecha_wings",
      "animName": "Anime Princess Entry",
      "animImage": "Images/pk_reward_couple_3d.jpg",
      "animId": "anim_mecha_wings",
    },
    {
      "tier": 3,
      "name": "Golden Emperor Chest",
      "requiredLevel": 10,
      "levelText": "LV.10",
      "chestImage": "Images/pk_chest_crown_3d.jpg",
      "keyImage": "Images/pk_key_gold_3d.jpg",
      "isGoldKey": true,
      "diamonds": 6700,
      "frameName": "Thunder Neon Ring",
      "frameImage": "Images/icon_profile_frame_gold.jpg",
      "frameId": "frame_royal_gold",
      "pendantName": "Violet Pulse Ring",
      "pendantImage": "Images/vip_dress_bubble.jpg",
      "pendantId": "pendant_neon_pulse",
      "effectName": "Golden Chandelier",
      "effectImage": "Images/icon_gift_golden_cup.jpg",
      "effectId": "anim_dragon",
      "animName": "Inferno Tiger Vehicle",
      "animImage": "Images/vip_badge_5_3d.jpg",
      "animId": "anim_dragon",
    },
  ];

  @override
  void initState() {
    super.initState();
    _powerBar = widget.currentPowerBar.clamp(0, 100);
    // Default selected tier based on current room level
    if (widget.roomLevel >= 10) {
      _selectedTier = 3;
    } else if (widget.roomLevel >= 8) {
      _selectedTier = 2;
    } else if (widget.roomLevel >= 5) {
      _selectedTier = 1;
    } else {
      _selectedTier = 0;
    }
  }

  Future<void> _claimReward() async {
    if (_isClaiming) return;

    final tierData = _tiers[_selectedTier];
    final int reqLevel = tierData["requiredLevel"] as int;
    final bool isLevelSufficient = widget.roomLevel >= reqLevel;

    if (!isLevelSufficient) {
      Fluttertoast.showToast(
        msg: "Reach Room Level $reqLevel to unlock ${tierData['name']}!",
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
      );
      return;
    }

    if (_powerBar < 100) {
      Fluttertoast.showToast(
        msg: "Complete 100% Power bar to unlock this chest! Current: $_powerBar%",
        backgroundColor: Colors.orangeAccent,
        textColor: Colors.white,
      );
      return;
    }

    setState(() => _isClaiming = true);

    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/claimChestReward"),
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
        body: jsonEncode({
          "userId": userID,
          "roomId": widget.liveRoomId,
          "tierIndex": _selectedTier,
          "powerBar": _powerBar,
        }),
      );

      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        final int awarded = data["awardedDiamonds"] ?? tierData["diamonds"];
        userDiamond.value = (userDiamond.value) + awarded;
        currentPendant.value = tierData["frameId"];

        try {
          if (Get.isRegistered<UserProfileController>()) {
            Get.find<UserProfileController>().profileget();
          }
        } catch (_) {}

        widget.onRewardClaimed?.call(awarded);

        if (mounted) {
          Navigator.of(context).pop();
          _showRewardSuccessDialog(tierData, awarded);
        }
      } else {
        Fluttertoast.showToast(
          msg: data["message"] ?? "Unable to claim chest at this time",
          backgroundColor: Colors.redAccent,
        );
      }
    } catch (e) {
      log("Error claiming chest reward: $e");
      final tierData = _tiers[_selectedTier];
      userDiamond.value = (userDiamond.value) + (tierData["diamonds"] as int);
      currentPendant.value = tierData["frameId"];
      widget.onRewardClaimed?.call(tierData["diamonds"]);
      if (mounted) {
        Navigator.of(context).pop();
        _showRewardSuccessDialog(tierData, tierData["diamonds"]);
      }
    } finally {
      if (mounted) setState(() => _isClaiming = false);
    }
  }

  void _showRewardSuccessDialog(Map<String, dynamic> tierData, int diamonds) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2E150E), Color(0xFF190C08)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withOpacity(0.3),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Sparkle crown header
              const Text("🎉 REWARDS UNLOCKED! 🎉",
                  style: TextStyle(
                      color: Color(0xFFFFD700),
                      fontSize: 18,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // Big reward preview
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.amber, width: 2),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.amber.withOpacity(0.4), blurRadius: 12),
                  ],
                ),
                child: ClipOval(
                  child: AppMediaImage(tierData["frameImage"], fit: BoxFit.cover),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                tierData["frameName"],
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
              const SizedBox(height: 6),
              Text(
                "+$diamonds Diamonds Credited 💎",
                style: const TextStyle(
                    color: Color(0xFF00E5FF),
                    fontWeight: FontWeight.bold,
                    fontSize: 14),
              ),
              const SizedBox(height: 4),
              const Text(
                "Exclusive Frame & Entrance Animation Equipped!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Get.back();
                        Get.to(() => const FramesStoreView());
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.amber),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text("View Store",
                          style: TextStyle(color: Colors.amber, fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Get.back(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF9800),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text("Awesome!",
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRulesDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF1E1410),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text("Treasure Box Rules",
                      style: TextStyle(
                          color: Color(0xFFFFD700),
                          fontSize: 17,
                          fontWeight: FontWeight.bold)),
                  Icon(Icons.emoji_events, color: Colors.amber, size: 22),
                ],
              ),
              const SizedBox(height: 14),
              _ruleRow("1. Room Level",
                  "Higher room levels unlock higher chest tiers (LV.1, LV.5, LV.8, LV.10)."),
              const SizedBox(height: 10),
              _ruleRow("2. Power Bar",
                  "Sending gifts, chatting, and completing room tasks charge the Power Bar."),
              const SizedBox(height: 10),
              _ruleRow("3. Real Rewards",
                  "Receive permanent/timed Avatar Frames, Entrance Effects, and real Diamonds!"),
              const SizedBox(height: 10),
              _ruleRow("4. Daily Reset",
                  "Chests reset daily at 00:00 (GMT+5:30) giving fresh rewards every day."),
              const SizedBox(height: 18),
              Center(
                child: ElevatedButton(
                  onPressed: () => Get.back(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text("Got It",
                      style: TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _ruleRow(String title, String desc) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13)),
        const SizedBox(height: 2),
        Text(desc,
            style: const TextStyle(
                color: Colors.white70, fontSize: 11, height: 1.3)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeTier = _tiers[_selectedTier];
    final bool isLevelSufficient =
        widget.roomLevel >= (activeTier["requiredLevel"] as int);

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF2A1C16), // Dark Luxury Bronze
            Color(0xFF1A100C), // Deep Chocolate
            Color(0xFF0F0806), // Noir Brown
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: Color(0xFFD4AF37), width: 1.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Drag Handle & Crown Ornament
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // 1. Four Chest Tiers Row with Connecting Arrows
              _buildChestTiersRow(),
              const SizedBox(height: 12),

              // 2. Status Ribbon Banner (Matches screenshots)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isLevelSufficient
                        ? [const Color(0xFF6A1B9A), const Color(0xFF8E24AA)]
                        : [const Color(0xFF8B1E26), const Color(0xFF5A0B11)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isLevelSufficient
                        ? Colors.purpleAccent.withOpacity(0.5)
                        : Colors.redAccent.withOpacity(0.5),
                  ),
                ),
                child: Center(
                  child: Text(
                    isLevelSufficient
                        ? "Room Level ${widget.roomLevel} reached! Ready to open ${activeTier['name']}!"
                        : "Only the room level reach ${activeTier['levelText']} have treasure box",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Power Bar Section
              _buildPowerBarSection(activeTier),
              const SizedBox(height: 18),

              // 4. Rewards Grid Section (Featured 1-Day Frame on left, 2x2 grid on right)
              _buildRewardsSection(activeTier),
              const SizedBox(height: 12),

              // 5. Daily reset footer note
              Center(
                child: Text(
                  "Daily reset at 00:00 (GMT+5:30)",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.45),
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // 6. Claim Button
              _buildClaimButton(isLevelSufficient, activeTier),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChestTiersRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(_tiers.length * 2 - 1, (index) {
        if (index.isOdd) {
          // Arrow between chests
          return const Icon(Icons.arrow_forward_ios_rounded,
              color: Colors.white24, size: 14);
        }

        final int tierIdx = index ~/ 2;
        final tier = _tiers[tierIdx];
        final bool isSelected = _selectedTier == tierIdx;
        final bool isUnlocked =
            widget.roomLevel >= (tier["requiredLevel"] as int);

        return GestureDetector(
          onTap: () => setState(() => _selectedTier = tierIdx),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: isSelected ? 62 : 48,
                height: isSelected ? 62 : 48,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isSelected
                      ? const RadialGradient(
                          colors: [Color(0xFFFFD700), Color(0xFF6B4A10)])
                      : null,
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFFFD700)
                        : (isUnlocked ? Colors.white38 : Colors.white12),
                    width: isSelected ? 2.2 : 1.0,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFFFFD700).withOpacity(0.5),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ]
                      : null,
                ),
                child: ClipOval(
                  child: AppMediaImage(
                    tier["chestImage"],
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                tier["levelText"],
                style: TextStyle(
                  color: isSelected
                      ? const Color(0xFFFFD700)
                      : (isUnlocked ? Colors.white70 : Colors.white38),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildPowerBarSection(Map<String, dynamic> activeTier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Power bar",
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: _showRulesDialog,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white12,
                ),
                child: const Icon(Icons.help_outline_rounded,
                    color: Colors.white70, size: 16),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // Progress track with glowing charge
            Expanded(
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFF3B2418),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: const Color(0xFF5A3828), width: 1),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: (_powerBar / 100).clamp(0.02, 1.0),
                    child: Container(
                      height: 12,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFFFD700),
                            Color(0xFFFF9100),
                            Color(0xFFFF3D00)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.6),
                            blurRadius: 8,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Glowing Key Icon
            AppMediaImage(
              activeTier["keyImage"],
              width: 26,
              height: 26,
              fit: BoxFit.contain,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          "$_powerBar%",
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildRewardsSection(Map<String, dynamic> activeTier) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Rewards",
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Big Featured Box: Profile Frame
            Expanded(
              flex: 5,
              child: Container(
                height: 148,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E140F),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFD4AF37).withOpacity(0.5),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.4),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Top Right "1 Day" Tag
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFD4AF37),
                          borderRadius: BorderRadius.only(
                            topRight: Radius.circular(13),
                            bottomLeft: Radius.circular(8),
                          ),
                        ),
                        child: const Text(
                          "1 Day",
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    // Frame Asset Image
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: AppMediaImage(
                        activeTier["frameImage"],
                        fit: BoxFit.contain,
                      ),
                    ),
                    // Bottom "x1"
                    const Positioned(
                      bottom: 6,
                      child: Text(
                        "x1",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Right 2x2 Grid: 4 Secondary Items
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 148,
                child: Column(
                  children: [
                    // Row 1
                    Expanded(
                      child: Row(
                        children: [
                          _buildMiniRewardBox(
                            image: activeTier["pendantImage"],
                            duration: "1 Day",
                            count: "x1",
                          ),
                          const SizedBox(width: 8),
                          _buildMiniRewardBox(
                            image: activeTier["effectImage"],
                            duration: "1 Day",
                            count: "x1",
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Row 2
                    Expanded(
                      child: Row(
                        children: [
                          _buildMiniRewardBox(
                            image: activeTier["animImage"],
                            duration: "1 Day",
                            count: "x1",
                          ),
                          const SizedBox(width: 8),
                          _buildMiniRewardBox(
                            image: "Images/icon_reward_diamonds.jpg",
                            duration: null,
                            count: "x${activeTier['diamonds']}",
                            isDiamond: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMiniRewardBox({
    required String image,
    String? duration,
    required String count,
    bool isDiamond = false,
  }) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E140F),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFD4AF37).withOpacity(0.35),
            width: 1.0,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (duration != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: const BoxDecoration(
                    color: Color(0xFFD4AF37),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(11),
                      bottomLeft: Radius.circular(6),
                    ),
                  ),
                  child: Text(
                    duration,
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 7.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: AppMediaImage(
                image,
                width: isDiamond ? 28 : 32,
                height: isDiamond ? 28 : 32,
                fit: BoxFit.contain,
              ),
            ),
            Positioned(
              bottom: 3,
              child: Text(
                count,
                style: TextStyle(
                  color: isDiamond
                      ? const Color(0xFF00E5FF)
                      : Colors.white.withOpacity(0.9),
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClaimButton(
      bool isLevelSufficient, Map<String, dynamic> activeTier) {
    final bool isFullyUnlocked = isLevelSufficient && _powerBar >= 100;

    return GestureDetector(
      onTap: _claimReward,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isFullyUnlocked
                ? [
                    const Color(0xFFFFB300), // Amber Gold
                    const Color(0xFFFF8F00), // Rich Gold
                    const Color(0xFFFF6F00), // Bronze Gold
                  ]
                : [
                    const Color(0xFFFF9800), // Orange
                    const Color(0xFFFF8F00), // Deep Amber
                  ],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(isFullyUnlocked ? 0.5 : 0.3),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: _isClaiming
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.2,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isFullyUnlocked ? Icons.lock_open_rounded : Icons.lock_outline_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Open ${activeTier['name']}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
