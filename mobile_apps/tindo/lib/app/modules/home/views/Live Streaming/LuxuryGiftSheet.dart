import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../../../../API_Models/getgift_model.dart';
import '../../../../API_Services/app_url.dart';
import '../../../../API_Services/getgift_services.dart';
import '../../../../custom/app_media_widgets.dart';
import 'dart:ui' as ui;

import '../../../../data/APP_variables/AppVariable.dart';
import '../../../Coins/controllers/coins_controller.dart';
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
  final String selectedCurrency; // "diamond", "coin", "vipCoin", "vipStar"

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
    this.selectedCurrency = "diamond",
  });

  LuxuryGiftModel withCurrency(String currency) {
    return LuxuryGiftModel(
      id: id,
      name: name,
      diamondPrice: diamondPrice,
      image: image,
      isAsset: isAsset,
      badge: badge,
      category: category,
      animation: animation,
      animationType: animationType,
      animationStyle: animationStyle,
      isFree: isFree,
      unlockLevel: unlockLevel,
      selectedCurrency: currency,
    );
  }

  static int clampDiamond(int raw, {bool isFree = false}) {
    if (isFree) return 0;
    if (raw <= 0) return 10;
    return raw.clamp(10, 3000);
  }

  /// Units needed in the chosen currency for `multiplier` gifts:
  /// - 1 Diamond = 1 Normal Coin (`coin`)
  /// - 10 Diamonds = 1 VIP Coin (`vipCoin`)
  /// - 100 Diamonds = 1 VIP Star (`vipStar`)
  int costInCurrency(String currency, int multiplier) {
    if (isFree || diamondPrice <= 0) return 0;
    final totalD = clampDiamond(diamondPrice) * (multiplier < 1 ? 1 : multiplier);
    switch (currency) {
      case "vipCoin":
        final v = (totalD / 10).ceil();
        return v < 1 ? 1 : v;
      case "vipStar":
        final s = (totalD / 100).ceil();
        return s < 1 ? 1 : s;
      case "coin":
      case "diamond":
      default:
        return totalD;
    }
  }

  /// Diamond-equivalent value for PK scoring, EXP & Intimacy (10 Diamonds = 1 Intimacy point).
  int diamondEquivalentFor(String currency, int multiplier) {
    if (isFree || diamondPrice <= 0) return 0;
    final units = costInCurrency(currency, multiplier);
    switch (currency) {
      case "vipCoin":
        return units * 10;
      case "vipStar":
        return units * 100;
      case "coin":
      case "diamond":
      default:
        return units;
    }
  }
}

class LuxuryGiftSheet extends StatefulWidget {
  final String hostName;
  final String hostImage;
  final String hostId;
  final List<dynamic> seats;
  final List<dynamic>? viewers;
  final bool allowRecipientSelection;
  final Function(
    LuxuryGiftModel gift,
    String recipientId,
    String recipientName,
    String recipientImage,
    int multiplier,
  ) onSendGift;

  const LuxuryGiftSheet({
    Key? key,
    required this.hostName,
    required this.hostImage,
    required this.hostId,
    required this.seats,
    this.viewers,
    this.allowRecipientSelection = true,
    required this.onSendGift,
  }) : super(key: key);

  @override
  State<LuxuryGiftSheet> createState() => _LuxuryGiftSheetState();
}

class _LuxuryGiftSheetState extends State<LuxuryGiftSheet> {
  int _selectedTab = 1; // 0=Backpack, 1=Gift, 2=Activity, 3=Intimacy, 4=Playful
  int _selectedMultiplier = 1;
  int _selectedGiftIndex = 0;
  String _selectedCurrency = "diamond"; // "diamond", "coin", "vipCoin", "vipStar"

  String _recipientId = "";
  String _recipientName = "Select Recipient";
  String _recipientImage = "";

  List<Gift> _directLoadedGifts = [];

  LiveStreamingController? get liveStreamingController {
    if (Get.isRegistered<LiveStreamingController>()) {
      return Get.find<LiveStreamingController>();
    }
    return null;
  }

  bool get _isVipUser => isVip.value || userVipLevel.value > 0 || parseSafeBool(getstorage.read("isVip"));

  // Category-distinct fallback catalog strictly within 10..3000 Diamonds
  final List<LuxuryGiftModel> _presetGifts = [
    // gift
    LuxuryGiftModel(
      id: "emerald_chest",
      name: "Emerald Box",
      diamondPrice: 100,
      image: "Images/icon_gift_emerald_box.jpg",
      isAsset: true,
      badge: "HOT",
      category: "gift",
      animationStyle: "confetti_burst",
    ),
    LuxuryGiftModel(
      id: "gem_treasure",
      name: "Gem Treasure",
      diamondPrice: 500,
      image: "Images/icon_chest_3d.jpg",
      isAsset: true,
      badge: "VIP",
      category: "gift",
      animationStyle: "golden_glow",
    ),
    LuxuryGiftModel(
      id: "lunar_fox_sleigh",
      name: "Lunar Sleigh",
      diamondPrice: 1000,
      image: "Images/icon_gift_romance.jpg",
      isAsset: true,
      badge: "ANIM",
      category: "gift",
      animationStyle: "golden_glow",
    ),
    LuxuryGiftModel(
      id: "golden_cup",
      name: "Golden Cup",
      diamondPrice: 3000,
      image: "Images/icon_gift_golden_cup.jpg",
      isAsset: true,
      badge: "MAX",
      category: "gift",
      animationStyle: "fireworks",
    ),
    // activity
    LuxuryGiftModel(
      id: "lucky_coin_charm",
      name: "Lucky Charm",
      diamondPrice: 10,
      image: "Images/icon_ranking_3d.jpg",
      isAsset: true,
      badge: "EVENT",
      category: "activity",
      animationStyle: "pulse_aura",
    ),
    LuxuryGiftModel(
      id: "recharge_deal",
      name: "Super Deal",
      diamondPrice: 200,
      image: "Images/icon_recharge_3d.jpg",
      isAsset: true,
      badge: "DEAL",
      category: "activity",
      animationStyle: "rocket_launch",
    ),
    LuxuryGiftModel(
      id: "cyber_neon_hoverbike",
      name: "Cyber Superbike",
      diamondPrice: 1200,
      image: "Images/icon_recharge_3d.jpg",
      isAsset: true,
      badge: "CYBER",
      category: "activity",
      animationStyle: "rocket_launch",
    ),
    LuxuryGiftModel(
      id: "luxury_affair",
      name: "Luxury Affair",
      diamondPrice: 2500,
      image: "Images/icon_gift_golden_cup.jpg",
      isAsset: true,
      badge: "EPIC",
      category: "activity",
      animationStyle: "fireworks",
    ),
    // intimacy
    LuxuryGiftModel(
      id: "intimacy_spark",
      name: "Warm Heart",
      diamondPrice: 10,
      image: "Images/icon_gift_romance.jpg",
      isAsset: true,
      badge: "+1 INT",
      category: "intimacy",
      animationStyle: "heart_shower",
    ),
    LuxuryGiftModel(
      id: "gala_romance",
      name: "Gala Romance",
      diamondPrice: 500,
      image: "Images/icon_gift_romance.jpg",
      isAsset: true,
      badge: "LOVE",
      category: "intimacy",
      animationStyle: "heart_shower",
    ),
    LuxuryGiftModel(
      id: "gilded_luxury",
      name: "Gilded Bond",
      diamondPrice: 1000,
      image: "Images/icon_bond_3d.jpg",
      isAsset: true,
      badge: "RARE",
      category: "intimacy",
      animationStyle: "heart_shower",
    ),
    LuxuryGiftModel(
      id: "imperial_lotus_palace",
      name: "Imperial Lotus",
      diamondPrice: 3000,
      image: "Images/icon_bond_3d.jpg",
      isAsset: true,
      badge: "ROYAL",
      category: "intimacy",
      animationStyle: "confetti_burst",
    ),
    // playful
    LuxuryGiftModel(
      id: "rotten_tomato",
      name: "Rotten Tomato",
      diamondPrice: 10,
      image: "Images/icon_gift_tomato.jpg",
      isAsset: true,
      badge: "FUN",
      category: "playful",
      animationStyle: "pulse_aura",
    ),
    LuxuryGiftModel(
      id: "cheeky_surprise",
      name: "Surprise Box",
      diamondPrice: 50,
      image: "Images/icon_gift_emerald_box.jpg",
      isAsset: true,
      badge: "LOL",
      category: "playful",
      animationStyle: "confetti_burst",
    ),
    LuxuryGiftModel(
      id: "party_blast",
      name: "Party Blast",
      diamondPrice: 300,
      image: "Images/icon_chest_3d.jpg",
      isAsset: true,
      badge: "PARTY",
      category: "playful",
      animationStyle: "confetti_burst",
    ),
    LuxuryGiftModel(
      id: "mega_prank_rocket",
      name: "Mega Rocket",
      diamondPrice: 1500,
      image: "Images/icon_recharge_3d.jpg",
      isAsset: true,
      badge: "BOOM",
      category: "playful",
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
    _loadGiftsAndWallet();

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

  Future<void> _loadGiftsAndWallet() async {
    liveStreamingController?.fetchGiftlist();
    if (Get.isRegistered<CoinsController>()) {
      Get.find<CoinsController>().fetchWalletStats();
    }
    if (liveStreamingController == null || liveStreamingController!.getGiftList.isEmpty) {
      try {
        final model = await GetGiftService.getGift();
        if (mounted && model.gift != null && model.gift!.isNotEmpty) {
          setState(() => _directLoadedGifts = model.gift!);
        }
      } catch (_) {}
    }
  }

  List<Map<String, String>> _getEligibleRecipients() {
    List<Map<String, String>> list = [];
    Set<String> seenIds = {};

    if (widget.hostId.isNotEmpty) {
      seenIds.add(widget.hostId);
      final isSelfHost = widget.hostId == userID;
      final baseHostName = widget.hostName.isNotEmpty
          ? widget.hostName
          : (isSelfHost && userName.isNotEmpty ? userName : "Host");
      list.add({
        "id": widget.hostId,
        "name": isSelfHost ? "$baseHostName (You)" : baseHostName,
        "image": widget.hostImage,
        "role": isSelfHost ? "Host (You)" : "Host",
      });
    }

    if (!widget.allowRecipientSelection) {
      return list;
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
            "name": (seat["name"] != null && seat["name"].toString().isNotEmpty)
                ? seat["name"].toString()
                : "Seat ${i + 1}",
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
    final List<Gift> sourceList = (ctrl != null && ctrl.getGiftList.isNotEmpty)
        ? ctrl.getGiftList
        : _directLoadedGifts;

    List<LuxuryGiftModel> all = [];
    for (var g in sourceList) {
      if (g.isActive == false) continue;
      final img = (g.image ?? "").trim();
      final badgeRaw = (g.badge ?? "").trim();
      final isFreeGift = g.isFree == true || ((g.coin ?? 0) <= 0);
      final rawPrice = (g.coin ?? 10).toInt();
      all.add(LuxuryGiftModel(
        id: g.id ?? g.key ?? "g_${g.coin}",
        name: (g.name != null && g.name!.trim().isNotEmpty) ? g.name!.trim() : "Gift ${g.coin ?? 10}",
        diamondPrice: LuxuryGiftModel.clampDiamond(rawPrice, isFree: isFreeGift),
        image: img,
        isAsset: _isLocalPath(img),
        badge: badgeRaw.isNotEmpty ? badgeRaw : null,
        category: (g.category != null && g.category!.trim().isNotEmpty)
            ? g.category!.trim().toLowerCase()
            : "gift",
        animation: (g.animation ?? "").trim(),
        animationType: (g.animationType ?? "none").trim(),
        animationStyle: (g.animationStyle ?? "pulse_aura").trim(),
        isFree: isFreeGift,
        unlockLevel: (g.unlockLevel ?? 1).toInt(),
      ));
    }

    if (all.isEmpty) {
      all = List.from(_presetGifts);
    }

    if (_selectedTab == 0) {
      // Backpack: free or level-unlocked event gifts only
      return all.where((g) => g.isFree).toList();
    }

    const tabCategories = {
      1: "gift",
      2: "activity",
      3: "intimacy",
      4: "playful",
    };
    final targetCat = tabCategories[_selectedTab] ?? "gift";
    final categoryItems = all.where((g) => g.category.toLowerCase() == targetCat).toList();
    if (categoryItems.isNotEmpty) {
      return categoryItems;
    }
    return _presetGifts.where((g) => g.category == targetCat).toList();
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
    if (!widget.allowRecipientSelection) return;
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

  String _currencyBadgeIcon(String currency) {
    switch (currency) {
      case "coin":
        return "₹";
      case "vipCoin":
        return "👛";
      case "vipStar":
        return "⭐";
      case "diamond":
      default:
        return "💎";
    }
  }

  Widget _buildCurrencyOptionChip({
    required String currency,
    required String icon,
    required String label,
    required int balance,
    required bool vipOnly,
  }) {
    final bool isLocked = vipOnly && !_isVipUser;
    final bool isSelected = _selectedCurrency == currency;
    return GestureDetector(
      onTap: () {
        if (isLocked) {
          Fluttertoast.showToast(
            msg: "VIP Only! Upgrade to VIP to gift using $label.",
            backgroundColor: Colors.deepOrange,
            textColor: Colors.white,
          );
          return;
        }
        setState(() => _selectedCurrency = currency);
      },
      child: Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF7C4DFF).withOpacity(0.35)
              : Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? const Color(0xFFB388FF)
                : (isLocked ? Colors.white10 : Colors.white24),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(icon, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text(
              "$label: $balance",
              style: TextStyle(
                color: isLocked ? Colors.white38 : Colors.white,
                fontSize: 10.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
            if (isLocked) ...[
              const SizedBox(width: 3),
              const Icon(Icons.lock, size: 11, color: Colors.amber),
            ],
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
          height: Get.height * 0.68,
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
                      onTap: widget.allowRecipientSelection ? _showRecipientSelector : null,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 12,
                              backgroundColor: Colors.purple,
                              backgroundImage: _recipientImage.isNotEmpty
                                  ? NetworkImage(Constant.resolveImage(_recipientImage))
                                  : null,
                              child: _recipientImage.isEmpty
                                  ? const Icon(Icons.person, size: 14, color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _recipientId.isEmpty ? "Select Recipient" : _recipientName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (widget.allowRecipientSelection) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.keyboard_arrow_down, color: Colors.white70, size: 18),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (widget.allowRecipientSelection)
                      IconButton(
                        icon: const Icon(Icons.person_add_alt_1_outlined, color: Colors.white70, size: 22),
                        onPressed: _showRecipientSelector,
                      ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Colors.white70, size: 20),
                      onPressed: _loadGiftsAndWallet,
                    ),
                  ],
                ),
              ),

              GestureDetector(
                onTap: () => Get.to(() => const RefillCoin()),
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
                          "Min 10💎 • Max 3000💎 • 10💎 = +1 Intimacy",
                          style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: Colors.white, size: 18),
                    ],
                  ),
                ),
              ),

              // 4 Currency Payment Method Switcher
              SizedBox(
                height: 36,
                child: Obx(() {
                  return ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                    children: [
                      _buildCurrencyOptionChip(
                        currency: "diamond",
                        icon: "💎",
                        label: "Diamond",
                        balance: userDiamond.value,
                        vipOnly: false,
                      ),
                      _buildCurrencyOptionChip(
                        currency: "coin",
                        icon: "₹",
                        label: "Coin",
                        balance: userCoins.value,
                        vipOnly: false,
                      ),
                      _buildCurrencyOptionChip(
                        currency: "vipCoin",
                        icon: "👛",
                        label: "VIP Coin",
                        balance: userVipCoins.value,
                        vipOnly: true,
                      ),
                      _buildCurrencyOptionChip(
                        currency: "vipStar",
                        icon: "⭐",
                        label: "VIP Star",
                        balance: userVipStars.value,
                        vipOnly: true,
                      ),
                    ],
                  );
                }),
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
                          if (gifts.isEmpty) {
                            Fluttertoast.showToast(msg: "No gifts available in this category");
                            return;
                          }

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

                          if ((_selectedCurrency == "vipCoin" || _selectedCurrency == "vipStar") && !_isVipUser) {
                            Fluttertoast.showToast(
                              msg: "Only VIP users can gift using VIP Coins or VIP Stars!",
                              backgroundColor: Colors.deepOrange,
                              textColor: Colors.white,
                            );
                            return;
                          }

                          final int costNeeded = gift.costInCurrency(_selectedCurrency, _selectedMultiplier);
                          if (costNeeded > 0) {
                            bool hasBalance = true;
                            if (_selectedCurrency == "diamond") {
                              hasBalance = userDiamond.value >= costNeeded;
                            } else if (_selectedCurrency == "coin") {
                              hasBalance = userCoins.value >= costNeeded;
                            } else if (_selectedCurrency == "vipCoin") {
                              hasBalance = userVipCoins.value >= costNeeded;
                            } else if (_selectedCurrency == "vipStar") {
                              hasBalance = userVipStars.value >= costNeeded;
                            }

                            if (!hasBalance) {
                              if (_selectedCurrency == "diamond" || _selectedCurrency == "coin") {
                                Get.to(() => const RefillCoin());
                              }
                              Get.snackbar(
                                "Insufficient Balance",
                                "Need $costNeeded ${_currencyBadgeIcon(_selectedCurrency)} to send this gift!",
                                backgroundColor: Colors.redAccent.withOpacity(0.85),
                                colorText: Colors.white,
                              );
                              return;
                            }

                            if (_selectedCurrency == "diamond") {
                              userDiamond.value -= costNeeded;
                              getstorage.write("userDiamond", userDiamond.value);
                            } else if (_selectedCurrency == "coin") {
                              userCoins.value -= costNeeded;
                              getstorage.write("UserCoins", userCoins.value);
                            } else if (_selectedCurrency == "vipCoin") {
                              userVipCoins.value -= costNeeded;
                            } else if (_selectedCurrency == "vipStar") {
                              userVipStars.value -= costNeeded;
                            }
                          }

                          widget.onSendGift(
                            gift.withCurrency(_selectedCurrency),
                            _recipientId,
                            _recipientName,
                            _recipientImage,
                            _selectedMultiplier,
                          );

                          Get.back();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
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
    if (gifts.isEmpty) {
      return Center(
        child: Text(
          _selectedTab == 0 ? "No free/backpack gifts unlocked yet." : "No gifts in this category.",
          style: const TextStyle(color: Colors.white54, fontSize: 13),
        ),
      );
    }
    final safeIdx = _selectedGiftIndex.clamp(0, gifts.length - 1);
    final currIcon = _currencyBadgeIcon(_selectedCurrency);
    return GridView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.74,
      ),
      itemCount: gifts.length,
      itemBuilder: (context, index) {
        var gift = gifts[index];
        bool isSelected = safeIdx == index;
        bool hasAnim = gift.animation.isNotEmpty;
        final int unitCost = gift.costInCurrency(_selectedCurrency, 1);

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
                            Text(currIcon, style: const TextStyle(fontSize: 9)),
                            const SizedBox(width: 2),
                            Text(
                              "$unitCost",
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
