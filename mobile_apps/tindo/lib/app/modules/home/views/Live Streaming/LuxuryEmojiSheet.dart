import 'dart:convert';
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class RoomEmojiItem {
  final String id;
  final String character;
  final String name;
  final String category;
  final String image;
  final String animationType;
  final bool isFree;
  final int coin;
  final int unlockLevel;
  final int minVipLevel;

  const RoomEmojiItem({
    required this.id,
    required this.character,
    required this.name,
    required this.category,
    this.image = "",
    this.animationType = "none",
    this.isFree = true,
    this.coin = 0,
    this.unlockLevel = 1,
    this.minVipLevel = 0,
  });

  factory RoomEmojiItem.fromJson(Map<String, dynamic> j) {
    return RoomEmojiItem(
      id: (j['_id'] ?? j['key'] ?? '').toString(),
      character: (j['character'] ?? '').toString(),
      name: (j['name'] ?? 'Emoji').toString(),
      category: (j['category'] ?? 'expression').toString().toLowerCase(),
      image: (j['image'] ?? '').toString(),
      animationType: (j['animationType'] ?? 'none').toString(),
      isFree: j['isFree'] is bool ? j['isFree'] : true,
      coin: int.tryParse((j['coin'] ?? 0).toString()) ?? 0,
      unlockLevel: int.tryParse((j['unlockLevel'] ?? 1).toString()) ?? 1,
      minVipLevel: int.tryParse((j['minVipLevel'] ?? 0).toString()) ?? 0,
    );
  }
}

class LuxuryEmojiSheet extends StatefulWidget {
  final Function(String emoji) onSelectEmoji;

  const LuxuryEmojiSheet({Key? key, required this.onSelectEmoji}) : super(key: key);

  static void show(BuildContext context, {required Function(String emoji) onSelectEmoji}) {
    Get.bottomSheet(
      LuxuryEmojiSheet(onSelectEmoji: onSelectEmoji),
      backgroundColor: Colors.transparent,
      isScrollControlled: false,
    );
  }

  @override
  State<LuxuryEmojiSheet> createState() => _LuxuryEmojiSheetState();
}

class _LuxuryEmojiSheetState extends State<LuxuryEmojiSheet> {
  static const String _cacheKey = "cached_room_emojis_v1";
  int _selectedTab = 0; // 0=game, 1=expression, 2=vip, 3=party

  List<RoomEmojiItem> _emojis = [];
  bool _loading = false;

  static const List<String> _fallbackGames = ["🎲", "✌️", "⏰", "🔢", "🎯", "🎰", "🕹️", "🎱", "🪙", "🎳"];
  static const List<String> _fallbackExpressions = [
    "😘", "😚", "😍", "😎", "🤩", "😲", "👳", "😤", "😱", "😂", "🥳", "😉",
    "😈", "🔥", "💯", "🌹", "💖", "🥺", "🤘", "🤮", "😴", "🤔", "😵", "😇"
  ];
  static const List<String> _fallbackVip = [
    "👑", "👏", "🙌", "🤝", "🙏", "👋", "💪", "💎", "🏆", "✨",
    "🌟", "🥂", "🍾", "🦁", "🐯", "🦅", "🚀", "🏎️", "🏰", "🏵️"
  ];

  @override
  void initState() {
    super.initState();
    _loadCached();
    _fetchLiveEmojis();
  }

  void _loadCached() {
    try {
      final raw = getstorage.read(_cacheKey);
      if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _emojis = decoded
              .whereType<Map>()
              .map((m) => RoomEmojiItem.fromJson(Map<String, dynamic>.from(m)))
              .toList();
          return;
        }
      }
    } catch (_) {}
    _emojis = [
      ..._fallbackGames.asMap().entries.map((e) => RoomEmojiItem(id: "g_${e.key}", character: e.value, name: "Game", category: "game")),
      ..._fallbackExpressions.asMap().entries.map((e) => RoomEmojiItem(id: "e_${e.key}", character: e.value, name: "Expr", category: "expression")),
      ..._fallbackVip.asMap().entries.map((e) => RoomEmojiItem(id: "v_${e.key}", character: e.value, name: "VIP", category: "vip", minVipLevel: 5)),
    ];
  }

  Future<void> _fetchLiveEmojis() async {
    if (mounted) setState(() => _loading = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}emoji"),
        headers: {"key": Constant.SECRET_KEY},
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['status'] == true && data['emojis'] is List) {
          final rawList = (data['emojis'] as List).whereType<Map>().toList();
          getstorage.write(_cacheKey, jsonEncode(rawList));
          if (!mounted) return;
          setState(() {
            _emojis = rawList.map((m) => RoomEmojiItem.fromJson(Map<String, dynamic>.from(m))).toList();
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hasPartyTab => _emojis.any((e) => e.category == "party");

  List<RoomEmojiItem> get _currentList {
    final targetCat = _selectedTab == 0
        ? "game"
        : _selectedTab == 1
            ? "expression"
            : _selectedTab == 2
                ? "vip"
                : "party";
    return _emojis.where((e) => e.category == targetCat).toList();
  }

  bool _isLocked(RoomEmojiItem item) {
    final isAdmin = isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
    if (isAdmin) return false;
    if (item.unlockLevel > 1 && userLevel.value < item.unlockLevel) return true;
    if (item.minVipLevel > 0 && (!isVip.value || userVipLevel.value < item.minVipLevel)) return true;
    return false;
  }

  void _onEmojiTapped(RoomEmojiItem item) {
    final isAdmin = isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
    if (!isAdmin) {
      if (item.unlockLevel > 1 && userLevel.value < item.unlockLevel) {
        Fluttertoast.showToast(
          msg: "Reach User Level ${item.unlockLevel} to unlock ${item.name}!",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          backgroundColor: Colors.deepOrange,
          textColor: Colors.white,
        );
        return;
      }
      if (item.minVipLevel > 0 && (!isVip.value || userVipLevel.value < item.minVipLevel)) {
        Fluttertoast.showToast(
          msg: "Only VIP>=${item.minVipLevel} user can send this emoji",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          backgroundColor: Colors.white,
          textColor: Colors.black87,
          fontSize: 15.0,
        );
        return;
      }
    }

    final valueToSend = item.character.isNotEmpty
        ? item.character
        : (item.image.isNotEmpty ? Constant.resolveImage(item.image) : "✨");
    widget.onSelectEmoji(valueToSend);
    Get.back();
  }

  Widget _buildEmojiVisual(RoomEmojiItem item) {
    if (item.image.isNotEmpty) {
      final url = Constant.resolveImage(item.image);
      if (item.animationType == "lottie" || item.image.toLowerCase().endsWith(".json")) {
        return Padding(
          padding: const EdgeInsets.all(6),
          child: Lottie.network(url, fit: BoxFit.contain, repeat: true, errorBuilder: (_, __, ___) {
            return Text(item.character.isNotEmpty ? item.character : "✨", style: const TextStyle(fontSize: 34));
          }),
        );
      }
      return Padding(
        padding: const EdgeInsets.all(6),
        child: CachedNetworkImage(
          imageUrl: url,
          fit: BoxFit.contain,
          errorWidget: (_, __, ___) => Text(item.character.isNotEmpty ? item.character : "✨", style: const TextStyle(fontSize: 34)),
        ),
      );
    }
    return Text(
      item.character.isNotEmpty ? item.character : "😊",
      style: TextStyle(fontSize: _selectedTab == 0 ? 44 : 36),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _currentList;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 350 + bottomInset,
          decoration: BoxDecoration(
            color: const Color(0xFF161326).withOpacity(0.96),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: SafeArea(
            top: false,
            bottom: true,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      height: 4,
                      width: 38,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    if (_loading) ...[
                      const SizedBox(width: 10),
                      const SizedBox(width: 10, height: 10, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white54)),
                    ]
                  ],
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: items.isEmpty
                      ? const Center(child: Text("No emojis in this category", style: TextStyle(color: Colors.white54)))
                      : GridView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 14,
                            crossAxisSpacing: 14,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: items.length,
                          itemBuilder: (context, index) {
                            final item = items[index];
                            final locked = _isLocked(item);
                            return GestureDetector(
                              onTap: () => _onEmojiTapped(item),
                              child: Stack(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(locked ? 0.02 : 0.05),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: Colors.white.withOpacity(locked ? 0.04 : 0.08)),
                                    ),
                                    alignment: Alignment.center,
                                    child: Opacity(
                                      opacity: locked ? 0.45 : 1.0,
                                      child: _buildEmojiVisual(item),
                                    ),
                                  ),
                                  if (locked)
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: Colors.black87,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: Colors.amber, width: 0.6),
                                        ),
                                        child: Text(
                                          item.minVipLevel > 0 ? "VIP${item.minVipLevel}" : "Lv.${item.unlockLevel}",
                                          style: const TextStyle(color: Colors.amber, fontSize: 7.5, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                ),

                Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    border: const Border(top: BorderSide(color: Colors.white10)),
                  ),
                  child: Row(
                    children: [
                      _buildTab(0, "🎲"),
                      const SizedBox(width: 28),
                      _buildTab(1, "😃"),
                      const SizedBox(width: 28),
                      _buildTab(2, "👏"),
                      if (_hasPartyTab) ...[
                        const SizedBox(width: 28),
                        _buildTab(3, "🎉"),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTab(int index, String iconText) {
    bool isSelected = _selectedTab == index;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => setState(() => _selectedTab = index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            iconText,
            style: TextStyle(
              fontSize: 22,
              color: isSelected ? Colors.white : Colors.white54,
            ),
          ),
          const SizedBox(height: 3),
          if (isSelected)
            Container(
              height: 2.5,
              width: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF29B6F6),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
