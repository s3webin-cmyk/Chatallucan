import 'dart:developer';
import 'dart:io';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';

import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/services/diag_log.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/user_golive_model.dart';
import 'package:chat_all_u_can/app/API_Services/user_golive_services.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/Live_UserScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Broadcast_Screen_controller.dart';
import 'package:fluttertoast/fluttertoast.dart';

class GoLiveController extends GetxController {
  UserGoLiveModel? userGoLiveModel;
  RxBool isLoading = false.obs;
  Future<bool> userGoLive({
    required String userId,
    bool isMultiLive = false,
    bool isAudioLive = false,
    bool isVideoRoom = false,
    File? coverImage,
    String? skin,
    String? roomTitle,
    String? adminId,
    String? adminName,
    String? adminImage,
  }) async {
    try {
      isLoading(true);
      
      try {
        userGoLiveModel = await UserGoLive().userGoLiveService(
          userId: userId, 
          isMultiLive: isMultiLive || isVideoRoom, 
          isAudioLive: isAudioLive, 
          isVideoRoom: isVideoRoom,
          couverImage: coverImage,
          skin: skin,
          roomTitle: roomTitle,
          adminId: adminId,
          adminName: adminName,
          adminImage: adminImage,
        );

        if (userGoLiveModel == null || userGoLiveModel!.liveHost == null) {
          log("Error: userGoLiveModel is null. API call failed or returned 500.");
          Fluttertoast.showToast(msg: "Failed to start room. Please try again later.");
          return false;
        }

        final hostData = userGoLiveModel!.liveHost!;
        final String resolvedTitle =
            (hostData.roomName != null && hostData.roomName!.trim().isNotEmpty)
                ? hostData.roomName!.trim()
                : ((hostData.roomTitle != null && hostData.roomTitle!.trim().isNotEmpty)
                    ? hostData.roomTitle!.trim()
                    : (roomTitle ?? ""));
        if (resolvedTitle.isNotEmpty &&
            resolvedTitle.toLowerCase() != "hey!come and lets chat") {
          getstorage.write("RoomName", resolvedTitle);
        }
        final String? resolvedRoomNum = hostData.roomNumber;

        if (isAudioLive) {
          DiagLog.send("GO_LIVE", "pushing AudioLiveScreen room=${hostData.liveStreamingId}");
          await Get.to(() => AudioLiveScreen(
            token: hostData.token!,
            liveRoomId: hostData.liveStreamingId!,
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: hostData.channel!,
            liveHostId: hostData.userId!,
            mongoID: hostData.id!,
            backgroundSkin: hostData.roomSkin,
            liveHostName: hostData.name,
            liveHostImage: hostData.profileImage ?? hostData.coverImage,
            adminId: hostData.adminId ?? adminId,
            adminName: hostData.adminName ?? adminName,
            adminImage: hostData.adminImage ?? adminImage,
            roomTitle: resolvedTitle,
            roomNumber: resolvedRoomNum,
          ));
        } else if (isVideoRoom) {
          DiagLog.send("GO_LIVE", "pushing VideoRoomScreen room=${hostData.liveStreamingId}");
          await Get.to(() => VideoRoomScreen(
            token: hostData.token!,
            liveRoomId: hostData.liveStreamingId!,
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: hostData.channel!,
            liveHostId: hostData.userId!,
            mongoID: hostData.id!,
            liveHostName: hostData.name ?? userName,
            liveHostImage: hostData.profileImage ?? hostData.coverImage ?? userProfile.value,
            adminId: hostData.adminId ?? adminId,
            adminName: hostData.adminName ?? adminName,
            adminImage: hostData.adminImage ?? adminImage,
            roomTitle: resolvedTitle,
            roomNumber: resolvedRoomNum,
          ));
        } else {
          DiagLog.send("GO_LIVE", "pushing LiveUserScreen room=${hostData.liveStreamingId}");
          await Get.to(()=>LiveUserScreen(
            token: hostData.token!,
            liveRoomId: hostData.liveStreamingId!,
            clientRole: ClientRoleType.clientRoleBroadcaster,
            channelName: hostData.channel!,
            liveHostId: hostData.userId!,
            mongoID: hostData.id!,
            isMultiLive: hostData.isMultiLive == true,
            backgroundSkin: hostData.roomSkin,
            liveHostName: hostData.name ?? userName,
            liveHostImage: userProfile.value,
            roomTitle: resolvedTitle,
            roomNumber: resolvedRoomNum,
          ));
        }
        return true;
      } catch (e, stacktrace) {
        log("Unhandled exception during room creation: $e\n$stacktrace");
        Fluttertoast.showToast(msg: "Error creating room: $e");
        return false;
      }
    } finally {
      isLoading(false);
    }
  }
}
