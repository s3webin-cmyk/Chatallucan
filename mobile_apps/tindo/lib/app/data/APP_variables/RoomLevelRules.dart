class RoomLevelRules {
  static const int maxSeatsCap = 30;
  static const int normalMaxSeatsCap = 10;

  static const List<Map<String, dynamic>> roomPremiumPlans = [
    {"key": "day", "label": "Daily Room Premium", "sub": "Unlocks 15 & 25 Mics (1 Day)", "diamonds": 50, "days": 1},
    {"key": "week", "label": "Weekly Room Premium", "sub": "Unlocks 15 & 25 Mics (7 Days)", "diamonds": 300, "days": 7},
    {"key": "month", "label": "Monthly Room Premium", "sub": "Unlocks 15 & 25 Mics (30 Days)", "diamonds": 700, "days": 30},
  ];

  static const Map<String, int> roomEnterPermissionLevels = {
    "Everyone": 0,
    "Followers Only": 1,
    "VIP Only": 1,
    "Non-VIP Only": 1,
    "Girls Only": 1,
    "Request to Enter": 1,
  };

  static const Map<String, int> micPermissionLevels = {
    "Everyone": 1,
    "Followers Only": 1,
    "Invite Only": 1,
    "Admin & Host Only": 1,
  };

  static const List<Map<String, String>> roomModes = [
    {"key": "chat", "label": "Chat", "description": "Standard live voice chat room"},
    {"key": "music", "label": "Music", "description": "Play room music live (Host/Admin only)"},
    {"key": "videoRoom", "label": "Video Room", "description": "Watch YouTube or video together (Paid Video entry)"},
    {"key": "truthDare", "label": "Truth & Dare", "description": "Interactive Truth & Dare party stage"},
    {"key": "pk", "label": "PK", "description": "Competitive live PK gift battle (Host/Admin only)"},
  ];

  static int maxMicsForLevel(int roomLevel, {int vipLevel = 0, bool hasRoomPremium = false}) {
    int maxMics = normalMaxSeatsCap;
    if (vipLevel >= 10) {
      maxMics = maxSeatsCap;
    } else if (vipLevel >= 5) {
      maxMics = 25;
    } else if (vipLevel >= 2) {
      maxMics = 20;
    } else if (vipLevel == 1) {
      maxMics = 15;
    }
    if (hasRoomPremium && maxMics < 25) {
      maxMics = 25;
    }
    if (roomLevel >= 4 && maxMics < 10) maxMics = 10;
    return maxMics.clamp(1, maxSeatsCap);
  }

  static int maxAdminsForVip(int vipLevel) {
    if (vipLevel <= 0) return 10;
    return (10 + vipLevel * 2).clamp(12, 25);
  }

  static int roomThemeLimitForVip(int vipLevel, int roomLevel) {
    if (vipLevel <= 0) return 0;
    if (vipLevel >= 10) return -1; // Unlimited
    final base = vipLevel == 1 ? 10 : 20;
    return base + ((roomLevel < 1 ? 1 : roomLevel) - 1) * 10;
  }

  static int requiredLevelForMics(int micCount) {
    final c = micCount.clamp(1, maxSeatsCap);
    if (c <= 10) return 1;
    if (c <= 15) return 2;
    if (c <= 25) return 3;
    return 4;
  }

  static int requiredLevelForEnterPermission(String permission) {
    final lower = permission.trim().toLowerCase();
    for (final entry in roomEnterPermissionLevels.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return 0;
  }

  static int requiredLevelForMicPermission(String permission) {
    final lower = permission.trim().toLowerCase();
    for (final entry in micPermissionLevels.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return 1;
  }

  static String modeLabel(String mode) {
    final lower = mode.trim().toLowerCase();
    for (final m in roomModes) {
      if (m["key"]!.toLowerCase() == lower) return m["label"]!;
    }
    return "Chat";
  }
}
