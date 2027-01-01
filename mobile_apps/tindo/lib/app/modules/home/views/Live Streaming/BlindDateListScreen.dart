import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';

class BlindDateListScreen extends StatefulWidget {
  const BlindDateListScreen({Key? key}) : super(key: key);

  static bool isBlindDateRoom(dynamic room) {
    if (room is! Map) return false;
    if (room['isFake'] == true) return false;
    final liveType = (room['liveType'] ?? '').toString().trim().toLowerCase();
    final isAudio = room['isAudioLive'] == true ||
        liveType == 'audio' ||
        room['type'] == 2 ||
        room['isPermanentAdminRoom'] == true;
    final isVideoOnly = room['isVideoRoom'] == true && room['isAudioLive'] != true;
    return isAudio && !isVideoOnly;
  }

  static String resolveRoomImage(Map room) {
    for (final key in ['coverImage', 'roomImage', 'userRoomImage', 'profileImage', 'image']) {
      final val = (room[key] ?? '').toString().trim();
      if (val.isNotEmpty && val != 'null') return val;
    }
    return '';
  }

  static String resolveHostAvatar(Map room) {
    for (final key in ['profileImage', 'image', 'coverImage', 'roomImage']) {
      final val = (room[key] ?? '').toString().trim();
      if (val.isNotEmpty && val != 'null') return val;
    }
    return '';
  }

  static String resolveHostName(Map room) {
    for (final key in ['name', 'hostName']) {
      final val = (room[key] ?? '').toString().trim();
      if (val.isNotEmpty && val != 'null') return val;
    }
    return 'Host';
  }

  static String resolveRoomTitle(Map room) {
    for (final key in ['roomName', 'userRoomName', 'roomTitle']) {
      final val = (room[key] ?? '').toString().trim();
      if (val.isNotEmpty && val != 'null') return val;
    }
    return 'Blind Pick room';
  }

  @override
  State<BlindDateListScreen> createState() => _BlindDateListScreenState();
}

class _BlindDateListScreenState extends State<BlindDateListScreen> {
  final PartyController partyController = Get.isRegistered<PartyController>()
      ? Get.find<PartyController>()
      : Get.put(PartyController());

  @override
  void initState() {
    super.initState();
    if (partyController.liveUsers.isEmpty && !partyController.isLoading.value) {
      partyController.fetchPartyData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: RefreshIndicator(
        color: Colors.pinkAccent,
        onRefresh: () => partyController.fetchPartyData(),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSliverAppBar(),
            _buildRoomList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 220.0,
      floating: false,
      pinned: true,
      backgroundColor: Colors.purple.shade900,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Get.back(),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.share, color: Colors.white),
          onPressed: () {},
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            AppMediaImage(
              'Images/Home/banner.jpg',
              fit: BoxFit.cover,
              fallback: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade900, Colors.pink.shade800],
                  ),
                ),
              ),
            ),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.black.withOpacity(0.5),
                  ],
                ),
              ),
            ),
            // Title text effect at bottom
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  "Blind Pick",
                  style: TextStyle(
                    fontFamily: 'pacifico',
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent.shade100,
                    shadows: [
                      Shadow(color: Colors.white, blurRadius: 4, offset: const Offset(0, 0)),
                      Shadow(color: Colors.pink.shade900, blurRadius: 10, offset: const Offset(2, 2)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomList() {
    return Obx(() {
      final filtered = partyController.liveUsers
          .where(BlindDateListScreen.isBlindDateRoom)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (partyController.isLoading.value && filtered.isEmpty) {
        return const SliverFillRemaining(
          child: Center(child: CircularProgressIndicator(color: Colors.pinkAccent)),
        );
      }

      if (filtered.isEmpty) {
        return const SliverFillRemaining(
          child: Center(child: Text("No Blind Pick rooms available right now.")),
        );
      }

      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              return _buildRoomCard(filtered[index]);
            },
            childCount: filtered.length,
          ),
        ),
      );
    });
  }

  Widget _buildRoomCard(Map<String, dynamic> room) {
    final coverRaw = BlindDateListScreen.resolveRoomImage(room);
    final avatarRaw = BlindDateListScreen.resolveHostAvatar(room);
    final resolvedCover = coverRaw.isNotEmpty ? Constant.resolveImage(coverRaw) : '';
    final resolvedAvatar = avatarRaw.isNotEmpty ? Constant.resolveImage(avatarRaw) : '';
    final hostName = BlindDateListScreen.resolveHostName(room);
    final roomTitle = BlindDateListScreen.resolveRoomTitle(room);

    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.shade100.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image Section
            Stack(
              children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: resolvedCover.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: resolvedCover,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(color: Colors.grey.shade200),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.person, size: 50, color: Colors.grey),
                          ),
                        )
                      : Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.person, size: 50, color: Colors.grey),
                        ),
                ),
                // Badge: Blind date
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text("Blind Pick", style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
                // Badge: Live Now
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                        SizedBox(width: 4),
                        Text("Live Now", style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Info Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Room Title
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                roomTitle,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 5),
                            const Icon(Icons.favorite, color: Colors.pinkAccent, size: 16),
                          ],
                        ),
                        const SizedBox(height: 5),
                        // Host details
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.grey.shade200,
                              backgroundImage: resolvedAvatar.isNotEmpty
                                  ? CachedNetworkImageProvider(resolvedAvatar)
                                  : null,
                              child: resolvedAvatar.isEmpty
                                  ? const Icon(Icons.person, size: 12, color: Colors.grey)
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                hostName,
                                style: const TextStyle(color: Colors.grey, fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Live Button
                  ElevatedButton.icon(
                    onPressed: () => _joinRoom(room),
                    icon: const Icon(Icons.bar_chart, size: 18),
                    label: const Text("Live"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _joinRoom(Map<String, dynamic> room) async {
    if (room['isFake'] == true) {
      return;
    }

    final verified18 = await AgeVerificationDialog.ensureVerified();
    if (!verified18) return;

    final String extractedHostId = (room['userId'] is Map
            ? room['userId']['_id']
            : (room['userId'] ?? room['liveHostId'] ?? room['liveUserId'] ?? room['_id'] ?? ""))
        .toString();

    final bool isMeHost = extractedHostId == userID;
    final String mongoId = (room['_id'] ?? '').toString();
    final String liveStreamingId = (room['liveStreamingId'] ?? mongoId).toString();
    final String entryRoomId = mongoId.isNotEmpty ? mongoId : liveStreamingId;
    final String roomTitle = BlindDateListScreen.resolveRoomTitle(room);
    final String hostName = BlindDateListScreen.resolveHostName(room);

    if (!isMeHost) {
      final allowed = await RoomPermissionHelper.verifyRoomEntry(
        liveStreamingId: entryRoomId,
        hostId: extractedHostId,
        hostName: roomTitle.isNotEmpty ? roomTitle : hostName,
      );
      if (!allowed) return;
    }

    final String hostImage = BlindDateListScreen.resolveHostAvatar(room);

    Get.to(() => AudioLiveScreen(
          token: (room['token'] ?? '').toString(),
          liveRoomId: liveStreamingId,
          channelName: (room['channel'] ?? liveStreamingId).toString(),
          liveHostId: extractedHostId,
          clientRole: isMeHost
              ? ClientRoleType.clientRoleBroadcaster
              : ClientRoleType.clientRoleAudience,
          mongoID: mongoId,
          liveHostName: hostName,
          liveHostImage: hostImage,
          backgroundSkin: (room['roomSkin'] ?? room['backgroundSkin'])?.toString(),
          adminId: room['adminId']?.toString(),
          adminName: room['adminName']?.toString(),
          adminImage: room['adminImage']?.toString(),
          roomTitle: roomTitle,
          roomNumber: room['roomNumber']?.toString(),
          isPermanentAdminRoom: room['isPermanentAdminRoom'] == true,
          isFamilyRoom: room['isFamilyRoom'] == true,
          familyId: room['familyId']?.toString(),
          familyRoomAccess: (room['familyRoomAccess'] ?? room['roomEnterPermission'])?.toString(),
        ));
  }
}