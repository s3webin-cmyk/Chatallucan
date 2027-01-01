import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/custom/Avatar3DDressupWidget.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';

class DressupStoreBottomSheet extends StatefulWidget {
  final VoidCallback? onEquipped;

  const DressupStoreBottomSheet({Key? key, this.onEquipped}) : super(key: key);

  static void show(BuildContext context, {VoidCallback? onEquipped}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DressupStoreBottomSheet(onEquipped: onEquipped),
    );
  }

  @override
  State<DressupStoreBottomSheet> createState() => _DressupStoreBottomSheetState();
}

class _DressupStoreBottomSheetState extends State<DressupStoreBottomSheet> {
  bool _isLoading = true;
  List<dynamic> _catalog = [];
  List<String> _unlocked = ["casual_tank"];
  String _currentDressup = "casual_tank";
  String? _selectedDressup;
  String _activeFilter = "all"; // "all" | "event" | "store"

  @override
  void initState() {
    super.initState();
    _fetchDressups();
  }

  Future<void> _fetchDressups() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/dressups?userId=$userID"),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['status'] == true) {
          setState(() {
            _catalog = data['catalog'] ?? [];
            _unlocked = List<String>.from(data['unlockedDressups'] ?? ["casual_tank"]);
            _currentDressup = data['currentDressup'] ?? "casual_tank";
            _selectedDressup ??= _currentDressup;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (e) {
      debugPrint("fetchDressups error: $e");
    }
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _claimFree(Map<String, dynamic> item) async {
    final String itemId = item['id'].toString();
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/claimDressup"),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
        body: json.encode({
          "userId": userID,
          "dressupId": itemId,
        }),
      );
      final data = json.decode(res.body);
      if (!mounted) return;
      if (data['status'] == true) {
        setState(() {
          if (!_unlocked.contains(itemId)) _unlocked.add(itemId);
          _currentDressup = itemId;
          _selectedDressup = itemId;
        });
        Fluttertoast.showToast(
          msg: data['message'] ?? "Claimed & Equipped from Event Rewards!",
          backgroundColor: Colors.green,
          textColor: Colors.white,
        );
        if (Get.isRegistered<UserProfileController>()) {
          Get.find<UserProfileController>().profileget();
        }
        widget.onEquipped?.call();
      } else {
        Fluttertoast.showToast(
          msg: data['message'] ?? "Keep progressing to unlock this reward!",
          backgroundColor: Colors.deepOrange,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error claiming reward: $e");
    }
  }

  Future<void> _equipOrBuy(Map<String, dynamic> item) async {
    final String itemId = item['id'];
    final bool isOwned = _unlocked.contains(itemId);

    if (isOwned) {
      try {
        final res = await http.post(
          Uri.parse("${Constant.BASE_URL}user/equipDressup"),
          headers: {
            "key": Constant.SECRET_KEY,
            "Content-Type": "application/json",
          },
          body: json.encode({
            "userId": userID,
            "dressupId": itemId,
          }),
        );
        final data = json.decode(res.body);
        if (!mounted) return;
        if (data['status'] == true) {
          setState(() {
            _currentDressup = itemId;
            _selectedDressup = itemId;
          });
          Fluttertoast.showToast(msg: "Avatar outfit equipped!");
          if (Get.isRegistered<UserProfileController>()) {
            Get.find<UserProfileController>().profileget();
          }
          widget.onEquipped?.call();
        } else {
          Fluttertoast.showToast(msg: data['message'] ?? "Failed to equip");
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: $e");
      }
    } else {
      // Buy
      try {
        final res = await http.post(
          Uri.parse("${Constant.BASE_URL}user/buyDressup"),
          headers: {
            "key": Constant.SECRET_KEY,
            "Content-Type": "application/json",
          },
          body: json.encode({
            "userId": userID,
            "dressupId": itemId,
          }),
        );
        final data = json.decode(res.body);
        if (!mounted) return;
        if (data['status'] == true) {
          setState(() {
            if (!_unlocked.contains(itemId)) _unlocked.add(itemId);
            _currentDressup = itemId;
            _selectedDressup = itemId;
          });
          Fluttertoast.showToast(msg: data['message'] ?? "Purchased & Equipped!");
          if (Get.isRegistered<UserProfileController>()) {
            Get.find<UserProfileController>().profileget();
          }
          widget.onEquipped?.call();
        } else {
          Fluttertoast.showToast(msg: data['message'] ?? "Failed to purchase");
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: Color(0xFF161622),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: const [
                      Icon(Icons.checkroom_rounded, color: Color(0xFF7C4DFF), size: 24),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          "Avatar Wardrobe & Store",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.amber.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Text("🪙 ", style: TextStyle(fontSize: 12)),
                      Text(
                        "$userCoins",
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Filter Chips: All | Events & Rewards | Coin Store
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip("All", "all"),
                  _buildFilterChip("🎁 Events & Free", "event"),
                  _buildFilterChip("🪙 Coin Store", "store"),
                ],
              ),
            ),
          ),

          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
                : Builder(
                    builder: (context) {
                      final filtered = _catalog.where((item) {
                        if (_activeFilter == "event") {
                          return (item['unlockMethod'] ?? 'coin').toString() != 'coin';
                        } else if (_activeFilter == "store") {
                          return (item['price'] ?? 0) > 0;
                        }
                        return true;
                      }).toList();
                      final textScale = MediaQuery.textScalerOf(context).scale(1.0);
                      final double cardExtent = 225 + (textScale > 1.0 ? (textScale - 1.0) * 60 : 0);
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisExtent: cardExtent,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final id = item['id'];
                          final isCurrent = _currentDressup == id;
                          final isOwned = _unlocked.contains(id);
                          final isSelected = _selectedDressup == id;
                          final bool isEligible = item['isClaimEligible'] == true;
                          final String unlockLabel = (item['unlockLabel'] ?? '').toString();

                          return GestureDetector(
                            onTap: () {
                              setState(() => _selectedDressup = id);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFF2A2244)
                                    : const Color(0xFF1E1E2D),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isCurrent
                                      ? Colors.greenAccent
                                      : (isSelected ? const Color(0xFF7C4DFF) : Colors.white10),
                                  width: isCurrent || isSelected ? 2 : 1,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: const Color(0xFF7C4DFF).withOpacity(0.3),
                                          blurRadius: 10,
                                        )
                                      ]
                                    : null,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            const Color(0xFF7C4DFF).withOpacity(0.2),
                                            Colors.black.withOpacity(0.3),
                                          ],
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                        ),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: AppMediaImage(
                                          (userGender.toLowerCase().trim() == "female" &&
                                                  (item['femaleImageUrl'] ?? '').toString().trim().isNotEmpty)
                                              ? item['femaleImageUrl'].toString()
                                              : ((item['imageUrl'] ?? '').toString().trim().isNotEmpty
                                                  ? item['imageUrl'].toString()
                                                  : Avatar3DDressupWidget.resolveSourceForOutfit(
                                                      id?.toString(),
                                                      userGender,
                                                    )),
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),

                                  Text(
                                    item['name'] ?? "Outfit",
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (!isOwned && unlockLabel.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      unlockLabel,
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: isEligible ? Colors.greenAccent : Colors.white54,
                                        fontSize: 9.5,
                                        fontWeight: isEligible ? FontWeight.bold : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 6),

                                  if (isCurrent)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: Colors.greenAccent.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        "EQUIPPED",
                                        style: TextStyle(
                                          color: Colors.greenAccent,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  else if (isOwned)
                                    ElevatedButton(
                                      onPressed: () => _equipOrBuy(item),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF7C4DFF),
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                        minimumSize: const Size(60, 28),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text(
                                        "Equip",
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    )
                                  else if (isEligible)
                                    ElevatedButton(
                                      onPressed: () => _claimFree(item),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF00C853),
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        minimumSize: const Size(60, 28),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: const Text(
                                        "🎁 Claim Free",
                                        style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    )
                                  else
                                    ElevatedButton(
                                      onPressed: () => _equipOrBuy(item),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.amber[800],
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        minimumSize: const Size(60, 28),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                      ),
                                      child: Text(
                                        item['price'] == 0 ? "Free Event" : "Buy ${item['price']} 🪙",
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String key) {
    final bool selected = _activeFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF536DFE)])
              : null,
          color: selected ? null : Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? Colors.purpleAccent : Colors.white12),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.white70,
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
