import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:ui' as ui;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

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
  int _selectedTab = 0; // 0=Dice & Games (Image 3), 1=Emojis (Image 4), 2=VIP Special (Image 4)

  // Tab 1: Game & Interactive Emojis (Image 3: Dice, Hand, Clock, 123)
  final List<String> _gameEmojis = [
    "🎲",
    "✌️",
    "⏰",
    "🔢",
    "🎯",
    "🎰",
    "🕹️",
    "🎱",
    "🪙",
    "🎳",
  ];

  // Tab 2: Regular Facial Emojis (Image 4)
  final List<String> _expressionEmojis = [
    "😘",
    "😚",
    "😍",
    "😎",
    "😚",
    "😲",
    "👳",
    "😤",
    "😱",
    "😂",
    "🥳",
    "🤩",
    "😈",
    "🔥",
    "💯",
    "🌹",
    "💖",
    "🥺",
    "🤘",
    "🤮",
    "😴",
    "🤔",
    "😵",
    "😇",
  ];

  // Tab 3: Special VIP Emojis (Image 4 - Only VIP >= 5 can send)
  final List<String> _vipEmojis = [
    "👑",
    "👏",
    "🙌",
    "🤝",
    "🙏",
    "👋",
    "💪",
    "💎",
    "🏆",
    "✨",
    "🌟",
    "🥂",
    "🍾",
    "🦁",
    "🐯",
    "🦅",
    "🚀",
    "🏎️",
    "🏰",
    "🏵️",
  ];

  List<String> get _currentList {
    if (_selectedTab == 0) return _gameEmojis;
    if (_selectedTab == 2) return _vipEmojis;
    return _expressionEmojis;
  }

  void _onEmojiTapped(String emoji) {
    if (_selectedTab == 2) {
      // Check VIP Level (Image 4: "Only VIP>=5 user can send this emoji")
      int vipLevel = userVipLevel.value;
      bool isVipUser = isVip.value;
      bool isAdmin = isAppAdmin.value || (getstorage.read("isAppAdmin") == true);

      if (!isAdmin && (!isVipUser || vipLevel < 5)) {
        Fluttertoast.showToast(
          msg: "Only VIP>=5 user can send this emoji",
          toastLength: Toast.LENGTH_SHORT,
          gravity: ToastGravity.CENTER,
          backgroundColor: Colors.white,
          textColor: Colors.black87,
          fontSize: 15.0,
        );
        return;
      }
    }

    widget.onSelectEmoji(emoji);
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    var items = _currentList;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          height: 340 + bottomInset,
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
                // Drag handle
                Container(
                  height: 4,
                  width: 38,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 10),

                // Emoji Grid matching Image 3 & 4
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      childAspectRatio: 1.0,
                    ),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      var emoji = items[index];
                      return GestureDetector(
                        onTap: () => _onEmojiTapped(emoji),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.04),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.06)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            emoji,
                            style: TextStyle(fontSize: _selectedTab == 0 ? 46 : 38),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Bottom Category Tabs matching Image 3 & 4 (Dice, Emojis, VIP Clapping)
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
                      const SizedBox(width: 32),
                      _buildTab(1, "😃"),
                      const SizedBox(width: 32),
                      _buildTab(2, "👏"),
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
                color: const Color(0xFF29B6F6), // Bright cyan/blue underline like Image 3 & 4
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ],
      ),
    );
  }
}
