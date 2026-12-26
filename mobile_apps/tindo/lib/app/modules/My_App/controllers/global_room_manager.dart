import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';

class GlobalRoomManager extends GetxController {
  Rx<Widget?> activeRoom = Rx<Widget?>(null);
  RxBool isMinimized = false.obs;
  
  // Basic properties to display in the PiP
  RxString hostImage = "".obs;
  RxString roomName = "".obs;
  
  // Persistent Agora engine across minimization
  RtcEngine? activeEngine;
  String? activeChannelName;
  VoidCallback? onLeaveRoom;

  void openRoom(Widget roomWidget, {String image = "", String name = "", VoidCallback? onLeave}) {
    activeRoom.value = roomWidget;
    isMinimized.value = false;
    hostImage.value = image;
    roomName.value = name;
    onLeaveRoom = onLeave;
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
    try {
      onLeaveRoom?.call();
    } catch (_) {}
    try {
      final eng = activeEngine;
      activeEngine = null;
      activeChannelName = null;
      unawaited(releaseAgoraEngineSafely(eng));
    } catch (_) {}
    onLeaveRoom = null;
    activeRoom.value = null;
    isMinimized.value = false;
  }
}

final GlobalRoomManager globalRoomManager = Get.put(GlobalRoomManager(), permanent: true);

