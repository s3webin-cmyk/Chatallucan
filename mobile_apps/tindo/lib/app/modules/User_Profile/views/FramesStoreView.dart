import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/SVIP_Pendant_Widget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/routes/app_pages.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../API_Services/app_url.dart';

enum ItemCategory { purchasable, roomTasks, vip, pkBattle, challenge }

class StoreFrame {
  final String id;
  final String name;
  final int price;
  final Color color;
  final ItemCategory category;
  final String requirementText;
  final String iconAsset;
  final bool isFree;
  final String currency;
  final int minLevel;
  final int vipRequirement;

  StoreFrame({
    required this.id,
    required this.name,
    required this.price,
    required this.color,
    this.category = ItemCategory.purchasable,
    this.requirementText = "",
    this.iconAsset = "",
    this.isFree = false,
    this.currency = "coin",
    this.minLevel = 1,
    this.vipRequirement = 0,
  });
}

class StoreAnimation {
  final String id;
  final String name;
  final int price;
  final Color color;
  final String icon;
  final ItemCategory category;
  final String requirementText;
  final bool isFree;
  final String currency;
  final int minLevel;
  final int vipRequirement;

  StoreAnimation({
    required this.id,
    required this.name,
    required this.price,
    required this.color,
    required this.icon,
    this.category = ItemCategory.purchasable,
    this.requirementText = "",
    this.isFree = false,
    this.currency = "coin",
    this.minLevel = 1,
    this.vipRequirement = 0,
  });
}

class FramesStoreView extends StatefulWidget {
  const FramesStoreView({Key? key}) : super(key: key);

  @override
  _FramesStoreViewState createState() => _FramesStoreViewState();
}

class _FramesStoreViewState extends State<FramesStoreView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final UserProfileController userProfileController = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);

  // Filter selection
  String selectedFrameCategory = "All";
  String selectedAnimCategory = "All";

  // Frames List (Purchasable + Achievement Rewards)
  final List<StoreFrame> frames = [
    // ── Purchasable Frames ──
    StoreFrame(id: "frame_silver", name: "Silver Glow", price: 500, color: const Color(0xFF90A4AE), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_gold", name: "Golden Crown", price: 2000, color: const Color(0xFFFFD700), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_cyber_neon", name: "Cyber Neon", price: 3000, color: const Color(0xFF00E5FF), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_galaxy_nebula", name: "Galaxy Nebula", price: 3500, color: const Color(0xFFAB47BC), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_emerald_glory", name: "Emerald Glory", price: 4000, color: const Color(0xFF00E676), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_ruby_warlord", name: "Ruby Warlord", price: 4200, color: const Color(0xFFFF1744), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_dragon_fire", name: "Dragon Fire", price: 4500, color: const Color(0xFFFF6D00), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_royal_gold", name: "Royal Gold", price: 5000, color: const Color(0xFFFFC107), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_diamond", name: "Diamond Halo", price: 10000, color: const Color(0xFF2979FF), category: ItemCategory.purchasable),
    StoreFrame(id: "frame_elite", name: "Elite SVIP", price: 50000, color: const Color(0xFFE040FB), category: ItemCategory.purchasable),

    // ── Achievement & Reward Frames ──
    StoreFrame(
      id: "frame_task_master",
      name: "Room Master",
      price: 0,
      color: const Color(0xFF00B0FF),
      category: ItemCategory.roomTasks,
      requirementText: "Complete 5 Room Tasks",
    ),
    StoreFrame(
      id: "frame_pk_champion",
      name: "PK Champion",
      price: 0,
      color: const Color(0xFFFF3D00),
      category: ItemCategory.pkBattle,
      requirementText: "Win 5 PK Battles",
    ),
    StoreFrame(
      id: "frame_vip_monarch",
      name: "VIP Monarch",
      price: 0,
      color: const Color(0xFFFFD700),
      category: ItemCategory.vip,
      requirementText: "Reach VIP Level 5",
    ),
    StoreFrame(
      id: "frame_daily_streak",
      name: "Streak Legend",
      price: 0,
      color: const Color(0xFF76FF03),
      category: ItemCategory.challenge,
      requirementText: "7-Day Check-in Streak",
    ),
    StoreFrame(
      id: "frame_superstar",
      name: "Super Star",
      price: 0,
      color: const Color(0xFFFF4081),
      category: ItemCategory.challenge,
      requirementText: "Reach User Level 20",
    ),
  ];

  // Entrance Animations List
  final List<StoreAnimation> entranceAnimations = [
    StoreAnimation(id: "anim_supercar", name: "Supercar Phantom", price: 5000, color: const Color(0xFF00E5FF), icon: "🏎️", category: ItemCategory.purchasable),
    StoreAnimation(id: "anim_carriage", name: "Royal Carriage", price: 10000, color: const Color(0xFFFFD700), icon: "👑", category: ItemCategory.purchasable),
    StoreAnimation(id: "anim_mecha_wings", name: "Mecha Wings", price: 15000, color: const Color(0xFF7C4DFF), icon: "🪽", category: ItemCategory.purchasable),
    StoreAnimation(id: "anim_phoenix", name: "Mythic Phoenix", price: 25000, color: const Color(0xFFFF6D00), icon: "🔥", category: ItemCategory.purchasable),
    StoreAnimation(id: "anim_dragon", name: "Supreme Dragon", price: 50000, color: const Color(0xFFFF1744), icon: "🐉", category: ItemCategory.purchasable),
    // Achievement Unlocked Entrance Effects
    StoreAnimation(
      id: "anim_pk_warlord",
      name: "PK Warlord Chariot",
      price: 0,
      color: const Color(0xFFFF5252),
      icon: "⚔️",
      category: ItemCategory.pkBattle,
      requirementText: "Win 15 PK Battles",
    ),
    StoreAnimation(
      id: "anim_vip_dragon",
      name: "SVIP Dragon Ride",
      price: 0,
      color: const Color(0xFFFFD700),
      icon: "✨",
      category: ItemCategory.vip,
      requirementText: "Reach VIP Level 7",
    ),
    StoreAnimation(
      id: "anim_task_legend",
      name: "Star Host Entrance",
      price: 0,
      color: const Color(0xFF00E676),
      icon: "🌟",
      category: ItemCategory.roomTasks,
      requirementText: "Complete 25 Room Tasks",
    ),
  ];

  String? selectedFrameId;
  String? previewFrameId;
  String? selectedAnimationId;
  String? selectedBubbleId;
  String? processingId;
  List<Map<String, dynamic>> storeBubbles = [
    {"id": "bubble_cyber", "name": "Cyber Neon Bubble", "price": 0, "isFree": true, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Free electric cyan & cobalt glowing chat bubble"},
    {"id": "bubble_emerald", "name": "Emerald Velvet Bubble", "price": 1200, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Rich emerald silk bubble with luminous mint border"},
    {"id": "bubble_royal_gold", "name": "Royal Gold Bubble", "price": 2500, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Ornate gold-rimmed royal palace chat bubble"},
    {"id": "bubble_amethyst", "name": "Amethyst Mist Bubble", "price": 3200, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Mystic twilight violet chat bubble with violet glow"},
    {"id": "bubble_crimson", "name": "Crimson Velvet Bubble", "price": 4000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Bold ruby flame gradient bubble"},
    {"id": "bubble_sunset", "name": "Sunset Horizon Bubble", "price": 4500, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0, "description": "Warm sunset amber to magenta chat bubble"},
    {"id": "bubble_diamond", "name": "Crystal Diamond Bubble", "price": 6000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 1, "description": "Prismatic crystal diamond gradient chat bubble"},
    {"id": "bubble_galaxy", "name": "Cosmic Nebula Bubble", "price": 8500, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 2, "description": "Deep-space nebula chat bubble with stardust rim"},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    final rawProfile = userProfileController.profileData?["userProfile"];
    final Map<String, dynamic> profile = rawProfile is Map ? Map<String, dynamic>.from(rawProfile) : {};
    selectedFrameId = (profile["currentFrame"] ?? getstorage.read("currentFrame") ?? "").toString();
    if (selectedFrameId == "") selectedFrameId = null;
    previewFrameId = selectedFrameId;
    selectedAnimationId = (profile["equippedEntryAnimation"] ?? getstorage.read("equippedEntryAnimation") ?? "").toString();
    if (selectedAnimationId == "") selectedAnimationId = null;
    selectedBubbleId = (profile["chatBubble"] ?? getstorage.read("chatBubble") ?? "").toString();
    if (selectedBubbleId == "") selectedBubbleId = null;
    if (userProfileController.profileData == null) {
      userProfileController.profileget().then((_) {
        if (!mounted) return;
        final fetched = userProfileController.profileData?["userProfile"];
        if (fetched is Map) {
          setState(() {
            selectedFrameId ??= (fetched["currentFrame"] ?? "").toString().isNotEmpty ? fetched["currentFrame"].toString() : null;
            previewFrameId ??= selectedFrameId;
            selectedAnimationId ??= (fetched["equippedEntryAnimation"] ?? "").toString().isNotEmpty ? fetched["equippedEntryAnimation"].toString() : null;
            selectedBubbleId ??= (fetched["chatBubble"] ?? "").toString().isNotEmpty ? fetched["chatBubble"].toString() : null;
          });
        }
      });
    }
    _fetchLiveStoreCatalog();
  }

  Future<void> _fetchLiveStoreCatalog() async {
    try {
      final fRes = await http.get(Uri.parse("${Constant.BASE_URL}user/frames"), headers: {"key": Constant.SECRET_KEY});
      final aRes = await http.get(Uri.parse("${Constant.BASE_URL}user/animations"), headers: {"key": Constant.SECRET_KEY});
      final bRes = await http.get(Uri.parse("${Constant.BASE_URL}user/storeBubbles"), headers: {"key": Constant.SECRET_KEY});

      if (bRes.statusCode == 200) {
        final bJson = jsonDecode(bRes.body);
        if (bJson["status"] == true && bJson["bubbles"] is List && (bJson["bubbles"] as List).isNotEmpty) {
          final parsed = (bJson["bubbles"] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          ChatBubbleStyle.registerDynamicBubbles(parsed);
          if (mounted) {
            setState(() => storeBubbles = parsed);
          }
        }
      }

      if (fRes.statusCode == 200) {
        final fJson = jsonDecode(fRes.body);
        if (fJson["status"] == true && fJson["frames"] is List && (fJson["frames"] as List).isNotEmpty) {
          final List<StoreFrame> remoteFrames = [];
          for (final item in fJson["frames"]) {
            if (item is! Map) continue;
            final id = (item["id"] ?? "").toString();
            if (id.isEmpty || id.startsWith("vip_badge_")) continue;
            final int price = int.tryParse((item["price"] ?? 0).toString()) ?? 0;
            final int minLvl = int.tryParse((item["minLevel"] ?? 1).toString()) ?? 1;
            final int vipReq = int.tryParse((item["vipRequirement"] ?? 0).toString()) ?? 0;
            final bool isFree = item["isFree"] == true || (price == 0 && minLvl <= 1 && vipReq == 0);
            final String uType = (item["unlockType"] ?? "").toString();
            final cat = uType == "vip" ? ItemCategory.vip : (uType == "event" ? ItemCategory.challenge : ItemCategory.purchasable);
            remoteFrames.add(StoreFrame(
              id: id,
              name: (item["name"] ?? id).toString(),
              price: price,
              color: const Color(0xFFFFD700),
              category: cat,
              requirementText: (item["unlockHint"] ?? "").toString(),
              isFree: isFree,
              currency: (item["currency"] ?? "coin").toString(),
              minLevel: minLvl,
              vipRequirement: vipReq,
            ));
          }
          if (remoteFrames.isNotEmpty && mounted) {
            setState(() {
              // Merge admin-configured items with achievement presets not already in DB
              final existingIds = remoteFrames.map((e) => e.id).toSet();
              final achievements = frames.where((f) => !existingIds.contains(f.id) && f.category != ItemCategory.purchasable).toList();
              frames
                ..clear()
                ..addAll(remoteFrames)
                ..addAll(achievements);
            });
          }
        }
      }

      if (aRes.statusCode == 200) {
        final aJson = jsonDecode(aRes.body);
        if (aJson["status"] == true && aJson["animations"] is List && (aJson["animations"] as List).isNotEmpty) {
          final List<StoreAnimation> remoteAnims = [];
          const icons = ["🔥", "🏎️", "⚡", "👑", "🚀"];
          int i = 0;
          for (final item in aJson["animations"]) {
            if (item is! Map) continue;
            final id = (item["id"] ?? "").toString();
            if (id.isEmpty) continue;
            final int price = int.tryParse((item["price"] ?? 0).toString()) ?? 0;
            final int minLvl = int.tryParse((item["minLevel"] ?? 1).toString()) ?? 1;
            final int vipReq = int.tryParse((item["vipRequirement"] ?? 0).toString()) ?? 0;
            final bool isFree = item["isFree"] == true || (price == 0 && minLvl <= 1 && vipReq == 0);
            final String uType = (item["unlockType"] ?? "").toString();
            final cat = uType == "vip" ? ItemCategory.vip : (uType == "event" ? ItemCategory.challenge : ItemCategory.purchasable);
            remoteAnims.add(StoreAnimation(
              id: id,
              name: (item["name"] ?? id).toString(),
              price: price,
              color: const Color(0xFF00E5FF),
              icon: icons[i % icons.length],
              category: cat,
              requirementText: (item["unlockHint"] ?? "").toString(),
              isFree: isFree,
              currency: (item["currency"] ?? "coin").toString(),
              minLevel: minLvl,
              vipRequirement: vipReq,
            ));
            i++;
          }
          if (remoteAnims.isNotEmpty && mounted) {
            setState(() {
              final existingIds = remoteAnims.map((e) => e.id).toSet();
              final extra = entranceAnimations.where((a) => !existingIds.contains(a.id) && a.category != ItemCategory.purchasable).toList();
              entranceAnimations
                ..clear()
                ..addAll(remoteAnims)
                ..addAll(extra);
            });
          }
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  bool _isItemUnlocked(StoreFrame frame, Map<String, dynamic> profile) {
    if (frame.category == ItemCategory.purchasable) {
      List owned = profile["purchasedFrames"] ?? [];
      return owned.contains(frame.id);
    }
    // Check Achievement conditions
    if (frame.category == ItemCategory.vip) {
      int vipLvl = (profile["vipLevel"] ?? userVipLevel.value).toInt();
      return vipLvl >= 5;
    }
    if (frame.category == ItemCategory.pkBattle) {
      int wins = (profile["pkWins"] ?? 0).toInt();
      return wins >= 5;
    }
    if (frame.category == ItemCategory.roomTasks) {
      return (profile["honorLevel"] ?? 1) >= 2 || (profile["consecutiveCheckIns"] ?? 0) >= 3;
    }
    if (frame.category == ItemCategory.challenge) {
      int lvl = (profile["level"] ?? userLevel.value).toInt();
      int streak = (profile["consecutiveCheckIns"] ?? 0).toInt();
      return lvl >= 20 || streak >= 7;
    }
    return false;
  }

  bool _isAnimUnlocked(StoreAnimation anim, Map<String, dynamic> profile) {
    if (anim.category == ItemCategory.purchasable) {
      List owned = profile["purchasedAnimations"] ?? [];
      return owned.contains(anim.id);
    }
    if (anim.category == ItemCategory.vip) {
      int vipLvl = (profile["vipLevel"] ?? userVipLevel.value).toInt();
      return vipLvl >= 7;
    }
    if (anim.category == ItemCategory.pkBattle) {
      int wins = (profile["pkWins"] ?? 0).toInt();
      return wins >= 15;
    }
    if (anim.category == ItemCategory.roomTasks) {
      return (profile["honorLevel"] ?? 1) >= 3;
    }
    return false;
  }

  Future<void> _buyFrame(StoreFrame frame) async {
    setState(() => processingId = frame.id);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/buyFrame"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "userId": userID,
          "frameId": frame.id,
        }),
      );

      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        Get.snackbar(
          "🎉 Frame Purchased!",
          data["message"] ?? "${frame.name} equipped!",
          backgroundColor: Colors.green.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
          snackPosition: SnackPosition.TOP,
        );
        userProfileController.profileget();
        if (mounted) {
          setState(() {
            selectedFrameId = frame.id;
            previewFrameId = frame.id;
          });
        }
      } else {
        Get.snackbar(
          "Purchase Failed",
          data["message"] ?? "Insufficient coins or requirements not met",
          backgroundColor: const Color(0xFF7C1A1A),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
          snackPosition: SnackPosition.TOP,
        );
      }
    } catch (e) {
      Get.snackbar("Connection Error", "Could not reach server.", backgroundColor: Colors.red.shade900, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => processingId = null);
    }
  }

  Future<void> _equipFrame(StoreFrame frame) async {
    setState(() => processingId = frame.id);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/setFrame"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "userId": userID,
          "frameId": frame.id,
        }),
      );

      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        Get.snackbar("Frame Equipped!", "${frame.name} is now active.", backgroundColor: Colors.blue.shade800, colorText: Colors.white);
        userProfileController.profileget();
        if (mounted) {
          setState(() {
            selectedFrameId = frame.id;
            previewFrameId = frame.id;
          });
        }
      } else {
        Get.snackbar("Error", data["message"] ?? "Could not equip frame", backgroundColor: Colors.red.shade900, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Error", "Server error", backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => processingId = null);
    }
  }

  Future<void> _buyAnimation(StoreAnimation anim) async {
    setState(() => processingId = anim.id);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/buyAnimation"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "userId": userID,
          "animationId": anim.id,
        }),
      );

      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        Get.snackbar(
          "🚀 Entrance Unlocked!",
          data["message"] ?? "${anim.name} equipped!",
          backgroundColor: Colors.green.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        userProfileController.profileget();
        if (mounted) setState(() => selectedAnimationId = anim.id);
      } else {
        Get.snackbar("Purchase Failed", data["message"] ?? "Insufficient coins", backgroundColor: const Color(0xFF7C1A1A), colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Connection Error", "Could not reach server.", backgroundColor: Colors.red.shade900, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => processingId = null);
    }
  }

  Future<void> _equipAnimation(StoreAnimation anim) async {
    setState(() => processingId = anim.id);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/setAnimation"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "userId": userID,
          "animationId": anim.id,
        }),
      );

      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        Get.snackbar("Entrance Active!", "${anim.name} will show when you enter rooms.", backgroundColor: Colors.blue.shade800, colorText: Colors.white);
        userProfileController.profileget();
        if (mounted) setState(() => selectedAnimationId = anim.id);
      }
    } catch (_) {}
    if (mounted) setState(() => processingId = null);
  }

  @override
  Widget build(BuildContext context) {
    final rawProfile = userProfileController.profileData?["userProfile"];
    final Map<String, dynamic> profile = rawProfile is Map ? Map<String, dynamic>.from(rawProfile) : {};

    return Scaffold(
      backgroundColor: const Color(0xFF0D111E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF131A2E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Dress Up & Store",
          style: TextStyle(fontFamily: 'abold', color: Colors.white, fontSize: 18),
        ),
        centerTitle: true,
        actions: [
          GestureDetector(
            onTap: () => Get.toNamed(Routes.COINS),
            child: Container(
              margin: const EdgeInsets.only(right: 14, top: 10, bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFA000), Color(0xFFFF6F00)]),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.stars_rounded, color: Colors.white, size: 16),
                  const SizedBox(width: 4),
                  Obx(() => Text(
                    "${userCoins.value}",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  )),
                  const SizedBox(width: 2),
                  const Icon(Icons.add_circle, color: Colors.white, size: 14),
                ],
              ),
            ),
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFFD700),
          indicatorWeight: 3,
          labelColor: const Color(0xFFFFD700),
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          tabs: const [
            Tab(text: "Avatar Frames"),
            Tab(text: "Entrance Effects"),
            Tab(text: "Chat Bubbles"),
          ],
        ),
      ),
      body: Column(
        children: [
          // ─── Live Interactive Preview Header ────────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF131A2E), Color(0xFF0D111E)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.08))),
            ),
            child: Column(
              children: [
                Obx(() => SVIPPendantWidget(
                  imageUrl: userProfile.value,
                  level: userLevel.value,
                  size: 90,
                  frameId: previewFrameId ?? selectedFrameId,
                )),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(color: Color(0xFFFFD700), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      previewFrameId != null
                          ? "PREVIEWING: ${frames.firstWhere((f) => f.id == previewFrameId, orElse: () => StoreFrame(id: '', name: 'Frame', price: 0, color: Colors.white)).name}"
                          : "EQUIPPED AVATAR",
                      style: const TextStyle(
                        color: Color(0xFFFFD700),
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ─── Tab Views ───────────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFramesTab(profile),
                _buildAnimationsTab(profile),
                _buildSpecialEffectsTab(profile),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 1: Avatar Frames
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildFramesTab(Map<String, dynamic> profile) {
    List<StoreFrame> filtered = frames.where((f) {
      if (selectedFrameCategory == "Purchasable") return f.category == ItemCategory.purchasable;
      if (selectedFrameCategory == "Room Tasks") return f.category == ItemCategory.roomTasks;
      if (selectedFrameCategory == "VIP") return f.category == ItemCategory.vip;
      if (selectedFrameCategory == "PK Battle") return f.category == ItemCategory.pkBattle;
      return true;
    }).toList();

    return Column(
      children: [
        // Category Filter Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              _filterChip("All", selectedFrameCategory == "All", () => setState(() => selectedFrameCategory = "All")),
              _filterChip("Purchasable", selectedFrameCategory == "Purchasable", () => setState(() => selectedFrameCategory = "Purchasable")),
              _filterChip("Room Tasks", selectedFrameCategory == "Room Tasks", () => setState(() => selectedFrameCategory = "Room Tasks")),
              _filterChip("VIP", selectedFrameCategory == "VIP", () => setState(() => selectedFrameCategory = "VIP")),
              _filterChip("PK Battle", selectedFrameCategory == "PK Battle", () => setState(() => selectedFrameCategory = "PK Battle")),
            ],
          ),
        ),

        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.72,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final frame = filtered[index];
              bool isUnlocked = _isItemUnlocked(frame, profile);
              bool isEquipped = selectedFrameId == frame.id;
              bool isPreviewing = previewFrameId == frame.id;
              bool isLoading = processingId == frame.id;

              return GestureDetector(
                onTap: () {
                  setState(() => previewFrameId = frame.id);
                },
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF161E34),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isEquipped
                          ? const Color(0xFFFFD700)
                          : isPreviewing
                              ? Colors.cyanAccent
                              : Colors.white.withOpacity(0.08),
                      width: isEquipped || isPreviewing ? 2 : 1,
                    ),
                    boxShadow: isEquipped
                        ? [BoxShadow(color: const Color(0xFFFFD700).withOpacity(0.3), blurRadius: 10)]
                        : [],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Preview Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getCategoryColor(frame.category).withOpacity(0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _getCategoryLabel(frame.category),
                              style: TextStyle(color: _getCategoryColor(frame.category), fontSize: 8, fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (isEquipped)
                            const Icon(Icons.check_circle, color: Color(0xFFFFD700), size: 16),
                        ],
                      ),

                      // Avatar mini frame preview
                      SVIPPendantWidget(
                        imageUrl: userProfile.value,
                        level: 0,
                        size: 52,
                        frameId: frame.id,
                      ),

                      // Frame Name
                      Text(
                        frame.name,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Price or Unlock Condition
                      if (frame.category == ItemCategory.purchasable)
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (frame.isFree || (frame.price == 0 && frame.minLevel <= 1 && frame.vipRequirement == 0))
                                  const Text(
                                    "FREE",
                                    style: TextStyle(color: Colors.greenAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                  )
                                else ...[
                                  Icon(
                                    frame.currency == "diamond" ? Icons.diamond : Icons.stars_rounded,
                                    color: frame.currency == "diamond" ? Colors.cyanAccent : Colors.amber,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    frame.price > 0
                                        ? "${frame.price} ${frame.currency == 'diamond' ? 'Diamonds' : 'Coins'}"
                                        : "Unlock Req",
                                    style: const TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ],
                            ),
                            if (frame.minLevel > 1 || frame.vipRequirement > 0)
                              Text(
                                [
                                  if (frame.minLevel > 1) "Lv.${frame.minLevel}+",
                                  if (frame.vipRequirement > 0) "VIP ${frame.vipRequirement}+",
                                ].join(" • "),
                                style: const TextStyle(color: Colors.cyanAccent, fontSize: 9.5, fontWeight: FontWeight.bold),
                              ),
                          ],
                        )
                      else
                        Text(
                          frame.requirementText,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isUnlocked ? Colors.greenAccent : Colors.white60,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                      // Action Button (Equip / Buy / Locked)
                      if (isLoading)
                        const SizedBox(height: 28, width: 28, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber))
                      else if (isEquipped)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA000)]),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Text("EQUIPPED", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)),
                          ),
                        )
                      else if (isUnlocked)
                        GestureDetector(
                          onTap: () => _equipFrame(frame),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFF2979FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text("EQUIP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                            ),
                          ),
                        )
                      else if (frame.category == ItemCategory.purchasable)
                        GestureDetector(
                          onTap: () => _buyFrame(frame),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)]),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Center(
                              child: Text("BUY", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.lock, color: Colors.white54, size: 12),
                                SizedBox(width: 4),
                                Text("LOCKED", style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold, fontSize: 10)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 2: Entrance Animations
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAnimationsTab(Map<String, dynamic> profile) {
    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: entranceAnimations.length,
      itemBuilder: (context, index) {
        final anim = entranceAnimations[index];
        bool isUnlocked = _isAnimUnlocked(anim, profile);
        bool isEquipped = selectedAnimationId == anim.id;
        bool isLoading = processingId == anim.id;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF161E34),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEquipped ? const Color(0xFFFFD700) : Colors.white.withOpacity(0.08),
              width: isEquipped ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: anim.color.withOpacity(0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: anim.color.withOpacity(0.4), width: 1.5),
                ),
                child: Center(child: Text(anim.icon, style: const TextStyle(fontSize: 26))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          anim.name,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: _getCategoryColor(anim.category).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            _getCategoryLabel(anim.category),
                            style: TextStyle(color: _getCategoryColor(anim.category), fontSize: 8, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (anim.category == ItemCategory.purchasable)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (anim.isFree || (anim.price == 0 && anim.minLevel <= 1 && anim.vipRequirement == 0))
                                const Text("FREE", style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold))
                              else ...[
                                Icon(
                                  anim.currency == "diamond" ? Icons.diamond : Icons.stars_rounded,
                                  color: anim.currency == "diamond" ? Colors.cyanAccent : Colors.amber,
                                  size: 14,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  anim.price > 0
                                      ? "${anim.price} ${anim.currency == 'diamond' ? 'Diamonds' : 'Coins'}"
                                      : "Unlock Requirement",
                                  style: const TextStyle(color: Colors.amber, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ],
                          ),
                          if (anim.minLevel > 1 || anim.vipRequirement > 0)
                            Text(
                              [
                                if (anim.minLevel > 1) "Min Lv.${anim.minLevel}",
                                if (anim.vipRequirement > 0) "VIP ${anim.vipRequirement}+",
                              ].join(" • "),
                              style: const TextStyle(color: Colors.cyanAccent, fontSize: 10.5, fontWeight: FontWeight.bold),
                            ),
                        ],
                      )
                    else
                      Text(
                        anim.requirementText,
                        style: TextStyle(color: isUnlocked ? Colors.greenAccent : Colors.white60, fontSize: 11),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (isLoading)
                const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber))
              else if (isEquipped)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA000)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text("EQUIPPED", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 11)),
                )
              else if (isUnlocked)
                ElevatedButton(
                  onPressed: () => _equipAnimation(anim),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  child: const Text("EQUIP", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                )
              else if (anim.category == ItemCategory.purchasable)
                ElevatedButton(
                  onPressed: () => _buyAnimation(anim),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B3AF5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  child: const Text("BUY", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.lock, color: Colors.white54, size: 12),
                      SizedBox(width: 4),
                      Text("LOCKED", style: TextStyle(color: Colors.white54, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _buyBubble(Map<String, dynamic> bubble) async {
    final bId = (bubble["id"] ?? "").toString();
    setState(() => processingId = bId);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/buyBubble"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({"userId": userID, "bubbleId": bId}),
      );
      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        getstorage.write("chatBubble", bId);
        if (userProfileController.profileData["userProfile"] != null) {
          userProfileController.profileData["userProfile"]["chatBubble"] = bId;
        }
        userProfileController.profileget();
        if (mounted) setState(() => selectedBubbleId = bId);
        Get.snackbar("Chat Bubble Equipped!", data["message"] ?? "${bubble["name"]} active in all chats!", backgroundColor: Colors.green.shade700, colorText: Colors.white);
      } else {
        Get.snackbar("Purchase Failed", data["message"] ?? "Insufficient coins or requirement not met", backgroundColor: const Color(0xFF7C1A1A), colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Error", "Could not connect to server", backgroundColor: Colors.red.shade900, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => processingId = null);
    }
  }

  Future<void> _equipBubble(String bubbleId, String name) async {
    setState(() => processingId = bubbleId);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/setBubble"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({"userId": userID, "bubbleId": bubbleId}),
      );
      final data = jsonDecode(response.body);
      if (data["status"] == true) {
        getstorage.write("chatBubble", bubbleId);
        if (userProfileController.profileData["userProfile"] != null) {
          userProfileController.profileData["userProfile"]["chatBubble"] = bubbleId;
        }
        userProfileController.profileget();
        if (mounted) setState(() => selectedBubbleId = bubbleId.isEmpty ? null : bubbleId);
        Get.snackbar("Chat Bubble Updated!", "$name is now applied to your live & DM chats!", backgroundColor: Colors.blue.shade800, colorText: Colors.white);
      } else {
        Get.snackbar("Error", data["message"] ?? "Could not equip chat bubble", backgroundColor: Colors.red.shade900, colorText: Colors.white);
      }
    } catch (_) {
      Get.snackbar("Error", "Server error", backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => processingId = null);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Tab 3: Chat Bubbles (Store + VIP)
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildSpecialEffectsTab(Map<String, dynamic> profile) {
    final List<String> ownedBubbles = List<String>.from(profile["purchasedChatBubbles"] ?? []);
    final bool isAdminUser = isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
    final int myVip = (profile["vipLevel"] ?? userVipLevel.value).toInt();

    return ListView.builder(
      padding: const EdgeInsets.all(14),
      itemCount: storeBubbles.length,
      itemBuilder: (context, index) {
        final item = storeBubbles[index];
        final String bId = (item["id"] ?? "").toString();
        final String name = (item["name"] ?? bId).toString();
        final String desc = (item["description"] ?? "").toString();
        final int price = int.tryParse((item["price"] ?? 0).toString()) ?? 0;
        final int vipReq = int.tryParse((item["vipRequirement"] ?? 0).toString()) ?? 0;
        final bool isFree = item["isFree"] == true || (price == 0 && vipReq == 0);
        final bool isOwned = ownedBubbles.contains(bId) || isAdminUser;
        final bool isEquipped = selectedBubbleId == bId;
        final spec = ChatBubbleStyle.resolve(bId);

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF161E34),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEquipped ? const Color(0xFFFFD700) : Colors.white.withOpacity(0.1),
              width: isEquipped ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: ChatBubbleStyle.roomDecoration(bId),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (spec != null && spec.badge.isNotEmpty)
                            Text("${spec.badge} ", style: const TextStyle(fontSize: 12)),
                          Flexible(
                            child: Text(
                              "${userName.isNotEmpty ? userName : 'User'}: Hello!",
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: spec?.textColor ?? Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(desc, style: const TextStyle(color: Colors.white60, fontSize: 10)),
                    if (vipReq > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        myVip >= vipReq ? "VIP $vipReq Unlocked" : "Requires VIP $vipReq",
                        style: TextStyle(
                          color: myVip >= vipReq ? Colors.greenAccent : Colors.amberAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: processingId == bId
                    ? null
                    : () {
                        if (isEquipped) {
                          _equipBubble("", "Default Bubble");
                        } else if (isOwned || isFree) {
                          _equipBubble(bId, name);
                        } else {
                          _buyBubble(item);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: isEquipped
                      ? Colors.green
                      : (isOwned || isFree ? const Color(0xFF2962FF) : const Color(0xFFFFD700)),
                  foregroundColor: (isOwned || isFree || isEquipped) ? Colors.white : Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                child: processingId == bId
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(
                        isEquipped
                            ? "Equipped"
                            : (isOwned ? "Equip" : (isFree ? "Free" : "$price 🪙")),
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _filterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFD700) : const Color(0xFF161E34),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: isSelected ? const Color(0xFFFFD700) : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.black : Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Color _getCategoryColor(ItemCategory category) {
    switch (category) {
      case ItemCategory.purchasable: return Colors.amber;
      case ItemCategory.roomTasks: return Colors.cyanAccent;
      case ItemCategory.vip: return const Color(0xFFFFD700);
      case ItemCategory.pkBattle: return Colors.deepOrangeAccent;
      case ItemCategory.challenge: return Colors.purpleAccent;
    }
  }

  String _getCategoryLabel(ItemCategory category) {
    switch (category) {
      case ItemCategory.purchasable: return "STORE";
      case ItemCategory.roomTasks: return "ROOM TASKS";
      case ItemCategory.vip: return "VIP";
      case ItemCategory.pkBattle: return "PK BATTLE";
      case ItemCategory.challenge: return "CHALLENGE";
    }
  }
}
