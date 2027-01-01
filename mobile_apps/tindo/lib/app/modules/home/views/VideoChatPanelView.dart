import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/RoomConfigBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'package:chat_all_u_can/app/modules/home/views/CreateRoomBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LiveRoomSwipeViewer.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/Live_UserScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/search_user_final.dart';

class VideoChatPanelView extends StatefulWidget {
  const VideoChatPanelView({Key? key}) : super(key: key);

  @override
  State<VideoChatPanelView> createState() => _VideoChatPanelViewState();
}

class _VideoChatPanelViewState extends State<VideoChatPanelView> {
  final PartyController partyController = Get.isRegistered<PartyController>()
      ? Get.find<PartyController>()
      : Get.put(PartyController());

  String _videoFilter = "all"; // all | videoRoom | multiLive

  bool _isVideoCandidate(dynamic room) {
    if (room is! Map) return false;
    if (room['isFake'] == true) return false;
    final mode = (room['mode'] ?? "").toString().trim().toLowerCase();
    final liveType = (room['liveType'] ?? "").toString().trim().toLowerCase();
    return room['isVideoRoom'] == true ||
        room['isMultiLive'] == true ||
        room['type'] == 1 ||
        room['type'] == 0 ||
        mode == "videoroom" ||
        liveType == "videoroom";
  }

  Future<void> _joinVideoRoom(Map room) async {
    final verified18 = await AgeVerificationDialog.ensureVerified();
    if (!verified18) return;

    try {
      partyController.recordVisitedRoom(Map<String, dynamic>.from(room));
    } catch (_) {}

    final String extractedHostId = (room['userId'] is Map
            ? room['userId']['_id']
            : (room['userId'] ?? room['liveHostId'] ?? room['liveUserId'] ?? room['_id'] ?? "host_id"))
        .toString();

    final bool isMeHost = extractedHostId == userID ||
        (room['liveHostId'] != null && room['liveHostId'].toString() == userID) ||
        (room['liveUserId'] != null && room['liveUserId'].toString() == userID);

    final bool isAudioCinema = room['isAudioLive'] == true || room['type'] == 2;
    final bool isVideoRoom = room['isVideoRoom'] == true ||
        room['liveType'] == 'videoRoom' ||
        (room['mode'] ?? "").toString().toLowerCase() == "videoroom";

    if (!isMeHost) {
      final entryRoomId = (room['_id'] ?? room['liveStreamingId'] ?? "").toString();
      final allowed = await RoomPermissionHelper.verifyRoomEntry(
        liveStreamingId: entryRoomId,
        hostId: extractedHostId,
        hostName: (room['roomName'] ?? room['roomTitle'] ?? room['name'])?.toString(),
      );
      if (!allowed) return;

      if (!isAudioCinema || isVideoRoom) {
        final videoRooms = partyController.liveUsers
            .where((r) => _isVideoCandidate(r) && !(r is Map && (r['isAudioLive'] == true || r['type'] == 2) && r['isVideoRoom'] != true))
            .toList();
        if (videoRooms.isNotEmpty) {
          int idx = videoRooms.indexWhere((r) =>
              (r['_id'] != null && r['_id'].toString() == room['_id']?.toString()) ||
              (r['liveStreamingId'] != null && r['liveStreamingId'].toString() == room['liveStreamingId']?.toString()));
          if (idx < 0) idx = 0;
          await Get.to(() => LiveRoomSwipeViewer(rooms: videoRooms, initialIndex: idx));
          partyController.fetchPartyData();
          return;
        }
      }
    }

    final String effectiveTitle =
        ((room['roomName'] ?? room['roomTitle'] ?? room['name']) ?? "Video Chat Room").toString();
    final String? effectiveRoomNumber = room['roomNumber']?.toString();

    if (isAudioCinema && !isVideoRoom) {
      await Get.to(() => AudioLiveScreen(
            token: room['token'] ?? "",
            liveRoomId: room['liveStreamingId'] ?? room['_id'] ?? "room_${room['name']}",
            channelName: room['channel'] ?? room['liveStreamingId'] ?? room['_id'] ?? "",
            liveHostId: extractedHostId,
            clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
            mongoID: room['_id'] ?? "",
            liveHostName: room['name'] ?? room['hostName'],
            liveHostImage: room['image'] ?? room['profileImage'],
            backgroundSkin: room['roomSkin'] ?? room['backgroundSkin'],
            adminId: room['adminId'],
            adminName: room['adminName'],
            adminImage: room['adminImage'],
            roomTitle: effectiveTitle,
            roomNumber: effectiveRoomNumber,
            isPermanentAdminRoom: room['isPermanentAdminRoom'] == true,
          ));
    } else if (isVideoRoom) {
      await Get.to(() => VideoRoomScreen(
            token: room['token'] ?? "",
            liveRoomId: room['liveStreamingId'] ?? room['_id'] ?? "room_${room['name']}",
            channelName: room['channel'] ?? room['liveStreamingId'] ?? room['_id'] ?? "",
            liveHostId: extractedHostId,
            clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
            mongoID: room['_id'] ?? "",
            liveHostName: room['name'] ?? room['hostName'],
            liveHostImage: room['image'] ?? room['profileImage'],
            adminId: room['adminId'],
            adminName: room['adminName'],
            adminImage: room['adminImage'],
            roomTitle: effectiveTitle,
            roomNumber: effectiveRoomNumber,
          ));
    } else {
      await Get.to(() => LiveUserScreen(
            token: room['token'] ?? "",
            liveRoomId: room['liveStreamingId'] ?? room['_id'] ?? "room_${room['name']}",
            channelName: room['channel'] ?? room['liveStreamingId'] ?? room['_id'] ?? "",
            liveHostId: extractedHostId,
            clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
            mongoID: room['_id'] ?? "",
            isMultiLive: room['isMultiLive'] == true || room['type'] == 1,
            liveHostName: room['name'] ?? room['hostName'],
            liveHostImage: room['profileImage'] ?? room['image'],
            roomTitle: effectiveTitle,
            roomNumber: effectiveRoomNumber,
          ));
    }
    partyController.fetchPartyData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF00B0FF), Color(0xFF0077C2)],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                const Text(
                  "Video Chat",
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1B2E),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Get.to(() => const SearchUserFinal()),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.search, color: Colors.black87, size: 22),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Get.bottomSheet(CreateRoomBottomSheet(userID: userID)),
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.video_call_rounded, color: Color(0xFF0091EA), size: 22),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Obx(() {
        final allVideoRooms = partyController.liveUsers.where(_isVideoCandidate).toList();
        final filtered = allVideoRooms.where((r) {
          if (_videoFilter == "videoRoom") {
            return r['isVideoRoom'] == true || (r['mode'] ?? "").toString().toLowerCase() == "videoroom";
          }
          if (_videoFilter == "multiLive") {
            return r['isMultiLive'] == true || r['type'] == 1;
          }
          return true;
        }).toList();

        return RefreshIndicator(
          color: const Color(0xFF0091EA),
          onRefresh: () => partyController.fetchPartyData(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Primary Video Chat Launch Card
                GestureDetector(
                  onTap: () {
                    Get.bottomSheet(
                      RoomConfigBottomSheet(
                        userID: userID,
                        isAudioMode: false,
                        isVideoMode: true,
                        isFromCreateRoom: false,
                      ),
                      isScrollControlled: true,
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF00B0FF), Color(0xFF0091EA), Color(0xFF0D47A1)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF00B0FF).withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.video_camera_front_rounded, color: Colors.white, size: 30),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Start Video Chat Room",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 3),
                              Text(
                                "Live cinema, YouTube watch party & multi-guest video",
                                style: TextStyle(color: Colors.white70, fontSize: 11.5),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const Text(
                            "Go Live >",
                            style: TextStyle(
                              color: Color(0xFF0091EA),
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Filter Pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterPill("All Video (${allVideoRooms.length})", "all"),
                      const SizedBox(width: 8),
                      _buildFilterPill("Cinema & Watch", "videoRoom"),
                      const SizedBox(width: 8),
                      _buildFilterPill("Multi-Guest Live", "multiLive"),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                if (partyController.isLoading.value && filtered.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(color: Color(0xFF0091EA)),
                    ),
                  )
                else if (filtered.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F8FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD6ECFF)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.ondemand_video_rounded, color: Color(0xFF0091EA), size: 46),
                        const SizedBox(height: 10),
                        const Text(
                          "No Active Video Chat Rooms",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E1B2E)),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          "Tap Start Video Chat Room above to launch a face-to-face video chat or cinema stream!",
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12.5, color: Colors.black54),
                        ),
                      ],
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.80,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final room = filtered[index] as Map;
                      final String rawTitle = (room['roomName'] ?? room['roomTitle'] ?? room['name'] ?? "Video Chat").toString().trim();
                      final String hostName = (room['name'] ?? "Host").toString();
                      final String imgRaw = (room['roomImage'] != null && room['roomImage'].toString().trim().isNotEmpty)
                          ? room['roomImage'].toString()
                          : (room['coverImage'] ?? room['profileImage'] ?? "").toString();
                      final String imgUrl = imgRaw.isNotEmpty ? Constant.resolveImage(imgRaw) : "";
                      final int viewCount = room['view'] is List
                          ? (room['view'] as List).where((v) => v is Map && v['isAdd'] != false).length
                          : (int.tryParse((room['totalUser'] ?? 1).toString()) ?? 1);
                      final bool isCinema = room['isVideoRoom'] == true || (room['mode'] ?? "").toString().toLowerCase() == "videoroom";

                      return GestureDetector(
                        onTap: () => _joinVideoRoom(room),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: const Color(0xFF161626),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (imgUrl.isNotEmpty)
                                AppAnimatedAwareNetworkImage(
                                  imageUrl: imgUrl,
                                  fit: BoxFit.cover,
                                  errorWidget: AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
                                )
                              else
                                AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.black.withOpacity(0.25),
                                        Colors.transparent,
                                        Colors.black.withOpacity(0.82),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: isCinema
                                          ? const [Color(0xFF00B0FF), Color(0xFF2979FF)]
                                          : const [Color(0xFFFF4081), Color(0xFF7C4DFF)],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.videocam_rounded, color: Colors.white, size: 11),
                                      const SizedBox(width: 3),
                                      Text(
                                        isCinema ? "VIDEO ROOM" : "LIVE",
                                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.remove_red_eye, color: Colors.white, size: 10),
                                      const SizedBox(width: 3),
                                      Text(
                                        "${viewCount > 0 ? viewCount : 1}",
                                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                left: 10,
                                right: 10,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      rawTitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      hostName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 50),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildFilterPill(String label, String keyVal) {
    final bool selected = _videoFilter == keyVal;
    return GestureDetector(
      onTap: () => setState(() => _videoFilter = keyVal),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0091EA) : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : Colors.black87,
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
