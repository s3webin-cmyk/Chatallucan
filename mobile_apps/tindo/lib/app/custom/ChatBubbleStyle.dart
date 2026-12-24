import 'package:flutter/material.dart';

class ChatBubbleSpec {
  final String id;
  final String name;
  final List<Color> gradientColors;
  final Color borderColor;
  final Color textColor;
  final Color senderColor;
  final String badge;

  const ChatBubbleSpec({
    required this.id,
    required this.name,
    required this.gradientColors,
    required this.borderColor,
    this.textColor = Colors.white,
    this.senderColor = const Color(0xFFFFD54F),
    this.badge = "",
  });
}

class ChatBubbleStyle {
  static final Map<String, ChatBubbleSpec> _presets = {
    // Store Chat Bubbles
    "bubble_cyber": const ChatBubbleSpec(
      id: "bubble_cyber",
      name: "Cyber Neon Bubble",
      gradientColors: [Color(0xD90083B0), Color(0xD90D47A1)],
      borderColor: Color(0xFF00E5FF),
      senderColor: Color(0xFF84FFFF),
      badge: "⚡",
    ),
    "bubble_emerald": const ChatBubbleSpec(
      id: "bubble_emerald",
      name: "Emerald Velvet Bubble",
      gradientColors: [Color(0xD900897B), Color(0xD9004D40)],
      borderColor: Color(0xFF1DE9B6),
      senderColor: Color(0xFFA7FFEB),
      badge: "💚",
    ),
    "bubble_royal_gold": const ChatBubbleSpec(
      id: "bubble_royal_gold",
      name: "Royal Gold Bubble",
      gradientColors: [Color(0xE06D4C00), Color(0xE02D1E08)],
      borderColor: Color(0xFFFFD54F),
      senderColor: Color(0xFFFFE57F),
      badge: "👑",
    ),
    "bubble_amethyst": const ChatBubbleSpec(
      id: "bubble_amethyst",
      name: "Amethyst Mist Bubble",
      gradientColors: [Color(0xD96A1B9A), Color(0xD9311B92)],
      borderColor: Color(0xFFE040FB),
      senderColor: Color(0xFFEA80FC),
      badge: "🔮",
    ),
    "bubble_crimson": const ChatBubbleSpec(
      id: "bubble_crimson",
      name: "Crimson Velvet Bubble",
      gradientColors: [Color(0xD9B71C1C), Color(0xD94A0E1C)],
      borderColor: Color(0xFFFF5252),
      senderColor: Color(0xFFFF8A80),
      badge: "🔥",
    ),
    "bubble_sunset": const ChatBubbleSpec(
      id: "bubble_sunset",
      name: "Sunset Horizon Bubble",
      gradientColors: [Color(0xD9E65100), Color(0xD9C2185B)],
      borderColor: Color(0xFFFFAB40),
      senderColor: Color(0xFFFFD180),
      badge: "🌅",
    ),
    "bubble_diamond": const ChatBubbleSpec(
      id: "bubble_diamond",
      name: "Crystal Diamond Bubble",
      gradientColors: [Color(0xD9006064), Color(0xD91A237E)],
      borderColor: Color(0xFF84FFFF),
      senderColor: Color(0xFFB2EBF2),
      badge: "💎",
    ),
    "bubble_galaxy": const ChatBubbleSpec(
      id: "bubble_galaxy",
      name: "Cosmic Nebula Bubble",
      gradientColors: [Color(0xE0311B92), Color(0xE00D0824)],
      borderColor: Color(0xFF7C4DFF),
      senderColor: Color(0xFFB388FF),
      badge: "🌌",
    ),
    // VIP 1–16 Chat Bubbles
    "vip_bubble_1": const ChatBubbleSpec(
      id: "vip_bubble_1",
      name: "Royal Gold Bubble",
      gradientColors: [Color(0xE06D4C00), Color(0xE02A1D08)],
      borderColor: Color(0xFFFFD54F),
      senderColor: Color(0xFFFFE57F),
      badge: "✨",
    ),
    "vip_bubble_2": const ChatBubbleSpec(
      id: "vip_bubble_2",
      name: "Amber Glow Bubble",
      gradientColors: [Color(0xE08D4E00), Color(0xE04E2A00)],
      borderColor: Color(0xFFFFAB40),
      senderColor: Color(0xFFFFD180),
      badge: "⚜️",
    ),
    "vip_bubble_3": const ChatBubbleSpec(
      id: "vip_bubble_3",
      name: "Amethyst Mist Bubble",
      gradientColors: [Color(0xE06A1B9A), Color(0xE038006B)],
      borderColor: Color(0xFFE040FB),
      senderColor: Color(0xFFEA80FC),
      badge: "💜",
    ),
    "vip_bubble_4": const ChatBubbleSpec(
      id: "vip_bubble_4",
      name: "Emerald Silk Bubble",
      gradientColors: [Color(0xE000695C), Color(0xE000332C)],
      borderColor: Color(0xFF1DE9B6),
      senderColor: Color(0xFFA7FFEB),
      badge: "🐉",
    ),
    "vip_bubble_5": const ChatBubbleSpec(
      id: "vip_bubble_5",
      name: "Diamond Ice Bubble",
      gradientColors: [Color(0xE00277BD), Color(0xE001579B)],
      borderColor: Color(0xFF80D8FF),
      senderColor: Color(0xFFB3E5FC),
      badge: "💎",
    ),
    "vip_bubble_6": const ChatBubbleSpec(
      id: "vip_bubble_6",
      name: "Cyber Neon Bubble",
      gradientColors: [Color(0xE0006064), Color(0xE06A1B9A)],
      borderColor: Color(0xFF00E5FF),
      senderColor: Color(0xFF84FFFF),
      badge: "⚡",
    ),
    "vip_bubble_7": const ChatBubbleSpec(
      id: "vip_bubble_7",
      name: "Crimson Flame Bubble",
      gradientColors: [Color(0xE0BF360C), Color(0xE04E0000)],
      borderColor: Color(0xFFFF6E40),
      senderColor: Color(0xFFFFCCBC),
      badge: "🔥",
    ),
    "vip_bubble_8": const ChatBubbleSpec(
      id: "vip_bubble_8",
      name: "Ocean Abyss Bubble",
      gradientColors: [Color(0xE001579B), Color(0xE0002F6C)],
      borderColor: Color(0xFF40C4FF),
      senderColor: Color(0xFF80D8FF),
      badge: "🌊",
    ),
    "vip_bubble_9": const ChatBubbleSpec(
      id: "vip_bubble_9",
      name: "Frost Crystal Bubble",
      gradientColors: [Color(0xE000838F), Color(0xE01A237E)],
      borderColor: Color(0xFF84FFFF),
      senderColor: Color(0xFFE0F7FA),
      badge: "❄️",
    ),
    "vip_bubble_10": const ChatBubbleSpec(
      id: "vip_bubble_10",
      name: "Astral Galaxy Bubble",
      gradientColors: [Color(0xE04527A0), Color(0xE012005E)],
      borderColor: Color(0xFFB388FF),
      senderColor: Color(0xFFD1C4E9),
      badge: "🪐",
    ),
    "vip_bubble_11": const ChatBubbleSpec(
      id: "vip_bubble_11",
      name: "Seraph Halo Bubble",
      gradientColors: [Color(0xE0F57F17), Color(0xE05D4037)],
      borderColor: Color(0xFFFFD54F),
      senderColor: Color(0xFFFFF9C4),
      badge: "🪽",
    ),
    "vip_bubble_12": const ChatBubbleSpec(
      id: "vip_bubble_12",
      name: "Emperor Velvet Bubble",
      gradientColors: [Color(0xE0311B92), Color(0xE04A148C)],
      borderColor: Color(0xFFFFD700),
      senderColor: Color(0xFFFFE57F),
      badge: "🏛️",
    ),
    "vip_bubble_13": const ChatBubbleSpec(
      id: "vip_bubble_13",
      name: "Titan Lightning Bubble",
      gradientColors: [Color(0xE0283593), Color(0xE00D47A1)],
      borderColor: Color(0xFFFFEA00),
      senderColor: Color(0xFFFFFF8D),
      badge: "⚡",
    ),
    "vip_bubble_14": const ChatBubbleSpec(
      id: "vip_bubble_14",
      name: "Obsidian Ruby Bubble",
      gradientColors: [Color(0xE8212121), Color(0xE85C0011)],
      borderColor: Color(0xFFFF1744),
      senderColor: Color(0xFFFF8A80),
      badge: "🖤",
    ),
    "vip_bubble_15": const ChatBubbleSpec(
      id: "vip_bubble_15",
      name: "Celestial Prismatic Bubble",
      gradientColors: [Color(0xE06200EA), Color(0xE000838F)],
      borderColor: Color(0xFF00E5FF),
      senderColor: Color(0xFFA7FFEB),
      badge: "🌟",
    ),
    "vip_bubble_16": const ChatBubbleSpec(
      id: "vip_bubble_16",
      name: "Supreme Sovereign Bubble",
      gradientColors: [Color(0xE8795500), Color(0xE82A1400)],
      borderColor: Color(0xFFFFE082),
      senderColor: Color(0xFFFFF8E1),
      badge: "🔱",
    ),
  };

  static final Map<String, ChatBubbleSpec> _dynamicSpecs = {};

  static void registerDynamicBubbles(List<dynamic> bubbles) {
    for (final item in bubbles) {
      if (item is! Map) continue;
      final id = (item["id"] ?? item["key"] ?? "").toString().trim();
      if (id.isEmpty) continue;
      final c1 = _parseHexColor(item["primaryColor"], const Color(0xFF00E5FF));
      final c2 = _parseHexColor(item["secondaryColor"], const Color(0xFF2979FF));
      final border = _parseHexColor(item["borderColor"], c1);
      final text = _parseHexColor(item["textColor"], Colors.white);
      _dynamicSpecs[id] = ChatBubbleSpec(
        id: id,
        name: (item["name"] ?? id).toString(),
        gradientColors: [c1.withOpacity(0.85), c2.withOpacity(0.88)],
        borderColor: border,
        textColor: text,
        senderColor: border,
        badge: "💬",
      );
    }
  }

  static Color _parseHexColor(dynamic raw, Color fallback) {
    if (raw == null) return fallback;
    final s = raw.toString().trim();
    if (s.isEmpty) return fallback;
    final parsed = int.tryParse(s);
    if (parsed != null) return Color(parsed);
    return fallback;
  }

  static ChatBubbleSpec? resolve(String? bubbleId) {
    final key = (bubbleId ?? "").toString().trim();
    if (key.isEmpty || key == "null") return null;
    if (_presets.containsKey(key)) return _presets[key];
    if (_dynamicSpecs.containsKey(key)) return _dynamicSpecs[key];

    if (key.startsWith("vip_bubble_")) {
      final lvl = int.tryParse(key.replaceFirst("vip_bubble_", "")) ?? 1;
      return _presets["vip_bubble_${lvl.clamp(1, 16)}"];
    }
    return ChatBubbleSpec(
      id: key,
      name: key,
      gradientColors: const [Color(0xD94527A0), Color(0xD91A237E)],
      borderColor: const Color(0xFFFFD54F),
      senderColor: const Color(0xFFFFE57F),
      badge: "💬",
    );
  }

  static BoxDecoration roomDecoration(String? bubbleId) {
    final spec = resolve(bubbleId);
    if (spec == null) {
      return BoxDecoration(
        color: Colors.black.withOpacity(0.68),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.22), width: 0.9),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      );
    }
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: spec.gradientColors,
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: spec.borderColor.withOpacity(0.9), width: 1.2),
      boxShadow: [
        BoxShadow(
          color: spec.borderColor.withOpacity(0.28),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  static BoxDecoration? dmDecoration(String? bubbleId, {required bool isSender}) {
    final spec = resolve(bubbleId);
    if (spec == null) return null;
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: spec.gradientColors,
      ),
      borderRadius: BorderRadius.only(
        topLeft: const Radius.circular(15),
        topRight: const Radius.circular(15),
        bottomLeft: Radius.circular(isSender ? 15 : 2),
        bottomRight: Radius.circular(isSender ? 2 : 15),
      ),
      border: Border.all(color: spec.borderColor.withOpacity(0.9), width: 1.3),
      boxShadow: [
        BoxShadow(
          color: spec.borderColor.withOpacity(0.24),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }
}
