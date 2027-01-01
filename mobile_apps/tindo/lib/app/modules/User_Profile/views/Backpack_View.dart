import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';

class BackpackView extends StatefulWidget {
  final String? initialFrame;
  final String? userImage;
  final Function(String frameId)? onFrameEquipped;

  const BackpackView({
    Key? key,
    this.initialFrame,
    this.userImage,
    this.onFrameEquipped,
  }) : super(key: key);

  @override
  State<BackpackView> createState() => _BackpackViewState();
}

class _BackpackViewState extends State<BackpackView> {
  String _selectedFrameId = 'frame_royal_gold';
  String _selectedBubbleId = '';
  int _activeBackpackTab = 0; // 0 = Frames, 1 = Chat Bubbles
  String _resolvedImage = '';
  bool _isLoading = false;
  bool _showOwnedOnly = false;
  List<String> _unlockedFrames = ['frame_silver'];
  List<String> _unlockedBubbles = ['bubble_cyber'];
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
    _selectedFrameId = (widget.initialFrame != null && widget.initialFrame!.isNotEmpty)
        ? widget.initialFrame!
        : (getstorage.read("currentFrame")?.toString() ?? '');
    _selectedBubbleId = (getstorage.read("chatBubble") ?? "").toString();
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
      final bRes = await http.get(Uri.parse("${Constant.BASE_URL}user/storeBubbles"), headers: {"key": Constant.SECRET_KEY});
      if (bRes.statusCode == 200) {
        final bJson = jsonDecode(bRes.body);
        if (bJson["status"] == true && bJson["bubbles"] is List && (bJson["bubbles"] as List).isNotEmpty) {
          final parsed = (bJson["bubbles"] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          ChatBubbleStyle.registerDynamicBubbles(parsed);
          if (mounted) setState(() => _storeBubbles = parsed);
        }
      }
    } catch (_) {}
    if (userID.isEmpty) return;
    try {
      final profileUri = Uri.parse("${Constant.BASE_URL}${Constant.userProfileUrl}").replace(
        queryParameters: {"loginUserId": userID, "profileUserId": userID},
      );
      final res = await http.get(
        profileUri,
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final u = data["userProfile"] ?? data["user"];
        if (data["status"] == true && u is Map) {
          if (!mounted) return;
          setState(() {
            _unlockedFrames = List<String>.from(u["purchasedFrames"] ?? []);
            if (!_unlockedFrames.contains('frame_silver')) {
              _unlockedFrames.add('frame_silver');
            }
            _unlockedBubbles = List<String>.from(u["purchasedChatBubbles"] ?? []);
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
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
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
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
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
                        "Avatar Frames: ${allFrames.length}  •  Owned: ${_unlockedFrames.length}",
                        style: const TextStyle(color: Color(0xFFFFD700), fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Filter Chips (Frames / Chat Bubbles + All / Owned)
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

          // Inventory Grid / Chat Bubbles
          Expanded(
            child: _activeBackpackTab == 1
                ? _buildBubblesGrid()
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
}
