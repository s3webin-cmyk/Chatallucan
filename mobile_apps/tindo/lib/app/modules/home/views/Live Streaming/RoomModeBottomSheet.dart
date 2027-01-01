import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'AudioLiveScreen.dart';
import 'GraphicalGameIcon.dart';
import 'TruthDareAudioScreen.dart';
import 'VideoRoomScreen.dart';
import 'RoomMusicBottomSheet.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';

class RoomModeBottomSheet extends StatelessWidget {
  final String token;
  final String channelName;
  final String mongoID;
  final ClientRoleType clientRole;
  final String liveRoomId;
  final String liveHostId;
  final String? liveHostName;
  final String? liveHostImage;
  final String? adminId;
  final String? adminName;
  final String? adminImage;
  final String? roomTitle;
  final String? backgroundSkin;
  final String currentMode;
  final VoidCallback? onStartPK;
  final Function(String mode)? onSwitchMode;

  const RoomModeBottomSheet({
    Key? key,
    required this.token,
    required this.channelName,
    required this.mongoID,
    required this.clientRole,
    required this.liveRoomId,
    required this.liveHostId,
    this.liveHostName,
    this.liveHostImage,
    this.adminId,
    this.adminName,
    this.adminImage,
    this.roomTitle,
    this.backgroundSkin,
    this.currentMode = "chat",
    this.onStartPK,
    this.onSwitchMode,
  }) : super(key: key);

  bool get _isHost {
    return liveHostId.toString().trim() == userID.toString().trim() ||
        liveHostId.isEmpty ||
        clientRole == ClientRoleType.clientRoleBroadcaster ||
        isAppAdmin.value ||
        parseSafeBool(getstorage.read("isAppAdmin"));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1F1F2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 15),
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              const Text(
                "Room Mode",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 20,
                runSpacing: 16,
                children: [
                  _buildModeItem(context, "Chat", modeKey: "chat"),
                  _buildModeItem(context, "Truth & Dare", modeKey: "truthDare"),
                  _buildModeItem(context, "Video Room", modeKey: "videoRoom"),
                  _buildModeItem(context, "PK", modeKey: "pk"),
                ],
              ),

              const SizedBox(height: 25),
              const Text(
                "Play center",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildModeItem(context, "Music", modeKey: "music"),
                ],
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModeItem(BuildContext context, String title, {String modeKey = ""}) {
    final bool isActive = modeKey.isNotEmpty && currentMode.toLowerCase() == modeKey.toLowerCase();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!_isHost) {
          Fluttertoast.showToast(
            msg: "Only the room host can change room modes",
            backgroundColor: Colors.redAccent,
            textColor: Colors.white,
          );
          return;
        }

        Navigator.of(context).pop();
        if (title == "Chat") {
          if (onSwitchMode != null) {
            onSwitchMode!("chat");
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Get.off(() => AudioLiveScreen(
                token: token,
                liveRoomId: liveRoomId,
                clientRole: clientRole,
                channelName: channelName,
                liveHostId: liveHostId,
                mongoID: mongoID,
                liveHostName: liveHostName,
                liveHostImage: liveHostImage,
                adminId: adminId,
                adminName: adminName,
                adminImage: adminImage,
                roomTitle: roomTitle,
                backgroundSkin: backgroundSkin,
              ));
            });
          }
        } else if (title == "Truth & Dare") {
          if (currentMode.toLowerCase() == "truthdare") {
            Fluttertoast.showToast(msg: "You are already in Truth & Dare");
            return;
          }
          onSwitchMode?.call("truthDare");
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.off(() => TruthDareAudioScreen(
              token: token,
              channelName: channelName,
              mongoID: mongoID,
              clientRole: clientRole,
              liveRoomId: liveRoomId,
              liveHostId: liveHostId,
              liveHostName: liveHostName,
              liveHostImage: liveHostImage,
              adminId: adminId,
              adminName: adminName,
              adminImage: adminImage,
              roomTitle: roomTitle,
            ));
          });
        } else if (title == "Video Room" || title == "Video" || title == "Video Chat") {
          if (onSwitchMode != null) {
            onSwitchMode!("videoRoom");
          } else {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Get.off(() => VideoRoomScreen(
                token: token,
                liveRoomId: liveRoomId,
                clientRole: clientRole,
                channelName: channelName,
                liveHostId: liveHostId,
                mongoID: mongoID,
                liveHostName: liveHostName,
                liveHostImage: liveHostImage,
                adminId: adminId,
                adminName: adminName,
                adminImage: adminImage,
                roomTitle: roomTitle,
              ));
            });
          }
        } else if (title == "Music") {
          onSwitchMode?.call("music");
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Get.bottomSheet(
              const RoomMusicBottomSheet(),
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
            );
          });
        } else if (title == "PK" || title == "Room PK") {
          onSwitchMode?.call("pk");
          onStartPK?.call();
        }
      },
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 55,
              width: 55,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: isActive ? Border.all(color: Colors.amberAccent, width: 2) : null,
              ),
              child: GraphicalGameIcon(title: title),
            ),
            const SizedBox(height: 8),
            Text(
              isActive ? "$title •" : title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive ? Colors.amberAccent : Colors.white70,
                fontSize: 12,
                fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
