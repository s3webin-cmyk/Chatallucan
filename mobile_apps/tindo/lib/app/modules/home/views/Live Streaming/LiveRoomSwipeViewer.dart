import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/Live_UserScreen.dart';

class LiveRoomSwipeViewer extends StatefulWidget {
  final List<dynamic> rooms;
  final int initialIndex;
  final Widget Function(Map room)? activeRoomBuilder;

  const LiveRoomSwipeViewer({
    Key? key,
    required this.rooms,
    this.initialIndex = 0,
    this.activeRoomBuilder,
  }) : super(key: key);

  static bool isAudioRoom(dynamic room) {
    if (room is! Map) return false;
    final bool isAudioFlag = room['isAudioLive'] == true ||
        room['liveType'] == 'audio' ||
        room['type'] == 2 ||
        room['isPermanentAdminRoom'] == true;
    final bool isVid = room['isVideoRoom'] == true || room['liveType'] == 'videoRoom';
    return isAudioFlag && !isVid;
  }

  @override
  State<LiveRoomSwipeViewer> createState() => _LiveRoomSwipeViewerState();
}

class _LiveRoomSwipeViewerState extends State<LiveRoomSwipeViewer> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildActiveRoom(Map user) {
    if (widget.activeRoomBuilder != null) {
      return widget.activeRoomBuilder!(user);
    }
    bool isAudio = user['isAudioLive'] == true || user['liveType'] == 'audio' || user['type'] == 2;
    bool isVideoRoom = user['isVideoRoom'] == true || user['liveType'] == 'videoRoom';
    final String liveHostId = (user['userId'] is Map
            ? user['userId']['_id']
            : (user['userId'] ?? user['liveHostId'] ?? user['liveUserId'] ?? user['_id'] ?? "host_id"))
        .toString();
    bool isMeHost = liveHostId == userID ||
        (user['liveHostId'] != null && user['liveHostId'].toString() == userID) ||
        (user['liveUserId'] != null && user['liveUserId'].toString() == userID);

    final String roomToken = (user['token'] == null || user['token'].toString() == "null") ? "" : user['token'].toString();
    final String liveRoomId = (user['liveStreamingId'] ?? user['_id'] ?? "room_${user['name']}").toString();
    final String channelName = (user['channel'] ?? user['liveStreamingId'] ?? user['_id'] ?? "room_${user['name']}").toString();
    final String mongoID = (user['_id'] ?? "room_mongo_id").toString();
    final String hostName = (user['name'] ?? user['hostName'] ?? "Host").toString();
    final String hostImage = (user['image'] ?? user['profileImage'] ?? user['avatar'] ?? user['coverImage'] ?? "").toString();
    final String backgroundSkin = (user['roomSkin'] ?? user['backgroundSkin'] ?? "Nature").toString();
    final String? adminId = user['adminId']?.toString();
    final String? adminName = user['adminName']?.toString();
    final String? adminImage = user['adminImage']?.toString();
    final String? roomTitle = (user['roomName'] != null && user['roomName'].toString().trim().isNotEmpty)
        ? user['roomName'].toString().trim()
        : user['roomTitle']?.toString();
    final String? roomNumber = user['roomNumber']?.toString();

    if (isAudio) {
      return AudioLiveScreen(
        key: ValueKey("audio_${liveRoomId}_$mongoID"),
        token: roomToken,
        liveRoomId: liveRoomId,
        channelName: channelName,
        liveHostId: liveHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: mongoID,
        liveHostName: hostName,
        liveHostImage: hostImage,
        backgroundSkin: backgroundSkin,
        adminId: adminId,
        adminName: adminName,
        adminImage: adminImage,
        roomTitle: roomTitle,
        roomNumber: roomNumber,
        isPermanentAdminRoom: user['isPermanentAdminRoom'] == true,
        isFamilyRoom: user['isFamilyRoom'] == true,
        familyId: user['familyId']?.toString(),
        familyRoomAccess: (user['familyRoomAccess'] ?? user['roomEnterPermission'])?.toString(),
      );
    } else if (isVideoRoom) {
      return VideoRoomScreen(
        key: ValueKey("video_$liveRoomId"),
        token: roomToken,
        liveRoomId: liveRoomId,
        channelName: channelName,
        liveHostId: liveHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: mongoID,
        liveHostName: hostName,
        liveHostImage: hostImage,
        adminId: adminId,
        adminName: adminName,
        adminImage: adminImage,
        roomTitle: roomTitle,
        roomNumber: roomNumber,
      );
    } else {
      return LiveUserScreen(
        key: ValueKey("multi_$liveRoomId"),
        token: roomToken,
        liveRoomId: liveRoomId,
        channelName: channelName,
        liveHostId: liveHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: mongoID,
        isMultiLive: user['isMultiLive'] == true || user['type'] == 1,
        liveHostName: hostName,
        liveHostImage: hostImage,
        roomTitle: roomTitle,
        roomNumber: roomNumber,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rooms.isEmpty) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            "No live rooms available",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      );
    }

    final currentRoom = widget.rooms[_currentIndex.clamp(0, widget.rooms.length - 1)];
    final bool isCurrentAudio = LiveRoomSwipeViewer.isAudioRoom(currentRoom);

    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        physics: isCurrentAudio
            ? const NeverScrollableScrollPhysics()
            : const BouncingScrollPhysics(),
        itemCount: widget.rooms.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final rawRoom = widget.rooms[index];
          final Map room = rawRoom is Map ? rawRoom : Map<String, dynamic>.from(rawRoom);

          if (index == _currentIndex) {
            return _buildActiveRoom(room);
          } else {
            final String cover = (room['image'] ?? room['coverImage'] ?? room['profileImage'] ?? "").toString();
            final String title = (room['roomTitle'] ?? room['name'] ?? "Live Room").toString();
            final String host = (room['name'] ?? room['hostName'] ?? "Host").toString();

            return Container(
              color: const Color(0xFF161622),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (cover.isNotEmpty)
                    CachedNetworkImage(
                      imageUrl: Constant.resolveImage(cover),
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: const Color(0xFF1E1E2C)),
                    )
                  else
                    Container(color: const Color(0xFF1E1E2C)),
                  Container(color: Colors.black.withOpacity(0.55)),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(color: Colors.purpleAccent, strokeWidth: 3),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Host: $host",
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.swipe_vertical, color: Colors.white70, size: 16),
                              SizedBox(width: 6),
                              Text(
                                "Swipe for next room",
                                style: TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        },
      ),
    );
  }
}
