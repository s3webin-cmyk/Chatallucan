class RoomLevelRules {
  static const int maxSeatsCap = 10;

  static const Map<String, int> roomEnterPermissionLevels = {
    "Everyone": 1,
    "Followers Only": 2,
    "VIP Only": 3,
    "Request to Enter": 4,
  };

  static const Map<String, int> micPermissionLevels = {
    "Everyone": 1,
    "Followers Only": 2,
    "Invite Only": 3,
    "Admin & Host Only": 4,
  };

  static const List<Map<String, String>> roomModes = [
    {"key": "chat", "label": "Chat", "description": "Standard live voice chat room"},
    {"key": "music", "label": "Music", "description": "Play room music live with synchronized track player"},
    {"key": "videoRoom", "label": "Video Room", "description": "Watch YouTube or video together in theater mode"},
    {"key": "truthDare", "label": "Truth & Dare", "description": "Interactive Truth & Dare party stage"},
    {"key": "pk", "label": "PK", "description": "Competitive live PK gift battle"},
  ];

  static int maxMicsForLevel(int roomLevel) {
    if (roomLevel >= 4) return 10;
    if (roomLevel == 3) return 8;
    if (roomLevel == 2) return 6;
    return 4;
  }

  static int requiredLevelForMics(int micCount) {
    final c = micCount.clamp(1, maxSeatsCap);
    if (c <= 4) return 1;
    if (c <= 6) return 2;
    if (c <= 8) return 3;
    return 4;
  }

  static int requiredLevelForEnterPermission(String permission) {
    final lower = permission.trim().toLowerCase();
    for (final entry in roomEnterPermissionLevels.entries) {
      if (entry.key.toLowerCase() == lower) return entry.value;
    }
    return 1;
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
