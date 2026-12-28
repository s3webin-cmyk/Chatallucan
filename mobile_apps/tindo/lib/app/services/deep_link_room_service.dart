import 'dart:convert';
import 'dart:developer';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/Live_UserScreen.dart';

class DeepLinkRoomService {
  static const MethodChannel _channel = MethodChannel('com.chatallucan.app/deeplink');
  static bool _initialized = false;
  static bool _isNavigating = false;
  static String? _pendingUri;
  static String? _lastHandledRoomId;
  static DateTime? _lastHandledAt;

  static Future<void> init() async {
    if (_initialized) {
      await consumePendingLinkIfReady();
      return;
    }
    _initialized = true;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onLink' && call.arguments != null) {
        final link = call.arguments.toString();
        log("DeepLinkRoomService onLink: $link");
        await handleIncomingUri(link);
      }
    });

    try {
      final initialLink = await _channel.invokeMethod<String>('getInitialLink');
      if (initialLink != null && initialLink.isNotEmpty) {
        log("DeepLinkRoomService initialLink: $initialLink");
        await handleIncomingUri(initialLink);
      }
    } catch (e) {
      log("DeepLinkRoomService getInitialLink error: $e");
    }
  }

  static Future<void> consumePendingLinkIfReady() async {
    if (_pendingUri == null || _pendingUri!.isEmpty) return;
    if (userID.isEmpty) return;
    final pending = _pendingUri!;
    _pendingUri = null;
    await handleIncomingUri(pending, bypassDebounce: true);
  }

  static String? extractRoomId(String text) {
    final reg = RegExp(r'(?:live|room)/([a-zA-Z0-9_-]+)', caseSensitive: false);
    final match = reg.firstMatch(text);
    if (match != null && match.groupCount >= 1) {
      final id = match.group(1);
      if (id != null && id.isNotEmpty && id.toLowerCase() != 'live') {
        return id;
      }
    }
    return null;
  }

  static bool isRoomInviteMessage(String msg) {
    final lower = msg.toLowerCase();
    return lower.contains("chatallucan.com/live/") ||
        lower.contains("chatallucan.com/room/") ||
        lower.contains("chatallucan://live/") ||
        lower.contains("chatallucan://room/");
  }

  /// Strips raw URLs & pointer arrows so chat cards display a clean invite title without visible links.
  static String formatRoomInviteDisplayText(String msg) {
    var cleaned = msg
        .replaceAll(RegExp(r'https?:\/\/\S+|chatallucan:\/\/\S+', caseSensitive: false), '')
        .replaceAll(RegExp(r'(?:👉\s*|Tap to join:\s*)+$', multiLine: true), '')
        .replaceAll('👉', '')
        .replaceAll('Tap to join:', '')
        .trim();
    if (cleaned.isEmpty) {
      return "🎉 Come join my live voice & party room!";
    }
    return cleaned;
  }

  static Future<void> handleIncomingUri(String uriString, {bool bypassDebounce = false}) async {
    final roomId = extractRoomId(uriString);
    if (roomId == null || roomId.isEmpty) return;

    // On cold start from external apps (WhatsApp, browser), hold the deep link until login/session finishes.
    if (userID.isEmpty || getstorage.read('login') != true) {
      _pendingUri = uriString;
      log("DeepLinkRoomService queued pending link until session is ready: $roomId");
      return;
    }

    final now = DateTime.now();
    if (!bypassDebounce &&
        _lastHandledRoomId == roomId &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!).inSeconds < 2) {
      return;
    }
    _lastHandledRoomId = roomId;
    _lastHandledAt = now;

    await joinLiveRoomById(roomId);
  }

  static Future<void> joinLiveRoomById(String roomId) async {
    if (_isNavigating) return;
    _isNavigating = true;
    try {
      final verified18 = await AgeVerificationDialog.ensureVerified();
      if (!verified18) return;

      Fluttertoast.showToast(msg: "Connecting to live room...");
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/getLiveRoom?liveStreamingId=$roomId"),
        headers: {"key": Constant.SECRET_KEY},
      ).timeout(const Duration(seconds: 15));

      Map<String, dynamic>? roomData;
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res["status"] == true && res["liveUser"] != null) {
          roomData = Map<String, dynamic>.from(res["liveUser"]);
        }
      }

      if (roomData == null) {
        Fluttertoast.showToast(
          msg: "This live room has ended",
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
        return;
      }

      final hostId = (roomData['userId'] ?? roomData['_id'] ?? "host_id").toString();
      final bool isMeHost = hostId == userID;
      final ClientRoleType role = isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience;

      final bool isVideoRoom = roomData['isVideoRoom'] == true || roomData['liveType'] == 'videoRoom';
      final bool isAudioRoom = roomData['isAudioLive'] == true || roomData['liveType'] == 'audio' || roomData['type'] == 2;
      final bool isMultiLive = roomData['isMultiLive'] == true || roomData['type'] == 1;
      final String? effectiveTitle = (roomData['roomName'] != null && roomData['roomName'].toString().trim().isNotEmpty)
          ? roomData['roomName'].toString().trim()
          : roomData['roomTitle']?.toString();
      final String? effectiveRoomNumber = roomData['roomNumber']?.toString();

      if (isVideoRoom) {
        Get.to(() => VideoRoomScreen(
          token: (roomData!['token'] ?? "").toString(),
          liveRoomId: (roomData['liveStreamingId'] ?? roomData['_id'] ?? roomId).toString(),
          channelName: (roomData['channel'] ?? "room_${roomData['name']}").toString(),
          liveHostId: hostId,
          clientRole: role,
          mongoID: (roomData['_id'] ?? roomId).toString(),
          liveHostName: (roomData['name'] ?? roomData['hostName'])?.toString(),
          liveHostImage: (roomData['image'] ?? roomData['profileImage'] ?? roomData['avatar'])?.toString(),
          adminId: roomData['adminId']?.toString(),
          adminName: roomData['adminName']?.toString(),
          adminImage: roomData['adminImage']?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      } else if (isAudioRoom) {
        Get.to(() => AudioLiveScreen(
          token: (roomData!['token'] ?? "").toString(),
          liveRoomId: (roomData['liveStreamingId'] ?? roomData['_id'] ?? roomId).toString(),
          channelName: (roomData['channel'] ?? "room_${roomData['name']}").toString(),
          liveHostId: hostId,
          clientRole: role,
          mongoID: (roomData['_id'] ?? roomId).toString(),
          liveHostName: (roomData['name'] ?? roomData['hostName'])?.toString(),
          liveHostImage: (roomData['image'] ?? roomData['profileImage'] ?? roomData['avatar'])?.toString(),
          backgroundSkin: (roomData['roomSkin'] ?? roomData['backgroundSkin'])?.toString(),
          adminId: roomData['adminId']?.toString(),
          adminName: roomData['adminName']?.toString(),
          adminImage: roomData['adminImage']?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      } else {
        Get.to(() => LiveUserScreen(
          token: (roomData!['token'] ?? "").toString(),
          liveRoomId: (roomData['liveStreamingId'] ?? roomData['_id'] ?? roomId).toString(),
          channelName: (roomData['channel'] ?? "room_${roomData['name']}").toString(),
          liveHostId: hostId,
          clientRole: role,
          mongoID: (roomData['_id'] ?? roomId).toString(),
          isMultiLive: isMultiLive,
          liveHostName: (roomData['name'] ?? roomData['hostName'])?.toString(),
          liveHostImage: (roomData['image'] ?? roomData['profileImage'] ?? roomData['avatar'])?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      }
    } catch (e) {
      log("DeepLinkRoomService joinLiveRoomById error: $e");
      Fluttertoast.showToast(
        msg: "Unable to join room. It may have ended.",
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
      );
    } finally {
      _isNavigating = false;
    }
  }
}
