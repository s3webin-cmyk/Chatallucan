import 'dart:convert';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/Live_UserScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';

class FollowRoomHelper {
  /// Finds any active live room the target user is hosting, seated in, or visiting, and navigates straight there.
  static Future<void> joinFollowedUserRoom(
    BuildContext context, {
    required String targetUserId,
    String? targetUserName,
  }) async {
    if (targetUserId.trim().isEmpty) return;

    final verified18 = await AgeVerificationDialog.ensureVerified();
    if (!verified18) return;

    try {
      final res = await http
          .get(
            Uri.parse("${Constant.BASE_URL}liveUser/findUserRoom?userId=${Uri.encodeComponent(targetUserId.trim())}"),
            headers: {"key": Constant.SECRET_KEY},
          )
          .timeout(const Duration(seconds: 7));

      if (res.statusCode != 200) {
        Fluttertoast.showToast(msg: "Could not check user's live status");
        return;
      }

      final data = jsonDecode(res.body);
      if (data["isLive"] != true || data["liveUser"] == null) {
        Fluttertoast.showToast(
          msg: "${targetUserName ?? 'User'} is not in any live room right now.",
          backgroundColor: Colors.black87,
          textColor: Colors.white,
        );
        return;
      }

      final room = Map<String, dynamic>.from(data["liveUser"]);
      final mongoId = (room["_id"] ?? "").toString();
      final liveStreamingId = (room["liveStreamingId"] ?? mongoId).toString();
      final hostId = (room["userId"] ?? targetUserId).toString();
      final hostName = (room["name"] ?? targetUserName ?? "Host").toString();

      final allowed = await RoomPermissionHelper.verifyRoomEntry(
        liveStreamingId: mongoId.isNotEmpty ? mongoId : liveStreamingId,
        hostId: hostId,
        hostName: hostName,
      );
      if (!allowed) return;

      final bool isMeHost = hostId == userID;
      final bool isAudio = room["isAudioLive"] == true || room["type"] == 2;
      final bool isVideoRoom = room["isVideoRoom"] == true;
      final String roomToken = (room["token"] == null || room["token"].toString() == "null") ? "" : room["token"].toString();
      final String channel = (room["channel"] ?? liveStreamingId).toString();
      final String? effectiveTitle = (room["roomName"] ?? room["roomTitle"])?.toString();
      final String? effectiveRoomNumber = room["roomNumber"]?.toString();

      if (isAudio) {
        await Get.to(() => AudioLiveScreen(
          token: roomToken,
          liveRoomId: liveStreamingId,
          channelName: channel,
          liveHostId: hostId,
          clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
          mongoID: mongoId,
          liveHostName: hostName,
          liveHostImage: room["image"]?.toString(),
          backgroundSkin: room["roomSkin"]?.toString(),
          adminId: room["adminId"]?.toString(),
          adminName: room["adminName"]?.toString(),
          adminImage: room["adminImage"]?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      } else if (isVideoRoom) {
        await Get.to(() => VideoRoomScreen(
          token: roomToken,
          liveRoomId: liveStreamingId,
          channelName: channel,
          liveHostId: hostId,
          clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
          mongoID: mongoId,
          liveHostName: hostName,
          liveHostImage: room["image"]?.toString(),
          adminId: room["adminId"]?.toString(),
          adminName: room["adminName"]?.toString(),
          adminImage: room["adminImage"]?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      } else {
        await Get.to(() => LiveUserScreen(
          token: roomToken,
          liveRoomId: liveStreamingId,
          channelName: channel,
          liveHostId: hostId,
          clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
          mongoID: mongoId,
          isMultiLive: room["isMultiLive"] == true || room["type"] == 1,
          liveHostName: hostName,
          liveHostImage: room["image"]?.toString(),
          roomTitle: effectiveTitle,
          roomNumber: effectiveRoomNumber,
        ));
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to join room right now");
    }
  }
}
