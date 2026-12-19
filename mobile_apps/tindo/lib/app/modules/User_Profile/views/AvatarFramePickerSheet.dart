import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import '../../../API_Services/app_url.dart';
import '../../../data/APP_variables/AppVariable.dart';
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
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchUserDressUp();
  }

  Future<void> _fetchUserDressUp() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/profile?userId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["user"] != null) {
          final u = data["user"];
          if (mounted) {
            setState(() {
              if (u["equippedEntryAnimation"] != null &&
                  u["equippedEntryAnimation"].toString().isNotEmpty) {
                _selectedAnimId = u["equippedEntryAnimation"].toString();
              }
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching dressup: $e");
    }
  }

  Future<void> _equipAnimation(String animId) async {
    setState(() => _isLoading = true);
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/setAnimation"),
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
        body: jsonEncode({"userId": userID, "animationId": animId}),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        Fluttertoast.showToast(msg: "🚀 Entrance Animation equipped!");
        setState(() => _selectedAnimId = animId);
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Failed to equip animation");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error equipping animation: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
          // Drag handle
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

          // Header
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

          // Shortcut to Backpack where Avatar Frames now live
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

          // Entrance Effects List
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                _buildAnimationCard(
                  id: "anim_golden_phoenix",
                  name: "Golden Phoenix Entrance",
                  description: "Majestic golden fire phoenix soaring through the live room",
                  icon: Icons.local_fire_department,
                  color: Colors.amber,
                ),
                _buildAnimationCard(
                  id: "anim_cyber_supercar",
                  name: "Cyber Neon Supercar",
                  description: "High-speed neon supercar driving into chat with tire smoke",
                  icon: Icons.directions_car,
                  color: Colors.cyanAccent,
                ),
                _buildAnimationCard(
                  id: "anim_dragon_storm",
                  name: "Thunder Dragon Storm",
                  description: "Lightning tempest with mythical dragon roaring entrance",
                  icon: Icons.flash_on,
                  color: Colors.deepOrangeAccent,
                ),
                _buildAnimationCard(
                  id: "anim_royal_carriage",
                  name: "Diamond Royal Carriage",
                  description: "Enchanted diamond royal carriage with fireworks",
                  icon: Icons.star,
                  color: Colors.purpleAccent,
                ),
                _buildAnimationCard(
                  id: "anim_galaxy_spaceship",
                  name: "Galactic Cruiser Mothership",
                  description: "Cosmic hyperspace warp-jump entrance effect",
                  icon: Icons.rocket_launch,
                  color: Colors.blueAccent,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimationCard({
    required String id,
    required String name,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    final isSelected = _selectedAnimId == id;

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
            child: Icon(icon, color: color, size: 24),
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
                  description,
                  style: const TextStyle(color: Colors.white60, fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () => _equipAnimation(id),
            style: ElevatedButton.styleFrom(
              backgroundColor: isSelected ? Colors.green : color.withOpacity(0.8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              isSelected ? "Active" : "Equip",
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
