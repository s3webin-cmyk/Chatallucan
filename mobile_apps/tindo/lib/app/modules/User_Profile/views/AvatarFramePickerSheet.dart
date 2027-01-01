import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import '../../../API_Services/app_url.dart';
import '../../../API_Services/auth_headers.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../controllers/user_profile_controller.dart';
import 'Backpack_View.dart';

class AvatarFramePickerSheet extends StatefulWidget {
  final String? initialFrame;
  final String? userImage;
  final Function(String frameId)? onFrameEquipped;

  const AvatarFramePickerSheet({
    Key? key,
    this.initialFrame,
    this.userImage,
    this.onFrameEquipped,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    String? initialFrame,
    String? userImage,
    Function(String frameId)? onFrameEquipped,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AvatarFramePickerSheet(
        initialFrame: initialFrame,
        userImage: userImage,
        onFrameEquipped: onFrameEquipped,
      ),
    );
  }

  @override
  State<AvatarFramePickerSheet> createState() => _AvatarFramePickerSheetState();
}

class _AvatarFramePickerSheetState extends State<AvatarFramePickerSheet> {
  String _selectedAnimId = 'anim_golden_phoenix';
  List<String> _ownedAnimations = [];
  bool _isLoading = false;

  List<Map<String, dynamic>> _animations = [
    {"id": "anim_golden_phoenix", "name": "Golden Phoenix Entrance", "description": "Majestic golden fire phoenix soaring through the live room", "price": 0, "isFree": true, "currency": "coin", "minLevel": 1, "vipRequirement": 0},
    {"id": "anim_cyber_supercar", "name": "Cyber Neon Supercar", "description": "High-speed neon supercar driving into chat with tire smoke", "price": 5000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 0},
    {"id": "anim_dragon_storm", "name": "Thunder Dragon Storm", "description": "Lightning tempest with mythical dragon roaring entrance", "price": 15000, "isFree": false, "currency": "coin", "minLevel": 3, "vipRequirement": 0},
    {"id": "anim_royal_carriage", "name": "Diamond Royal Carriage", "description": "Enchanted diamond royal carriage with fireworks", "price": 10000, "isFree": false, "currency": "coin", "minLevel": 1, "vipRequirement": 1},
    {"id": "anim_galaxy_spaceship", "name": "Galactic Cruiser Mothership", "description": "Cosmic hyperspace warp-jump entrance effect", "price": 25000, "isFree": false, "currency": "coin", "minLevel": 5, "vipRequirement": 2},
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserDressUp();
  }

  Future<void> _fetchUserDressUp() async {
    if (userID.isEmpty) return;
    try {
      final profileUri = Uri.parse("${Constant.BASE_URL}${Constant.userProfileUrl}").replace(
        queryParameters: {"loginUserId": userID, "profileUserId": userID},
      );
      final profileFut = http.get(
        profileUri,
        headers: AuthHeaders.headers(),
      );
      final animFut = http.get(
        Uri.parse("${Constant.BASE_URL}user/animations"),
        headers: AuthHeaders.headers(),
      );
      final results = await Future.wait([profileFut, animFut]);
      if (!mounted) return;
      if (results[0].statusCode == 200) {
        final data = jsonDecode(results[0].body);
        final u = data["userProfile"] ?? data["user"];
        if (data["status"] == true && u is Map && mounted) {
          setState(() {
            _ownedAnimations = List<String>.from(u["purchasedAnimations"] ?? []);
            if (u["equippedEntryAnimation"] != null &&
                u["equippedEntryAnimation"].toString().isNotEmpty) {
              _selectedAnimId = u["equippedEntryAnimation"].toString();
            }
          });
        }
      }
      if (results[1].statusCode == 200) {
        final aData = jsonDecode(results[1].body);
        if (aData["status"] == true && aData["animations"] is List && (aData["animations"] as List).isNotEmpty && mounted) {
          setState(() {
            _animations = (aData["animations"] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching dressup: $e");
    }
  }

  Future<void> _equipOrBuyAnimation(Map<String, dynamic> anim) async {
    final String animId = (anim["id"] ?? "").toString();
    final bool isOwned = _ownedAnimations.contains(animId);
    final bool isFree = anim["isFree"] == true || ((int.tryParse((anim["price"] ?? 0).toString()) ?? 0) == 0 && (int.tryParse((anim["minLevel"] ?? 1).toString()) ?? 1) <= 1 && (int.tryParse((anim["vipRequirement"] ?? 0).toString()) ?? 0) == 0);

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
        if (Get.isRegistered<UserProfileController>()) {
          Get.find<UserProfileController>().profileget();
        }
        Fluttertoast.showToast(msg: data["message"] ?? "🚀 Entrance Animation equipped!");
        setState(() {
          _selectedAnimId = animId;
          if (!_ownedAnimations.contains(animId)) _ownedAnimations.add(animId);
        });
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Requirements not met");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating animation: $e");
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

  Color _colorForIdx(int idx) {
    const palette = [Colors.amber, Colors.cyanAccent, Colors.deepOrangeAccent, Colors.purpleAccent, Colors.blueAccent];
    return palette[idx % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.68,
      decoration: const BoxDecoration(
        color: Color(0xFF141224),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.auto_awesome, color: Color(0xFFFFD700), size: 22),
                    SizedBox(width: 8),
                    Text(
                      "Dress Up & Entrance Effects",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
          ),

          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF2A2050).withOpacity(0.7),
                  const Color(0xFF1A1535).withOpacity(0.7),
                ],
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.purple.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.backpack, color: Color(0xFFFFD700), size: 24),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Avatar Frames",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "Manage & equip your Avatar Frames in My Backpack",
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    Get.back();
                    Get.to(() => BackpackView(
                          initialFrame: widget.initialFrame,
                          userImage: widget.userImage,
                          onFrameEquipped: widget.onFrameEquipped,
                        ));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text(
                    "Backpack",
                    style: TextStyle(color: Colors.black, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
            child: Row(
              children: [
                const Text(
                  "✨ Entrance Effects",
                  style: TextStyle(
                    color: Color(0xFFFFD700),
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                if (_isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFD700)),
                  ),
              ],
            ),
          ),
          const Divider(height: 1, color: Colors.white12),

          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: _animations.length,
              itemBuilder: (ctx, i) {
                return _buildAnimationCard(_animations[i], _colorForIdx(i));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimationCard(Map<String, dynamic> anim, Color color) {
    final id = (anim["id"] ?? "").toString();
    final name = (anim["name"] ?? "Entrance Effect").toString();
    final desc = (anim["description"] ?? "").toString();
    final int price = int.tryParse((anim["price"] ?? 0).toString()) ?? 0;
    final bool isFree = anim["isFree"] == true || (price == 0 && (int.tryParse((anim["minLevel"] ?? 1).toString()) ?? 1) <= 1 && (int.tryParse((anim["vipRequirement"] ?? 0).toString()) ?? 0) == 0);
    final int minLvl = int.tryParse((anim["minLevel"] ?? 1).toString()) ?? 1;
    final int vipReq = int.tryParse((anim["vipRequirement"] ?? 0).toString()) ?? 0;
    final String currency = (anim["currency"] ?? "coin").toString();
    final bool isSelected = _selectedAnimId == id;
    final bool isOwned = _ownedAnimations.contains(id);

    String reqText = isFree ? "FREE" : (price > 0 ? "$price ${currency == 'diamond' ? '💎' : 'Coins'}" : "");
    if (minLvl > 1) reqText = reqText.isEmpty ? "Lv. $minLvl+" : "$reqText • Lv.$minLvl+";
    if (vipReq > 0) reqText = reqText.isEmpty ? "VIP $vipReq+" : "$reqText • VIP $vipReq+";

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF2F2454) : const Color(0xFF1B1733),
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
            child: Icon(_iconForAnim(id), color: color, size: 24),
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
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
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
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
