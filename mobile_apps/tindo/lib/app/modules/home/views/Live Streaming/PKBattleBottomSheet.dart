import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import '../../../../API_Services/app_url.dart';
import '../../../../data/APP_variables/AppVariable.dart';
import '../../../../custom/AvatarFrameWidget.dart';
import '../../../../custom/app_media_widgets.dart';

class ChestTier {
  final String name;
  final String assetPath;
  final Color glowColor;
  final int requiredPower;
  final String rewardFrame;
  final String rewardName;

  ChestTier({
    required this.name,
    required this.assetPath,
    required this.glowColor,
    required this.requiredPower,
    required this.rewardFrame,
    required this.rewardName,
  });
}

class PKBattleBottomSheet extends StatefulWidget {
  final int currentPower; // 0-100 power bar %
  final bool canClaim;
  final VoidCallback? onClaim;
  final VoidCallback? onStartPK;
  final bool isBattleActive;
  final String? roomId;
  final String? hostId;
  final String? hostName;
  final String? hostImage;
  final List<Map<String, dynamic>>? inRoomUsers;
  final Function(Map<String, dynamic>)? onChallengeSelected;

  const PKBattleBottomSheet({
    Key? key,
    this.currentPower = 0,
    this.canClaim = false,
    this.onClaim,
    this.onStartPK,
    this.isBattleActive = false,
    this.roomId,
    this.hostId,
    this.hostName,
    this.hostImage,
    this.inRoomUsers,
    this.onChallengeSelected,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    int currentPower = 0,
    bool canClaim = false,
    VoidCallback? onClaim,
    VoidCallback? onStartPK,
    bool isBattleActive = false,
    String? roomId,
    String? hostId,
    String? hostName,
    String? hostImage,
    List<Map<String, dynamic>>? inRoomUsers,
    Function(Map<String, dynamic>)? onChallengeSelected,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PKBattleBottomSheet(
        currentPower: currentPower,
        canClaim: canClaim,
        onClaim: onClaim,
        onStartPK: onStartPK,
        isBattleActive: isBattleActive,
        roomId: roomId,
        hostId: hostId,
        hostName: hostName,
        hostImage: hostImage,
        inRoomUsers: inRoomUsers,
        onChallengeSelected: onChallengeSelected,
      ),
    );
  }

  @override
  State<PKBattleBottomSheet> createState() => _PKBattleBottomSheetState();
}

class _PKBattleBottomSheetState extends State<PKBattleBottomSheet>
    with SingleTickerProviderStateMixin {
  // 0: Vote PK, 1: Personal gift PK, 2: Team gift pk, 3: Chests/Stats
  int _selectedTab = 0;

  // Selected duration in minutes (1, 3, 5, 10, 30)
  int _selectedDuration = 1;

  // Jackpot mode toggle switch
  bool _jackpotMode = false;

  // Selected Gift for Gift PK
  Map<String, dynamic> _selectedGift = {
    "name": "Luxury Diamond Box",
    "coin": 50,
    "icon": "Images/icon_gift_emerald_box.jpg",
  };

  // Available gifts for PK
  final List<Map<String, dynamic>> _availableGifts = [
    {"name": "Luxury Diamond Box", "coin": 50, "icon": "Images/icon_gift_emerald_box.jpg"},
    {"name": "Golden Champion Cup", "coin": 100, "icon": "Images/icon_gift_golden_cup.jpg"},
    {"name": "Romance Rose Bouquet", "coin": 20, "icon": "Images/icon_gift_romance.jpg"},
    {"name": "Heart Diamond Ring", "coin": 200, "icon": "Images/icon_gift_emerald_box.jpg"},
    {"name": "Royal Magic Wand", "coin": 500, "icon": "Images/pk_reward_wand_3d.jpg"},
  ];

  // User PK stats
  bool _isLoadingStats = false;
  int _pkLevel = 1;
  int _pkExp = 0;
  int _targetExp = 200;
  int _pkWins = 0;
  int _pkBattles = 0;
  List<dynamic> _challenges = [];
  List<dynamic> _claimedChallenges = [];

  final List<ChestTier> tiers = [
    ChestTier(
      name: 'Wooden',
      assetPath: 'Images/pk_chest_wooden_3d.jpg',
      glowColor: const Color(0xFFCD853F),
      requiredPower: 25,
      rewardFrame: 'frame_rose_gold',
      rewardName: 'Romantic Rose Frame',
    ),
    ChestTier(
      name: 'Silver',
      assetPath: 'Images/pk_chest_silver_3d.jpg',
      glowColor: const Color(0xFF00E5FF),
      requiredPower: 50,
      rewardFrame: 'frame_cyber_neon',
      rewardName: 'Cyber Neon VIP Frame',
    ),
    ChestTier(
      name: 'Gold',
      assetPath: 'Images/pk_chest_purple_3d.jpg',
      glowColor: const Color(0xFFE040FB),
      requiredPower: 75,
      rewardFrame: 'frame_galaxy_nebula',
      rewardName: 'Galactic Astral Frame',
    ),
    ChestTier(
      name: 'Royal',
      assetPath: 'Images/pk_chest_crown_3d.jpg',
      glowColor: const Color(0xFFFFD700),
      requiredPower: 100,
      rewardFrame: 'frame_royal_gold',
      rewardName: 'Royal Golden Wings Frame',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserStats();
  }

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  Future<void> _fetchUserStats() async {
    if (!mounted) return;
    setState(() => _isLoadingStats = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}pkBattle/userStats/$userID"),
        headers: _authHeaders(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["stats"] != null) {
          final s = data["stats"];
          if (mounted) {
            setState(() {
              _pkLevel = (s["pkLevel"] ?? 1).toInt();
              _pkExp = (s["pkExp"] ?? 0).toInt();
              _targetExp = (s["targetExp"] ?? 200).toInt();
              _pkWins = (s["pkWins"] ?? 0).toInt();
              _pkBattles = (s["pkBattles"] ?? 0).toInt();
              _challenges = s["challenges"] ?? [];
              _claimedChallenges = s["claimedChests"] ?? [];
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching user PK stats: $e");
    } finally {
      if (mounted) setState(() => _isLoadingStats = false);
    }
  }

  Future<void> _claimChallenge(String challengeId) async {
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}pkBattle/claimChallengeReward"),
        headers: _authHeaders(json: true),
        body: jsonEncode({"userId": userID, "challengeId": challengeId}),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        Fluttertoast.showToast(msg: data["message"] ?? "Reward claimed!");
        _fetchUserStats();
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Failed to claim reward");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error claiming reward: $e");
    }
  }

  void _onConfirmPK() {
    Get.back();
    final modeNames = ["Vote PK", "Personal Gift PK", "Team Gift PK"];
    final modeKey = _selectedTab == 0 ? "vote_pk" : (_selectedTab == 1 ? "personal_gift_pk" : "team_gift_pk");

    Fluttertoast.showToast(
      msg: "🚀 Starting ${modeNames[_selectedTab]} (${_selectedDuration}m battle)!",
    );

    if (widget.onStartPK != null) {
      widget.onStartPK!();
    } else if (widget.onChallengeSelected != null) {
      widget.onChallengeSelected!({
        "mode": modeKey,
        "duration": _selectedDuration * 60,
        "jackpotMode": _jackpotMode,
        "gift": _selectedGift,
      });
    }
  }

  void _openGiftPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1733),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Select PK Battle Gift",
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 0.9,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                ),
                itemCount: _availableGifts.length,
                itemBuilder: (context, idx) {
                  final g = _availableGifts[idx];
                  final isSelected = _selectedGift["name"] == g["name"];
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedGift = g);
                      Navigator.pop(ctx);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF3B2E66) : const Color(0xFF262046),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFFFD700) : Colors.white12,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: AppMediaImage(
                              g["icon"],
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                              fallback: const Icon(Icons.card_giftcard, color: Colors.amber, size: 36),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            g["name"],
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "${g["coin"]} 💎",
                            style: const TextStyle(color: Colors.amber, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF0F0C20),
            Color(0xFF141935),
            Color(0xFF0D0B1C),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 4),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // PK Battle Header Tabs (Images 1, 2, 3)
            _buildPKTabsHeader(),

            // Main Tab Content
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: _selectedTab == 3 ? _buildChestsAndTasksTab() : _buildBattleSetupView(),
              ),
            ),

            // Bottom Confirm Button
            if (_selectedTab != 3) _buildBottomConfirmButton(),
          ],
        ),
      ),
    );
  }

  /// 3 Tabs Header Matching Images 1, 2, 3 with Stylish Angular Ribbon
  Widget _buildPKTabsHeader() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      height: 44,
      decoration: BoxDecoration(
        color: const Color(0xFF18182E),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          _buildTabButton(0, "Vote PK"),
          _buildTabButton(1, "Personal gift\nPK"),
          _buildTabButton(2, "Team gift pk"),
          // Extra tab for treasure/tasks
          GestureDetector(
            onTap: () => setState(() => _selectedTab = 3),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Icon(
                Icons.emoji_events,
                color: _selectedTab == 3 ? const Color(0xFFFFD700) : Colors.white38,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(int index, String title) {
    final isSelected = _selectedTab == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [
                      Color(0xFFFFB300),
                      Color(0xFF3949AB),
                      Color(0xFF1E88E5),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            borderRadius: BorderRadius.circular(8),
          ),
          alignment: Alignment.center,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.white60,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontStyle: isSelected ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ),
      ),
    );
  }

  /// Setup View for Vote PK, Personal Gift PK, and Team Gift PK (Images 1, 2, 3)
  Widget _buildBattleSetupView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Subtitle Text
        if (_selectedTab == 0)
          const Text(
            "Each person can vote once a time",
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
          )
        else if (_selectedTab == 2)
          const Text(
            "Calculated by the gifts received",
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
          ),

        const SizedBox(height: 14),

        // 10 Seats Interactive Grid (Matching Images 1, 2, 3)
        _build10SeatsGrid(),

        const SizedBox(height: 20),

        // "Select a gift" Card (For Tab 1: Personal gift PK and Tab 2: Team gift pk)
        if (_selectedTab == 1 || _selectedTab == 2) ...[
          const Text(
            "Select a gift",
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: _openGiftPicker,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1934),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C274D),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: AppMediaImage(
                          _selectedGift["icon"],
                          width: 36,
                          height: 36,
                          fit: BoxFit.cover,
                          fallback: const Icon(Icons.layers, color: Colors.purpleAccent, size: 28),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedGift["name"],
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Cost: ${_selectedGift["coin"]} Diamonds / Gift",
                          style: const TextStyle(color: Colors.white54, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],

        // Duration Selection (1, 3, 5, 10, 30 minutes)
        const Text(
          "Select duration(minutes)",
          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [1, 3, 5, 10, 30].map((d) {
            final isSelected = _selectedDuration == d;
            return GestureDetector(
              onTap: () => setState(() => _selectedDuration = d),
              child: Container(
                width: (MediaQuery.of(context).size.width - 72) / 5,
                height: 38,
                decoration: BoxDecoration(
                  gradient: isSelected
                      ? const LinearGradient(
                          colors: [Color(0xFFFFB300), Color(0xFF1E88E5)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        )
                      : null,
                  color: isSelected ? null : const Color(0xFF1E1A34),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected ? Colors.transparent : Colors.white12,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  "$d",
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.white70,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        // Jackpot Mode Toggle Switch (For Personal & Team gift PK)
        if (_selectedTab == 1 || _selectedTab == 2) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Jackpot mode",
                style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Switch(
                value: _jackpotMode,
                onChanged: (val) => setState(() => _jackpotMode = val),
                activeColor: const Color(0xFF00E5FF),
                activeTrackColor: const Color(0xFF00B0FF).withOpacity(0.4),
                inactiveThumbColor: Colors.white54,
                inactiveTrackColor: Colors.white12,
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// 10 Seats Interactive Grid (Matching Images 1, 2, 3)
  Widget _build10SeatsGrid() {
    final hostDisplayName = widget.hostName ?? "Host";
    final hostAvatar = widget.hostImage;

    return Column(
      children: [
        // Row 1: Seats 1 - 5
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(5, (idx) {
            final seatNumber = idx + 1;
            final isHostSeat = idx == 0;
            return _buildSeatItem(
              seatNumber: seatNumber,
              isHost: isHostSeat,
              name: isHostSeat ? hostDisplayName : "$seatNumber",
              image: isHostSeat ? hostAvatar : null,
            );
          }),
        ),
        const SizedBox(height: 14),
        // Row 2: Seats 6 - 10
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(5, (idx) {
            final seatNumber = idx + 6;
            return _buildSeatItem(
              seatNumber: seatNumber,
              isHost: false,
              name: "$seatNumber",
              image: null,
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSeatItem({
    required int seatNumber,
    required bool isHost,
    required String name,
    String? image,
  }) {
    return Column(
      children: [
        if (isHost)
          AvatarFrameWidget(
            imageUrl: image,
            size: 46,
            frameId: 'frame_royal_gold',
          )
        else
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFF1E1A34),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white12),
            ),
            alignment: Alignment.center,
            child: const Text(
              "Empty",
              style: TextStyle(color: Colors.white38, fontSize: 10, fontWeight: FontWeight.w500),
            ),
          ),
        const SizedBox(height: 4),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: isHost ? Colors.white : Colors.white54,
            fontSize: 11,
            fontWeight: isHost ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }

  /// Big Pill Styled "Confirm" Button (Matching Images 1, 2, 3)
  Widget _buildBottomConfirmButton() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      width: double.infinity,
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFDCDDE1)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _onConfirmPK,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
          ),
          child: const Text(
            "Confirm",
            style: TextStyle(
              color: Color(0xFF141224),
              fontWeight: FontWeight.bold,
              fontSize: 16,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }

  /// Chests & Challenges Tab (Zero Currency, Real Avatar Frames & Effects)
  Widget _buildChestsAndTasksTab() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // PK Level & Wins Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF311B92), Color(0xFF512DA8)],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: const BoxDecoration(
                  color: Colors.amber,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  "Lv.$_pkLevel",
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "PK Battles: $_pkBattles | Wins: $_pkWins",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: _targetExp > 0 ? (_pkExp / _targetExp).clamp(0.0, 1.0) : 0,
                        backgroundColor: Colors.white24,
                        valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD700)),
                        minHeight: 6,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        const Text(
          "🎁 PK Treasure Chests (Unlock Real Frames)",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),

        // 4 Chest Tiers Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: tiers.map((tier) {
            return Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1A34),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: tier.glowColor.withOpacity(0.4)),
                ),
                child: Column(
                  children: [
                    AppMediaImage(tier.assetPath, width: 36, height: 36, fit: BoxFit.cover),
                    const SizedBox(height: 4),
                    Text(
                      tier.name,
                      style: TextStyle(color: tier.glowColor, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                    Text(
                      tier.rewardName,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white70, fontSize: 8),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: 18),

        const Text(
          "🏆 Real-Time Battle Achievements",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 8),

        // Challenges List
        ..._challenges.map((c) {
          final isClaimed = _claimedChallenges.contains(c["id"]);
          final isCompleted = c["isCompleted"] == true;
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B1733),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isCompleted ? Colors.amber.withOpacity(0.5) : Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield, color: Colors.amber, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c["title"] ?? "", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                      Text(c["description"] ?? "", style: const TextStyle(color: Colors.white54, fontSize: 10)),
                      Text(
                        "🎁 Reward: ${c["rewardName"] ?? "Exclusive Avatar Frame"}",
                        style: const TextStyle(color: Color(0xFFFFD700), fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: isCompleted && !isClaimed ? () => _claimChallenge(c["id"]) : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isClaimed ? Colors.white12 : (isCompleted ? Colors.amber : Colors.white10),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  ),
                  child: Text(
                    isClaimed ? "Claimed" : (isCompleted ? "Claim" : "${c["current"]}/${c["target"]}"),
                    style: TextStyle(
                      color: isCompleted && !isClaimed ? Colors.black : Colors.white54,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }
}
