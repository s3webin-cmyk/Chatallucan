import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';

class GlobalRoomManager extends GetxController {
  Rx<Widget?> activeRoom = Rx<Widget?>(null);
  RxBool isMinimized = false.obs;
  String? activeRoomId;
  
  // Basic properties to display in the PiP
  RxString hostImage = "".obs;
  RxString roomName = "".obs;
  
  // Persistent Agora engine across minimization
  RtcEngine? activeEngine;
  String? activeChannelName;
  VoidCallback? onLeaveRoom;
  bool _isClosingRoom = false;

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
    hostImage.value = image;
    roomName.value = name;
    if (roomId != null && roomId.isNotEmpty) {
      activeRoomId = roomId;
    }
    onLeaveRoom = onLeave;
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

