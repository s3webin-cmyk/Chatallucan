import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/Avatar3DDressupWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'DressupStoreBottomSheet.dart';

class BackpackView extends StatefulWidget {
  final String? initialFrame;
  final String? userImage;
  final Function(String frameId)? onFrameEquipped;
  final int initialTab;

  const BackpackView({
    Key? key,
    this.initialFrame,
    this.userImage,
    this.onFrameEquipped,
    this.initialTab = 0,
  }) : super(key: key);

  @override
  State<BackpackView> createState() => _BackpackViewState();
}

class _BackpackViewState extends State<BackpackView> {
  String _selectedFrameId = 'frame_royal_gold';
  String _selectedBubbleId = '';
  String _selectedAnimId = '';
  String _currentDressup = 'casual_tank';
  int _activeBackpackTab = 0; // 0 = Frames, 1 = Chat Bubbles, 2 = Entrance Effects, 3 = Dress Up
  String _resolvedImage = '';
  bool _isLoading = false;
  bool _showOwnedOnly = false;
  List<String> _unlockedFrames = [];
  List<String> _unlockedBubbles = ['bubble_cyber'];
  List<String> _unlockedAnimations = [];
  List<String> _unlockedDressups = ['casual_tank'];
  List<dynamic> _dressupCatalog = [];
  List<Map<String, dynamic>> _storeAnimations = [
    {"id": "anim_golden_phoenix", "name": "Golden Phoenix Entrance", "description": "Majestic golden fire phoenix soaring through the live room", "price": 0, "isFree": true, "currency": "coin", "minLevel": 1, "vipRequirement": 0},
    {"id": "anim_cyber_supercar", "name": "Cyber Neon Supercar", "description": "High-speed neon supercar driving into chat with tire smoke", "price": 5000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0},
    {"id": "anim_dragon_storm", "name": "Thunder Dragon Storm", "description": "Lightning tempest with mythical dragon roaring entrance", "price": 15000, "isFree": false, "currency": "coin", "minLevel": 3, "vipRequirement": 0},
    {"id": "anim_royal_carriage", "name": "Diamond Royal Carriage", "description": "Enchanted diamond royal carriage with fireworks", "price": 10000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 1},
    {"id": "anim_galaxy_spaceship", "name": "Galactic Cruiser Mothership", "description": "Cosmic hyperspace warp-jump entrance effect", "price": 25000, "isFree": false, "currency": "coin", "minLevel": 5, "vipRequirement": 2},
  ];
  List<Map<String, dynamic>> _storeBubbles = [
    {"id": "bubble_cyber", "name": "Cyber Neon Bubble", "price": 0, "isFree": true, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_emerald", "name": "Emerald Velvet Bubble", "price": 1200, "isFree": false, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_royal_gold", "name": "Royal Gold Bubble", "price": 2500, "isFree": false, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_amethyst", "name": "Amethyst Mist Bubble", "price": 3200, "isFree": false, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_crimson", "name": "Crimson Velvet Bubble", "price": 4000, "isFree": false, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_sunset", "name": "Sunset Horizon Bubble", "price": 4500, "isFree": false, "currency": "coin", "vipRequirement": 0},
    {"id": "bubble_diamond", "name": "Crystal Diamond Bubble", "price": 6000, "isFree": false, "currency": "coin", "vipRequirement": 1},
    {"id": "bubble_galaxy", "name": "Cosmic Nebula Bubble", "price": 8500, "isFree": false, "currency": "coin", "vipRequirement": 2},
  ];

  @override
  void initState() {
    super.initState();
    _activeBackpackTab = widget.initialTab;
    _selectedFrameId = (widget.initialFrame != null && widget.initialFrame!.isNotEmpty)
        ? widget.initialFrame!
        : (getstorage.read("currentFrame")?.toString() ?? '');
    _selectedBubbleId = (getstorage.read("chatBubble") ?? "").toString();
    _selectedAnimId = (getstorage.read("equippedEntryAnimation") ?? "").toString();
    _resolvedImage = widget.userImage ?? userProfile.value;
    _seedLocalVipFrames();
    _fetchUserFrames();
  }

  void _seedLocalVipFrames() {
    int vipLvl = userVipLevel.value;
    for (int i = 1; i <= vipLvl; i++) {
      if (!_unlockedFrames.contains('vip_badge_$i')) {
        _unlockedFrames.add('vip_badge_$i');
      }
      if (!_unlockedBubbles.contains('vip_bubble_$i')) {
        _unlockedBubbles.add('vip_bubble_$i');
      }
    }
    if (isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))) {
      for (int i = 1; i <= 16; i++) {
        if (!_unlockedFrames.contains('vip_badge_$i')) {
          _unlockedFrames.add('vip_badge_$i');
        }
        if (!_unlockedBubbles.contains('vip_bubble_$i')) {
          _unlockedBubbles.add('vip_bubble_$i');
        }
      }
    }
  }

  Future<void> _fetchUserFrames() async {
    await RemoteAssetService.instance.syncManifest();
    try {
      final bRes = await http.get(Uri.parse("${Constant.BASE_URL}user/storeBubbles"), headers: AuthHeaders.headers());
      if (bRes.statusCode == 200) {
        final bJson = jsonDecode(bRes.body);
        if (bJson["status"] == true && bJson["bubbles"] is List && (bJson["bubbles"] as List).isNotEmpty) {
          final parsed = (bJson["bubbles"] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          ChatBubbleStyle.registerDynamicBubbles(parsed);
          if (mounted) setState(() => _storeBubbles = parsed);
        }
      }
    } catch (_) {}
    try {
      final aRes = await http.get(Uri.parse("${Constant.BASE_URL}user/animations"), headers: AuthHeaders.headers());
      if (aRes.statusCode == 200) {
        final aJson = jsonDecode(aRes.body);
        if (aJson["status"] == true && aJson["animations"] is List && (aJson["animations"] as List).isNotEmpty) {
          final parsed = (aJson["animations"] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          if (mounted) setState(() => _storeAnimations = parsed);
        }
      }
    } catch (_) {}
    if (userID.isEmpty) return;
    try {
      final dRes = await http.get(Uri.parse("${Constant.BASE_URL}user/dressups?userId=$userID"), headers: AuthHeaders.headers());
      if (dRes.statusCode == 200) {
        final dJson = jsonDecode(dRes.body);
        if (dJson["status"] == true && mounted) {
          setState(() {
            _dressupCatalog = dJson["catalog"] ?? [];
            _unlockedDressups = List<String>.from(dJson["unlockedDressups"] ?? ["casual_tank"]);
            _currentDressup = (dJson["currentDressup"] ?? "casual_tank").toString();
          });
        }
      }
    } catch (_) {}
    try {
      final profileUri = Uri.parse("${Constant.BASE_URL}${Constant.userProfileUrl}").replace(
        queryParameters: {"loginUserId": userID, "profileUserId": userID},
      );
      final res = await http.get(
        profileUri,
        headers: AuthHeaders.headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final u = data["userProfile"] ?? data["user"];
        if (data["status"] == true && u is Map) {
          if (!mounted) return;
          setState(() {
            _unlockedFrames = List<String>.from(u["purchasedFrames"] ?? []);
            _unlockedBubbles = List<String>.from(u["purchasedChatBubbles"] ?? []);
            _unlockedAnimations = List<String>.from(u["purchasedAnimations"] ?? []);
            if (u["unlockedDressups"] is List) {
              _unlockedDressups = List<String>.from(u["unlockedDressups"]);
            }
            if (!_unlockedBubbles.contains('bubble_cyber')) {
              _unlockedBubbles.add('bubble_cyber');
            }
            _seedLocalVipFrames();
            if (u["currentFrame"] != null && u["currentFrame"].toString().isNotEmpty) {
              _selectedFrameId = u["currentFrame"].toString();
            }
            if (u["chatBubble"] != null) {
              _selectedBubbleId = u["chatBubble"].toString();
              getstorage.write("chatBubble", _selectedBubbleId);
            }
            if (u["equippedEntryAnimation"] != null && u["equippedEntryAnimation"].toString().isNotEmpty) {
              _selectedAnimId = u["equippedEntryAnimation"].toString();
              getstorage.write("equippedEntryAnimation", _selectedAnimId);
            }
            if (u["currentDressup"] != null && u["currentDressup"].toString().isNotEmpty) {
              _currentDressup = u["currentDressup"].toString();
            }
            if ((_resolvedImage.isEmpty) && u["profileImage"] != null) {
              _resolvedImage = u["profileImage"].toString();
            }
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching backpack frames: $e");
    }
  }

  void _refreshProfileController() {
    if (Get.isRegistered<UserProfileController>()) {
      Get.find<UserProfileController>().profileget();
    }
  }

  Future<void> _buyAndEquipFrame(AvatarFrameItem item) async {
    final bool isFreeItem = item.isFree || (item.price <= 0 && item.minLevel <= 1 && item.vipRequirement <= 0);
    final String costLabel = isFreeItem
        ? "FREE"
        : "${item.price} ${item.currency == 'diamond' ? 'Diamonds' : 'Coins'}";
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B2E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Unlock ${item.name}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.description, style: const TextStyle(color: Colors.white70, fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  isFreeItem ? Icons.card_giftcard : (item.currency == 'diamond' ? Icons.diamond : Icons.monetization_on),
                  color: isFreeItem ? Colors.greenAccent : Colors.amber,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  costLabel,
                  style: TextStyle(
                    color: isFreeItem ? Colors.greenAccent : Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
            if (item.minLevel > 1) ...[
              const SizedBox(height: 4),
              Text("Min User Level: Lv. ${item.minLevel}", style: const TextStyle(color: Colors.cyanAccent, fontSize: 12)),
            ],
            if (item.vipRequirement > 0) ...[
              const SizedBox(height: 4),
              Text("Min VIP Level: VIP ${item.vipRequirement}", style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
            ],
            const SizedBox(height: 6),
            Text("Unlock condition: ${item.unlockHint}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: isFreeItem ? Colors.greenAccent : const Color(0xFFFFD700)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isFreeItem ? "Claim & Equip" : "Buy & Equip", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/buyFrame"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "frameId": item.id}),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        Fluttertoast.showToast(msg: "🎉 Frame unlocked and equipped!");
        getstorage.write("currentFrame", item.id);
        widget.onFrameEquipped?.call(item.id);
        _refreshProfileController();
        if (mounted) {
          setState(() {
            if (!_unlockedFrames.contains(item.id)) {
              _unlockedFrames.add(item.id);
            }
            _selectedFrameId = item.id;
          });
        }
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Insufficient coins or purchase failed");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error purchasing frame: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _equipFrame(String frameId) async {
    setState(() => _isLoading = true);
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/setFrame"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "frameId": frameId}),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        Fluttertoast.showToast(msg: "✨ Avatar Frame equipped successfully!");
        getstorage.write("currentFrame", frameId);
        widget.onFrameEquipped?.call(frameId);
        _refreshProfileController();
        if (mounted) setState(() => _selectedFrameId = frameId);
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Failed to equip frame");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error equipping frame: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allFrames = AvatarFrameRegistry.getAllFrames()
        .where((f) => f.inBackpack || _unlockedFrames.contains(f.id))
        .toList();
    final visibleFrames = _showOwnedOnly
        ? allFrames.where((f) => _unlockedFrames.contains(f.id)).toList()
        : allFrames;
    final equippedFrame = AvatarFrameRegistry.getFrame(_selectedFrameId);

    return Scaffold(
      backgroundColor: const Color(0xFF141224),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141224),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "My Backpack",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFD700)),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Live Preview & Inventory Summary
          Container(
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.fromLTRB(14, 8, 14, 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2A2050).withOpacity(0.8),
                  const Color(0xFF1A1535).withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ThemeColor.pink.withOpacity(0.35)),
            ),
            child: Row(
              children: [
                AvatarFrameWidget(
                  imageUrl: _resolvedImage,
                  size: 58,
                  frameId: _selectedFrameId,
                  showLiveBadge: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        equippedFrame?.name ?? "Avatar Frame",
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        equippedFrame?.description ?? "Select an avatar frame to equip across rooms & profile",
                        style: TextStyle(color: ThemeColor.white.withOpacity(0.65), fontSize: 11),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _activeBackpackTab == 2
                            ? "Entrance Effects: ${_storeAnimations.length}  •  Owned: ${_unlockedAnimations.length}"
                            : _activeBackpackTab == 3
                                ? "Dress Up Outfits: ${_dressupCatalog.length}  •  Owned: ${_unlockedDressups.length}"
                                : "Avatar Frames: ${allFrames.length}  •  Owned: ${_unlockedFrames.length}",
                        style: const TextStyle(color: Color(0xFFFFD700), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Filter Chips (Frames / Chat Bubbles / Entrance Effects / Dress Up + All / Owned)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ChoiceChip(
                    label: const Text("👑 Frames", style: TextStyle(fontSize: 12)),
                    selected: _activeBackpackTab == 0,
                    selectedColor: const Color(0xFF7B3AF5),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _activeBackpackTab = 0),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text("💬 Bubbles", style: TextStyle(fontSize: 12)),
                    selected: _activeBackpackTab == 1,
                    selectedColor: const Color(0xFF7B3AF5),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _activeBackpackTab = 1),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text("✨ Entrance", style: TextStyle(fontSize: 12)),
                    selected: _activeBackpackTab == 2,
                    selectedColor: const Color(0xFF7B3AF5),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _activeBackpackTab = 2),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text("👗 Dress Up", style: TextStyle(fontSize: 12)),
                    selected: _activeBackpackTab == 3,
                    selectedColor: const Color(0xFF7B3AF5),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _activeBackpackTab = 3),
                  ),
                  const SizedBox(width: 12),
                  ChoiceChip(
                    label: const Text("All", style: TextStyle(fontSize: 12)),
                    selected: !_showOwnedOnly,
                    selectedColor: const Color(0xFFFFD700),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: TextStyle(color: !_showOwnedOnly ? Colors.black : Colors.white70, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _showOwnedOnly = false),
                  ),
                  const SizedBox(width: 6),
                  ChoiceChip(
                    label: const Text("Owned", style: TextStyle(fontSize: 12)),
                    selected: _showOwnedOnly,
                    selectedColor: const Color(0xFFFFD700),
                    backgroundColor: const Color(0xFF1E1A34),
                    labelStyle: TextStyle(color: _showOwnedOnly ? Colors.black : Colors.white70, fontWeight: FontWeight.bold),
                    onSelected: (_) => setState(() => _showOwnedOnly = true),
                  ),
                ],
              ),
            ),
          ),

          const Divider(height: 1, color: Colors.white12),

          // Inventory Grid / Chat Bubbles / Entrance Effects / Dress Up
          Expanded(
            child: _activeBackpackTab == 1
                ? _buildBubblesGrid()
                : _activeBackpackTab == 2
                    ? _buildEntranceEffectsList()
                    : _activeBackpackTab == 3
                        ? _buildDressupGrid()
                        : visibleFrames.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.work_off, color: ThemeColor.white.withOpacity(0.2), size: 72),
                        const SizedBox(height: 12),
                        Text(
                          "No owned frames yet",
                          style: TextStyle(color: ThemeColor.white.withOpacity(0.6), fontSize: 16),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(14),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      childAspectRatio: 0.82,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: visibleFrames.length,
                    itemBuilder: (ctx, i) {
                      final item = visibleFrames[i];
                      final isSelected = _selectedFrameId == item.id;
                      final isUnlocked = _unlockedFrames.contains(item.id);

                      return GestureDetector(
                        onTap: () {
                          if (isUnlocked) {
                            setState(() => _selectedFrameId = item.id);
                            _equipFrame(item.id);
                          } else {
                            _buyAndEquipFrame(item);
                          }
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF382D60) : const Color(0xFF1E1A34),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFFFD700)
                                  : (isUnlocked ? Colors.white24 : Colors.white12),
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AvatarFrameWidget(
                                imageUrl: _resolvedImage,
                                size: 42,
                                frameId: item.id,
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(
                                  item.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected ? const Color(0xFFFFD700) : Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? Colors.green.withOpacity(0.3)
                                      : (isUnlocked
                                          ? Colors.blue.withOpacity(0.2)
                                          : (item.isFree || item.price <= 0)
                                              ? Colors.green.withOpacity(0.2)
                                              : Colors.amber.withOpacity(0.15)),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isSelected
                                      ? "Equipped"
                                      : (isUnlocked
                                          ? "Owned"
                                          : (item.isFree || (item.price <= 0 && item.minLevel <= 1 && item.vipRequirement <= 0))
                                              ? "FREE"
                                              : item.minLevel > 1
                                                  ? "🔒 Lv.${item.minLevel}"
                                                  : item.vipRequirement > 0
                                                      ? "👑 VIP ${item.vipRequirement}"
                                                      : "🔒 ${item.price} ${item.currency == 'diamond' ? '💎' : '🪙'}"),
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.greenAccent
                                        : (isUnlocked
                                            ? Colors.blueAccent
                                            : (item.isFree ? Colors.greenAccent : Colors.amberAccent)),
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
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
      ),
    );
  }

  Future<void> _equipOrBuyBubble(Map<String, dynamic> bubble, bool isUnlocked, bool isSelected) async {
    final bId = (bubble["id"] ?? "").toString();
    setState(() => _isLoading = true);
    try {
      final endpoint = isSelected
          ? "user/setBubble"
          : (isUnlocked || bubble["isFree"] == true ? "user/setBubble" : "user/buyBubble");
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}$endpoint"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({"userId": userID, "bubbleId": isSelected ? "" : bId}),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        final newId = isSelected ? "" : bId;
        getstorage.write("chatBubble", newId);
        if (!_unlockedBubbles.contains(bId) && !isSelected) {
          _unlockedBubbles.add(bId);
        }
        if (mounted) setState(() => _selectedBubbleId = newId);
        _refreshProfileController();
        Fluttertoast.showToast(msg: isSelected ? "Chat bubble reset to default" : "✨ ${bubble["name"]} equipped for chats!");
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Action failed");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Bubble error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildBubblesGrid() {
    final List<Map<String, dynamic>> allBubbles = [
      ..._storeBubbles,
      for (int i = 1; i <= 16; i++)
        if (_unlockedBubbles.contains("vip_bubble_$i") || userVipLevel.value >= i || isAppAdmin.value)
          {
            "id": "vip_bubble_$i",
            "name": "VIP $i Bubble",
            "price": 0,
            "isFree": true,
            "vipRequirement": i,
          },
    ];
    final visible = _showOwnedOnly
        ? allBubbles.where((b) => _unlockedBubbles.contains((b["id"] ?? "").toString())).toList()
        : allBubbles;

    if (visible.isEmpty) {
      return Center(
        child: Text(
          "No owned chat bubbles yet",
          style: TextStyle(color: ThemeColor.white.withOpacity(0.6), fontSize: 15),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: visible.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final b = visible[i];
        final bId = (b["id"] ?? "").toString();
        final isSelected = _selectedBubbleId == bId;
        final isUnlocked = _unlockedBubbles.contains(bId) || isAppAdmin.value;
        final price = int.tryParse((b["price"] ?? 0).toString()) ?? 0;
        final isFree = b["isFree"] == true || price == 0;
        final spec = ChatBubbleStyle.resolve(bId);

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF382D60) : const Color(0xFF1E1A34),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFFFFD700) : Colors.white12,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: ChatBubbleStyle.roomDecoration(bId),
                      child: Text(
                        "${spec?.badge ?? '💬'} ${b["name"]}",
                        style: TextStyle(
                          color: spec?.textColor ?? Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSelected
                          ? "Active in Live Rooms & DM Chats"
                          : (isUnlocked ? "Unlocked in Backpack" : (isFree ? "Free Unlock" : "$price Coins")),
                      style: const TextStyle(color: Colors.white60, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => _equipOrBuyBubble(b, isUnlocked, isSelected),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSelected
                      ? Colors.green
                      : (isUnlocked || isFree ? const Color(0xFF2962FF) : const Color(0xFFFFD700)),
                  foregroundColor: (isUnlocked || isFree || isSelected) ? Colors.white : Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  isSelected ? "Equipped" : (isUnlocked ? "Equip" : (isFree ? "Free" : "Buy $price")),
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _equipOrBuyAnimation(Map<String, dynamic> anim) async {
    final String animId = (anim["id"] ?? "").toString();
    final bool isOwned = _unlockedAnimations.contains(animId);
    final int price = int.tryParse((anim["price"] ?? 0).toString()) ?? 0;
    final int minLvl = int.tryParse((anim["minLevel"] ?? 1).toString()) ?? 1;
    final int vipReq = int.tryParse((anim["vipRequirement"] ?? 0).toString()) ?? 0;
    final bool isFree = anim["isFree"] == true || (price == 0 && minLvl <= 1 && vipReq == 0);

    setState(() => _isLoading = true);
    try {
      final endpoint = (isOwned || isFree) ? "user/setAnimation" : "user/buyAnimation";
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}$endpoint"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "animationId": animId}),
      );
      final data = jsonDecode(res.body);
      if (!mounted) return;
      if (data["status"] == true) {
        getstorage.write("equippedEntryAnimation", animId);
        _refreshProfileController();
        Fluttertoast.showToast(msg: data["message"] ?? "✨ Entrance Effect equipped!");
        setState(() {
          _selectedAnimId = animId;
          if (!_unlockedAnimations.contains(animId)) _unlockedAnimations.add(animId);
        });
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Requirements not met");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating entrance effect: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  IconData _iconForAnim(String id) {
    if (id.contains("car")) return Icons.directions_car;
    if (id.contains("dragon") || id.contains("thunder")) return Icons.flash_on;
    if (id.contains("carriage") || id.contains("royal")) return Icons.star;
    if (id.contains("space") || id.contains("galaxy") || id.contains("rocket")) return Icons.rocket_launch;
    return Icons.local_fire_department;
  }

  Widget _buildEntranceEffectsList() {
    const palette = [Colors.amber, Colors.cyanAccent, Colors.deepOrangeAccent, Colors.purpleAccent, Colors.blueAccent];
    final visible = _showOwnedOnly
        ? _storeAnimations.where((a) => _unlockedAnimations.contains((a["id"] ?? "").toString())).toList()
        : _storeAnimations;

    if (visible.isEmpty) {
      return Center(
        child: Text(
          "No owned entrance effects yet",
          style: TextStyle(color: ThemeColor.white.withOpacity(0.6), fontSize: 15),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: visible.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final anim = visible[i];
        final id = (anim["id"] ?? "").toString();
        final name = (anim["name"] ?? "Entrance Effect").toString();
        final desc = (anim["description"] ?? "").toString();
        final int price = int.tryParse((anim["price"] ?? 0).toString()) ?? 0;
        final int minLvl = int.tryParse((anim["minLevel"] ?? 1).toString()) ?? 1;
        final int vipReq = int.tryParse((anim["vipRequirement"] ?? 0).toString()) ?? 0;
        final bool isFree = anim["isFree"] == true || (price == 0 && minLvl <= 1 && vipReq == 0);
        final String currency = (anim["currency"] ?? "coin").toString();
        final bool isSelected = _selectedAnimId == id;
        final bool isOwned = _unlockedAnimations.contains(id);
        final Color color = palette[i % palette.length];

        String reqText = isFree ? "FREE" : (price > 0 ? "$price ${currency == 'diamond' ? '💎' : 'Coins'}" : "");
        if (minLvl > 1) reqText = reqText.isEmpty ? "Lv.$minLvl+" : "$reqText • Lv.$minLvl+";
        if (vipReq > 0) reqText = reqText.isEmpty ? "VIP $vipReq+" : "$reqText • VIP $vipReq+";

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF382D60) : const Color(0xFF1E1A34),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? color : Colors.white12,
              width: isSelected ? 1.8 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(_iconForAnim(id), color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        color: isSelected ? color : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13.5,
                      ),
                    ),
                    if (desc.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(desc, style: const TextStyle(color: Colors.white60, fontSize: 11)),
                    ],
                    if (reqText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        reqText,
                        style: TextStyle(
                          color: isFree ? Colors.greenAccent : Colors.amberAccent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _equipOrBuyAnimation(anim),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isSelected
                      ? Colors.green
                      : (isOwned || isFree ? color.withOpacity(0.85) : const Color(0xFF7B3AF5)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(
                  isSelected ? "Active" : (isOwned ? "Equip" : (isFree ? "Free" : "Buy")),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _equipOrBuyDressup(Map<String, dynamic> item, {bool claimFree = false}) async {
    final String itemId = (item['id'] ?? '').toString();
    final bool isOwned = _unlockedDressups.contains(itemId);
    final String endpoint = claimFree
        ? "user/claimDressup"
        : (isOwned ? "user/equipDressup" : "user/buyDressup");

    setState(() => _isLoading = true);
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}$endpoint"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userID, "dressupId": itemId}),
      );
      final data = jsonDecode(res.body);
      if (!mounted) return;
      if (data['status'] == true) {
        setState(() {
          if (!_unlockedDressups.contains(itemId)) _unlockedDressups.add(itemId);
          _currentDressup = itemId;
        });
        _refreshProfileController();
        Fluttertoast.showToast(msg: data['message'] ?? "Avatar outfit equipped!");
      } else {
        Fluttertoast.showToast(msg: data['message'] ?? "Action failed");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating outfit: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildDressupGrid() {
    final filtered = _showOwnedOnly
        ? _dressupCatalog.where((item) => _unlockedDressups.contains((item['id'] ?? '').toString())).toList()
        : _dressupCatalog;

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.checkroom_rounded, color: ThemeColor.white.withOpacity(0.25), size: 64),
              const SizedBox(height: 12),
              Text(
                _showOwnedOnly ? "No owned outfits yet" : "Open Wardrobe Store to browse outfits",
                textAlign: TextAlign.center,
                style: TextStyle(color: ThemeColor.white.withOpacity(0.7), fontSize: 14),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                onPressed: () {
                  DressupStoreBottomSheet.show(
                    context,
                    onEquipped: () {
                      _fetchUserFrames();
                      _refreshProfileController();
                    },
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B3AF5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.storefront, color: Colors.white, size: 18),
                label: const Text("Open Wardrobe Store", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 215,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: filtered.length,
            itemBuilder: (context, index) {
              final item = Map<String, dynamic>.from(filtered[index] as Map);
              final id = (item['id'] ?? '').toString();
              final isCurrent = _currentDressup == id;
              final isOwned = _unlockedDressups.contains(id);
              final bool isEligible = item['isClaimEligible'] == true;
              final String imgSrc = (userGender.toLowerCase().trim() == "female" &&
                      (item['femaleImageUrl'] ?? '').toString().trim().isNotEmpty)
                  ? item['femaleImageUrl'].toString()
                  : ((item['imageUrl'] ?? '').toString().trim().isNotEmpty
                      ? item['imageUrl'].toString()
                      : Avatar3DDressupWidget.resolveSourceForOutfit(id, userGender));

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: isCurrent ? const Color(0xFF382D60) : const Color(0xFF1E1A34),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isCurrent ? Colors.greenAccent : Colors.white12,
                    width: isCurrent ? 1.8 : 1.0,
                  ),
                ),
                child: Column(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: AppMediaImage(imgSrc, fit: BoxFit.contain),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      (item['name'] ?? 'Outfit').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.greenAccent.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          "EQUIPPED",
                          style: TextStyle(color: Colors.greenAccent, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      )
                    else if (isOwned)
                      ElevatedButton(
                        onPressed: () => _equipOrBuyDressup(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7C4DFF),
                          minimumSize: const Size(64, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text("Equip", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      )
                    else if (isEligible)
                      ElevatedButton(
                        onPressed: () => _equipOrBuyDressup(item, claimFree: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00C853),
                          minimumSize: const Size(64, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text("🎁 Claim Free", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      )
                    else
                      ElevatedButton(
                        onPressed: () => _equipOrBuyDressup(item),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber[800],
                          minimumSize: const Size(64, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          (item['price'] ?? 0) == 0 ? "Free Event" : "Buy ${item['price']} 🪙",
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
