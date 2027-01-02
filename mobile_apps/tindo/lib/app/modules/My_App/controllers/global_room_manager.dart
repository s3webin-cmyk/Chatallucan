import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';

class GlobalRoomManager extends GetxController {
  Rx<Widget?> activeRoom = Rx<Widget?>(null);
  RxBool isMinimized = false.obs;
  String? activeRoomId;
  
  // Basic properties to display in the PiP
  RxString roomImage = "".obs;
  RxString hostImage = "".obs;
  RxString roomName = "".obs;
  String? _pendingRoomImage;
  String? _pendingHostImage;
  
  // Persistent Agora engine across minimization
  RtcEngine? activeEngine;
  String? activeChannelName;
  VoidCallback? onLeaveRoom;
  bool _isClosingRoom = false;

  void setRoomImage(String? roomImg, {String? hostImg}) {
    final cleanRoom = (roomImg ?? "").trim();
    final cleanHost = (hostImg ?? "").trim();
    if (cleanRoom.isNotEmpty && cleanRoom != "null") {
      roomImage.value = cleanRoom;
      _pendingRoomImage = cleanRoom;
    }
    if (cleanHost.isNotEmpty && cleanHost != "null") {
      hostImage.value = cleanHost;
      _pendingHostImage = cleanHost;
    } else if (cleanRoom.isNotEmpty && cleanRoom != "null" && hostImage.value.trim().isEmpty) {
      hostImage.value = cleanRoom;
    }
  }

  void openRoom(Widget roomWidget, {String image = "", String name = "", String? roomId, VoidCallback? onLeave}) {
    final bool isSwitchingRoom = activeRoom.value != null &&
        !identical(activeRoom.value, roomWidget) &&
        (roomId == null || activeRoomId == null || roomId != activeRoomId);
    if (isSwitchingRoom) {
      // Tear down any previously minimized/active room & its Agora engine before opening another room
      closeRoom();
    }
    activeRoom.value = roomWidget;
    isMinimized.value = false;

    String extractedHostImg = "";
    String extractedRoomId = (roomId ?? "").trim();
    try {
      final dynamic w = roomWidget;
      final dynamic liveHostImg = w.liveHostImage;
      if (liveHostImg != null && liveHostImg.toString().trim().isNotEmpty && liveHostImg.toString().trim() != "null") {
        extractedHostImg = liveHostImg.toString().trim();
      } else {
        final dynamic adminImg = w.adminImage;
        if (adminImg != null && adminImg.toString().trim().isNotEmpty && adminImg.toString().trim() != "null") {
          extractedHostImg = adminImg.toString().trim();
        }
      }
      if (extractedRoomId.isEmpty) {
        final dynamic mongoId = w.mongoID;
        final dynamic liveRoomId = w.liveRoomId;
        if (mongoId != null && mongoId.toString().trim().isNotEmpty && mongoId.toString().trim() != "room_mongo_id") {
          extractedRoomId = mongoId.toString().trim();
        } else if (liveRoomId != null && liveRoomId.toString().trim().isNotEmpty) {
          extractedRoomId = liveRoomId.toString().trim();
        }
      }
    } catch (_) {}

    final cleanImage = image.trim();
    final effectiveRoomImg = (cleanImage.isNotEmpty && cleanImage != "null")
        ? cleanImage
        : ((_pendingRoomImage ?? "").isNotEmpty ? _pendingRoomImage! : "");
    final effectiveHostImg = extractedHostImg.isNotEmpty
        ? extractedHostImg
        : ((_pendingHostImage ?? "").isNotEmpty ? _pendingHostImage! : effectiveRoomImg);

    roomImage.value = effectiveRoomImg;
    hostImage.value = effectiveHostImg;
    _pendingRoomImage = null;
    _pendingHostImage = null;
    roomName.value = name;
    if (extractedRoomId.isNotEmpty) {
      activeRoomId = extractedRoomId;
    }
    onLeaveRoom = onLeave;

    if (roomImage.value.trim().isEmpty && activeRoomId != null && activeRoomId!.isNotEmpty) {
      unawaited(fetchRoomImageIfNeeded(activeRoomId));
    }
  }

  Future<void> fetchRoomImageIfNeeded(String? roomId) async {
    final targetId = (roomId ?? activeRoomId ?? "").trim();
    if (targetId.isEmpty) return;
    try {
      final base = Constant.BASE_URL.endsWith("/")
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1)
          : Constant.BASE_URL;
      final res = await http.get(
        Uri.parse("$base/liveUser/roomProfile?liveStreamingId=${Uri.encodeComponent(targetId)}"),
        headers: AuthHeaders.headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["profile"] is Map) {
          final profile = data["profile"];
          final rImg = (profile["roomImage"] ?? "").toString().trim();
          final pImg = (profile["profileImage"] ?? "").toString().trim();
          if (rImg.isNotEmpty && rImg != "null") {
            roomImage.value = rImg;
          }
          if (pImg.isNotEmpty && pImg != "null" && hostImage.value.trim().isEmpty) {
            hostImage.value = pImg;
          }
        }
      }
    } catch (_) {}
  }

  /// Replaces only the leave callback without closing the live session (used during in-room mode transitions).
  void clearLeaveHandler({Widget? callerWidget}) {
    if (callerWidget != null && activeRoom.value != null && !identical(activeRoom.value, callerWidget)) {
      return;
    }
    onLeaveRoom = null;
  }

  void minimizeRoom() {
    isMinimized.value = true;
    if (roomImage.value.trim().isEmpty && activeRoomId != null && activeRoomId!.isNotEmpty) {
      unawaited(fetchRoomImageIfNeeded(activeRoomId));
    }
  }

  void maximizeRoom() {
    if (activeRoom.value != null) {
      isMinimized.value = false;
      Get.to(() => activeRoom.value!);
    }
  }

  void closeRoom({Widget? callerWidget}) {
    if (callerWidget != null && activeRoom.value != null && !identical(activeRoom.value, callerWidget)) {
      return;
    }
    if (_isClosingRoom) return;
    _isClosingRoom = true;
    try {
      final leaveCb = onLeaveRoom;
      onLeaveRoom = null;
      try {
        leaveCb?.call();
      } catch (_) {}
      try {
        final eng = activeEngine;
        activeEngine = null;
        activeChannelName = null;
        unawaited(releaseAgoraEngineSafely(eng));
      } catch (_) {}
      activeRoom.value = null;
      activeRoomId = null;
      roomImage.value = "";
      hostImage.value = "";
      roomName.value = "";
      isMinimized.value = false;
    } finally {
      _isClosingRoom = false;
    }
  }

  /// Safely pops the current room (and any open room dialogs/sheets) back to the previous app
  /// screen without calling `Get.offAll(() => MyApp())` (which destroys active controllers)
  /// and without ever popping the root route (which would close the Android Activity).
  void exitRoomToApp({BuildContext? context, Widget Function()? fallbackHome}) {
    try {
      final NavigatorState? nav = (context != null)
          ? Navigator.maybeOf(context, rootNavigator: false)
          : Get.key.currentState;
      if (nav != null) {
        if (nav.canPop()) {
          nav.popUntil((route) {
            if (route.isFirst) return true;
            final name = route.settings.name ?? "";
            if (name == "/" || name.toLowerCase().contains("myapp")) return true;
            return false;
          });
          return;
        }
        if (fallbackHome != null) {
          Get.offAll(fallbackHome);
        }
        return;
      }
      if (fallbackHome != null) {
        Get.offAll(fallbackHome);
      }
    } catch (_) {
      try {
        final nav = Get.key.currentState;
        if (nav != null && nav.canPop()) {
          nav.pop();
        } else if (fallbackHome != null) {
          Get.offAll(fallbackHome);
        }
      } catch (_) {}
    }
  }
}

final GlobalRoomManager globalRoomManager = Get.put(GlobalRoomManager(), permanent: true);

