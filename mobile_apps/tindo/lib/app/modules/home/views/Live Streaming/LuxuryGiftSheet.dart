import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../../API_Services/app_url.dart';
import '../../../../custom/app_media_widgets.dart';
import 'dart:ui' as ui;

import '../../../../data/APP_variables/AppVariable.dart';
import '../../../User_Profile/views/Refill_coin.dart';
import '../../controllers/LiveStreaming_controller.dart';

class LuxuryGiftModel {
  final String id;
  final String name;
  final int diamondPrice;
  final String image;
  final bool isAsset;
  final String? badge;
  final String category;
  final String animation;
  final String animationType;
  final String animationStyle;
  final bool isFree;
  final int unlockLevel;

  LuxuryGiftModel({
    required this.id,
    required this.name,
    required this.diamondPrice,
    required this.image,
    this.isAsset = false,
    this.badge,
    this.category = "gift",
    this.animation = "",
    this.animationType = "none",
    this.animationStyle = "pulse_aura",
    this.isFree = false,
    this.unlockLevel = 1,
  });
}

class LuxuryGiftSheet extends StatefulWidget {
  final String hostName;
  final String hostImage;
  final String hostId;
  final List<dynamic> seats; // list of seated users
  final List<dynamic>? viewers; // list of room viewers
  final Function(LuxuryGiftModel gift, String recipientId, String recipientName, String recipientImage, int multiplier) onSendGift;

  const LuxuryGiftSheet({
    Key? key,
    required this.hostName,
    required this.hostImage,
    required this.hostId,
    required this.seats,
    this.viewers,
    required this.onSendGift,
  }) : super(key: key);

  @override
  State<LuxuryGiftSheet> createState() => _LuxuryGiftSheetState();
}

class _LuxuryGiftSheetState extends State<LuxuryGiftSheet> {
  int _selectedTab = 1; // 0=Backpack, 1=Gift, 2=Activity, 3=Intimacy, 4=Playful
  int _selectedMultiplier = 1;
  int _selectedGiftIndex = 0;

  // Selected recipient
  String _recipientId = "";
  String _recipientName = "Select Recipient";
  String _recipientImage = "";

  LiveStreamingController? get liveStreamingController {
    if (Get.isRegistered<LiveStreamingController>()) {
      return Get.find<LiveStreamingController>();
    }
    return null;
  }

  // Fallback built-in luxury gifts used only if API list is unavailable
  final List<LuxuryGiftModel> _presetGifts = [
    LuxuryGiftModel(
      id: "emerald_chest",
      name: "Emerald Box",
      diamondPrice: 14777,
      image: "Images/icon_gift_emerald_box.jpg",
      isAsset: true,
      badge: "HOT",
      category: "gift",
      animationStyle: "confetti_burst",
    ),
    LuxuryGiftModel(
      id: "gem_treasure",
      name: "Gem Treasure",
      diamondPrice: 42777,
      image: "Images/icon_chest_3d.jpg",
      isAsset: true,
      badge: "VIP",
      category: "gift",
      animationStyle: "golden_glow",
    ),
    LuxuryGiftModel(
      id: "rotten_tomato",
      name: "Rotten Tomato",
      diamondPrice: 77,
      image: "Images/icon_gift_tomato.jpg",
      isAsset: true,
      badge: "FUN",
      category: "playful",
      animationStyle: "pulse_aura",
    ),
    LuxuryGiftModel(
      id: "gilded_luxury",
      name: "Gilded Luxury",
      diamondPrice: 87777,
      image: "Images/icon_bond_3d.jpg",
      isAsset: true,
      badge: "RARE",
      category: "intimacy",
      animationStyle: "heart_shower",
    ),
    LuxuryGiftModel(
      id: "luxury_affair",
      name: "Luxury Affair",
      diamondPrice: 327777,
      image: "Images/icon_ranking_3d.jpg",
      isAsset: true,
      badge: "EPIC",
      category: "activity",
      animationStyle: "fireworks",
    ),
    LuxuryGiftModel(
      id: "golden_cup",
      name: "Golden Cup",
      diamondPrice: 977777,
      image: "Images/icon_gift_golden_cup.jpg",
      isAsset: true,
      badge: "MYTHIC",
      category: "gift",
      animationStyle: "fireworks",
    ),
    LuxuryGiftModel(
      id: "gala_romance",
      name: "Gala Romance",
      diamondPrice: 15777,
      image: "Images/icon_gift_romance.jpg",
      isAsset: true,
      badge: "LOVE",
      category: "intimacy",
      animationStyle: "heart_shower",
    ),
    LuxuryGiftModel(
      id: "recharge_deal",
      name: "Super Deal",
      diamondPrice: 8888,
      image: "Images/icon_recharge_3d.jpg",
      isAsset: true,
      badge: "DEAL",
      category: "activity",
      animationStyle: "rocket_launch",
    ),
  ];

  bool _isLocalPath(String img) {
    final t = img.trim();
    if (t.isEmpty || t.startsWith("http://") || t.startsWith("https://")) {
      return false;
    }
    if (t.startsWith("storage/") || t.startsWith("/storage/")) {
      return false;
    }
    return t.startsWith("Images/") || t.startsWith("assets/") || t.startsWith("asset/");
  }

  @override
  void initState() {
    super.initState();
    // Refresh admin gift catalog live when opening the sheet
    liveStreamingController?.fetchGiftlist();

    // Gather eligible recipients including self (host or viewer can self-gift)
    final eligible = _getEligibleRecipients();
    if (eligible.isNotEmpty) {
      _recipientId = eligible.first["id"]!;
      _recipientName = eligible.first["name"]!;
      _recipientImage = eligible.first["image"]!;
    } else {
      _recipientId = userID;
      _recipientName = userName.isNotEmpty ? "$userName (You)" : "Me (You)";
      _recipientImage = userProfile.value;
    }
  }

  List<Map<String, String>> _getEligibleRecipients() {
    List<Map<String, String>> list = [];
    Set<String> seenIds = {};

    if (widget.hostId.isNotEmpty) {
      seenIds.add(widget.hostId);
      final isSelfHost = widget.hostId == userID;
      final baseHostName = widget.hostName.isNotEmpty ? widget.hostName : (isSelfHost && userName.isNotEmpty ? userName : "Host");
      list.add({
        "id": widget.hostId,
        "name": isSelfHost ? "$baseHostName (You)" : baseHostName,
        "image": widget.hostImage,
        "role": isSelfHost ? "Host (You)" : "Host",
      });
    }

    if (userID.isNotEmpty && !seenIds.contains(userID)) {
      seenIds.add(userID);
      list.add({
        "id": userID,
        "name": "${userName.isNotEmpty ? userName : 'Me'} (You)",
        "image": userProfile.value,
        "role": "You",
      });
    }

    for (int i = 0; i < widget.seats.length; i++) {
      var seat = widget.seats[i];
      if (seat is Map && seat["userId"] != null) {
        String uId = seat["userId"].toString();
        if (uId.isNotEmpty && uId != "null" && !seenIds.contains(uId)) {
          seenIds.add(uId);
          list.add({
            "id": uId,
            "name": (seat["name"] != null && seat["name"].toString().isNotEmpty) ? seat["name"].toString() : "Seat ${i + 1}",
            "image": seat["profileImage"]?.toString() ?? "",
            "role": "Seat ${i + 1}",
          });
        }
      }
    }

    if (widget.viewers != null) {
      for (var viewer in widget.viewers!) {
        if (viewer is Map) {
          String vId = (viewer["userId"] ?? viewer["_id"] ?? viewer["id"] ?? "").toString();
          if (vId.isNotEmpty && vId != "null" && !seenIds.contains(vId)) {
            seenIds.add(vId);
            list.add({
              "id": vId,
              "name": (viewer["name"] ?? viewer["userName"] ?? viewer["user"] ?? "Viewer").toString(),
              "image": (viewer["image"] ?? viewer["profileImage"] ?? viewer["userImage"] ?? "").toString(),
              "role": "Viewer",
            });
          }
        }
      }
    }

    return list;
  }

  List<LuxuryGiftModel> _getCatalogGifts(LiveStreamingController? ctrl) {
    List<LuxuryGiftModel> all = [];
    if (ctrl != null && ctrl.getGiftList.isNotEmpty) {
      for (var g in ctrl.getGiftList) {
        if (g.isActive == false) continue;
        final img = (g.image ?? "").trim();
        final badgeRaw = (g.badge ?? "").trim();
        final isFreeGift = g.isFree == true || ((g.coin ?? 0) <= 0);
        all.add(LuxuryGiftModel(
          id: g.id ?? g.key ?? "g_${g.coin}",
          name: (g.name != null && g.name!.trim().isNotEmpty) ? g.name!.trim() : "Gift ${g.coin ?? 100}",
          diamondPrice: isFreeGift ? 0 : (g.coin ?? 100).toInt(),
          image: img,
          isAsset: _isLocalPath(img),
          badge: badgeRaw.isNotEmpty ? badgeRaw : null,
          category: (g.category != null && g.category!.trim().isNotEmpty) ? g.category!.trim().toLowerCase() : "gift",
          animation: (g.animation ?? "").trim(),
          animationType: (g.animationType ?? "none").trim(),
          animationStyle: (g.animationStyle ?? "pulse_aura").trim(),
          isFree: isFreeGift,
          unlockLevel: (g.unlockLevel ?? 1).toInt(),
        ));
      }
    }

    if (all.isEmpty) {
      all = List.from(_presetGifts);
    }

    // Filter by selected category tab (Tab 1 = All active gifts, Tabs 2-4 = specific category)
    if (_selectedTab == 2) {
      final filtered = all.where((g) => g.category == "activity").toList();
      if (filtered.isNotEmpty) return filtered;
    } else if (_selectedTab == 3) {
      final filtered = all.where((g) => g.category == "intimacy").toList();
      if (filtered.isNotEmpty) return filtered;
    } else if (_selectedTab == 4) {
      final filtered = all.where((g) => g.category == "playful").toList();
      if (filtered.isNotEmpty) return filtered;
    }

    return all;
  }

  Widget _buildGiftThumb(LuxuryGiftModel gift) {
    final img = gift.image.trim();
    if (gift.isAsset || _isLocalPath(img)) {
      return AppMediaImage(img, fit: BoxFit.contain);
    }
    final resolved = Constant.resolveImage(img);
    if (resolved.isEmpty) {
      return const Icon(Icons.card_giftcard, color: Colors.purpleAccent, size: 32);
    }
    return CachedNetworkImage(
      imageUrl: resolved,
      fit: BoxFit.contain,
      placeholder: (_, __) => const CircularProgressIndicator(strokeWidth: 2),
      errorWidget: (_, __, ___) => const Icon(Icons.card_giftcard, color: Colors.purpleAccent),
    );
  }

  void _showRecipientSelector() {
    List<Map<String, String>> recipients = _getEligibleRecipients();

    if (recipients.isEmpty) {
      Fluttertoast.showToast(
        msg: "No recipients available",
        backgroundColor: Colors.orange,
        textColor: Colors.white,
      );
      return;
    }

    if (recipients.length > 1) {
      recipients.add({
        "id": "ALL_STAGE",
        "name": "All on Stage",
        "image": "",
        "role": "Group",
      });
    }

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1633),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(25)),
          border: Border.all(color: Colors.purpleAccent.withOpacity(0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Text(
                "Select Recipient to Send Gift",
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 15),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: Get.height * 0.45),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: recipients.length,
                separatorBuilder: (_, __) => const Divider(color: Colors.white10),
                itemBuilder: (context, index) {
                  var r = recipients[index];
                  bool isSelected = _recipientId == r["id"];
                  String rImg = r["image"] ?? "";
                  String resolvedImg = rImg.isNotEmpty ? Constant.resolveImage(rImg) : "";
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.purple,
                      backgroundImage: resolvedImg.isNotEmpty ? NetworkImage(resolvedImg) : null,
                      child: resolvedImg.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
                    ),
                    title: Text(r["name"]!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text(r["role"]!, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                    trailing: isSelected ? const Icon(Icons.check_circle, color: Colors.amber) : null,
                    onTap: () {
                      setState(() {
                        _recipientId = r["id"]!;
                        _recipientName = r["name"]!;
                        _recipientImage = r["image"]!;
                      });
                      Get.back();
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = liveStreamingController;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: Get.height * 0.62,
          decoration: BoxDecoration(
            color: const Color(0xFF13101E).withOpacity(0.96),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _showRecipientSelector,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: (_recipientId.isEmpty || _recipientId == userID)
                              ? Colors.amber.withOpacity(0.18)
                              : Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: (_recipientId.isEmpty || _recipientId == userID)
                                ? Colors.amber
                                : Colors.white24,
                            width: (_recipientId.isEmpty || _recipientId == userID) ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: (_recipientId.isEmpty || _recipientId == userID)
                                  ? Colors.amber
                                  : Colors.purple,
                              backgroundImage: _recipientImage.isNotEmpty
                                  ? NetworkImage(Constant.resolveImage(_recipientImage))
                                  : null,
                              child: _recipientImage.isEmpty
                                  ? Icon(
                                      (_recipientId.isEmpty || _recipientId == userID)
                                          ? Icons.person_search_rounded
                                          : Icons.person,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _recipientId.isEmpty
                                  ? "Select Recipient"
                                  : _recipientName,
                              style: TextStyle(
                                color: (_recipientId.isEmpty || _recipientId == userID)
                                    ? Colors.amber
                                    : Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.keyboard_arrow_down,
                              color: (_recipientId.isEmpty || _recipientId == userID)
                                  ? Colors.amber
                                  : Colors.white70,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.person_add_alt_1_outlined, color: Colors.white70, size: 22),
                      onPressed: _showRecipientSelector,
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
                      onPressed: () {
                        liveStreamingController?.fetchGiftlist();
                      },
                    ),
                  ],
                ),
              ),

              GestureDetector(
                onTap: () {
                  Get.to(() => const RefillCoin());
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF821CED), Color(0xFF5621AD)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF821CED).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.diamond_outlined, color: Colors.white, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Recharge Diamonds: ₹100 = 1,000 💎 (Instant UPI/Cards)",
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                child: Obx(() => Row(
                  children: [
                    GestureDetector(
                      onTap: () => Get.to(() => const RefillCoin()),
                      child: Row(
                        children: [
                          const Icon(Icons.diamond, color: Colors.cyanAccent, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            "${userDiamond.value}",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          const Icon(Icons.chevron_right, color: Colors.white54, size: 16),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Row(
                      children: [
                        const Text("🪙", style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 4),
                        Text(
                          "${userCoins.value}",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const SizedBox(width: 12),
                    Row(
                      children: [
                        const Text("👑", style: TextStyle(fontSize: 13)),
                        const SizedBox(width: 4),
                        Text(
                          "${userVipLevel.value}",
                          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ],
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Get.to(() => const RefillCoin()),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF821CED).withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFF821CED), width: 1),
                        ),
                        child: const Text("+ Recharge 💎", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                )),
              ),

              Container(
                height: 36,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildTab(0, "Backpack"),
                    _buildTab(1, "Gift"),
                    _buildTab(2, "Activity"),
                    _buildTab(3, "Intimacy"),
                    _buildTab(4, "Playful"),
                  ],
                ),
              ),

              const Divider(color: Colors.white12, height: 1),

              Expanded(
                child: ctrl != null
                    ? Obx(() {
                        final _ = ctrl.getGiftList.length;
                        final gifts = _getCatalogGifts(ctrl);
                        return _buildGiftGrid(gifts);
                      })
                    : _buildGiftGrid(_getCatalogGifts(null)),
              ),

              SafeArea(
                top: false,
                child: Container(
                  padding: EdgeInsets.only(
                    left: 16,
                    right: 16,
                    top: 8,
                    bottom: MediaQuery.of(context).padding.bottom > 0
                        ? MediaQuery.of(context).padding.bottom + 8
                        : 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    border: const Border(top: BorderSide(color: Colors.white10)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildMultiplierChip(1),
                            _buildMultiplierChip(7),
                            _buildMultiplierChip(17),
                            _buildMultiplierChip(777),
                          ],
                        ),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          final gifts = _getCatalogGifts(ctrl);
                          if (gifts.isEmpty) return;

                          if (_recipientId.isEmpty) {
                            Fluttertoast.showToast(
                              msg: "Please select a recipient!",
                              backgroundColor: Colors.orange,
                              textColor: Colors.white,
                            );
                            _showRecipientSelector();
                            return;
                          }

                          final safeIdx = _selectedGiftIndex.clamp(0, gifts.length - 1);
                          var gift = gifts[safeIdx];
                          final bool isPrivileged = isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
                          if (!isPrivileged && gift.unlockLevel > 1 && userLevel.value < gift.unlockLevel) {
                            Fluttertoast.showToast(
                              msg: "Reach User Level ${gift.unlockLevel} to unlock ${gift.name}!",
                              backgroundColor: Colors.deepOrange,
                              textColor: Colors.white,
                            );
                            return;
                          }
                          int totalCost = gift.isFree ? 0 : (gift.diamondPrice * _selectedMultiplier);

                          if (totalCost > 0 && userDiamond.value < totalCost && userCoins.value < totalCost) {
                            Get.to(() => const RefillCoin());
                            Get.snackbar(
                              "Insufficient Balance",
                              "Please recharge diamonds/coins to send this luxury gift!",
                              backgroundColor: Colors.redAccent.withOpacity(0.8),
                              colorText: Colors.white,
                            );
                            return;
                          }

                          if (totalCost > 0) {
                            if (userDiamond.value >= totalCost) {
                              userDiamond.value -= totalCost;
                            } else {
                              userCoins.value -= totalCost;
                            }
                          }

                          widget.onSendGift(
                            gift,
                            _recipientId,
                            _recipientName,
                            _recipientImage,
                            _selectedMultiplier,
                          );

                          Get.back();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8E24AA), Color(0xFF5E35B1)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(25),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF7C4DFF).withOpacity(0.5),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Text(
                            "Send",
                            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGiftGrid(List<LuxuryGiftModel> gifts) {
    final safeIdx = gifts.isEmpty ? 0 : _selectedGiftIndex.clamp(0, gifts.length - 1);
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.76,
      ),
      itemCount: gifts.length,
      itemBuilder: (context, index) {
        var gift = gifts[index];
        bool isSelected = safeIdx == index;
        bool hasAnim = gift.animation.isNotEmpty;

        return GestureDetector(
          onTap: () {
            setState(() => _selectedGiftIndex = index);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF6200EA).withOpacity(0.25) : Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? const Color(0xFFB388FF) : Colors.white10,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF7C4DFF).withOpacity(0.4),
                        blurRadius: 10,
                        spreadRadius: 1,
                      )
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Center(
                          child: _buildGiftThumb(gift),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        gift.name,
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (gift.isFree || gift.diamondPrice <= 0)
                            const Text(
                              "FREE",
                              style: TextStyle(color: Colors.greenAccent, fontSize: 9, fontWeight: FontWeight.bold),
                            )
                          else ...[
                            const Text("💎", style: TextStyle(fontSize: 9)),
                            const SizedBox(width: 2),
                            Text(
                              "${gift.diamondPrice}",
                              style: const TextStyle(color: Color(0xFFE1BEE7), fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isAppAdmin.value && !parseSafeBool(getstorage.read("isAppAdmin")) && gift.unlockLevel > 1 && userLevel.value < gift.unlockLevel)
                  Positioned(
                    top: 4,
                    left: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.amber, width: 0.6),
                      ),
                      child: Text(
                        "🔒Lv.${gift.unlockLevel}",
                        style: const TextStyle(color: Colors.amber, fontSize: 7, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                if (gift.badge != null || hasAnim)
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: gift.badge != null ? const Color(0xFF7C4DFF) : Colors.amber.shade700,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        gift.badge ?? "FX",
                        style: const TextStyle(color: Colors.white, fontSize: 7, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTab(int index, String title) {
    bool isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() {
        _selectedTab = index;
        _selectedGiftIndex = 0;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white54,
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            const SizedBox(height: 4),
            if (isSelected)
              Container(
                height: 2,
                width: 20,
                decoration: BoxDecoration(
                  color: const Color(0xFFB388FF),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMultiplierChip(int multiplier) {
    bool isSelected = _selectedMultiplier == multiplier;
    return GestureDetector(
      onTap: () => setState(() => _selectedMultiplier = multiplier),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF7C4DFF) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Text(
          "$multiplier",
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
