import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messages_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messageShow_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'Message_Show.dart';
import "package:chat_all_u_can/app/routes/app_pages.dart";
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/Live_UserScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/search_user_final.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FollowersScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/GameView.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/RoomConfigBottomSheet.dart';
import 'package:shimmer/shimmer.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';

class MessagesView extends StatefulWidget {
  const MessagesView({Key? key}) : super(key: key);

  @override
  State<MessagesView> createState() => _MessagesViewState();
}

class _MessagesViewState extends State<MessagesView> {
  MessagesController messagesController = Get.put(MessagesController());
  PartyController partyController = Get.put(PartyController());

  @override
  void initState() {
    super.initState();
    messagesController.bindLiveChatSocket();
  }

  Future<void> onRefresh() async {
    messagesController.bindLiveChatSocket();
    messagesController.chatThumbList();
    partyController.fetchPartyData();
  }

  static String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty) return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Message",
          style: TextStyle(fontFamily: 'abold', fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1, color: Colors.black, size: 28),
            onPressed: () {
               Get.to(() => const SearchUserFinal());
               Fluttertoast.showToast(msg: "Search for users to add");
            },
          ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black, size: 28),
            onPressed: () {
               Get.to(() => const SearchUserFinal());
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF6B48FF),
        onRefresh: () {
          return Future(() => onRefresh());
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top 4 Icons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopIcon("Voice party", Icons.mic, const Color(0xFFFF9D42), const Color(0xFFFFF1E6), onTap: () {
                      Get.bottomSheet(RoomConfigBottomSheet(userID: userID, isAudioMode: true), isScrollControlled: true);
                    }),
                    _buildTopIcon("Game", Icons.games, const Color(0xFFF36A89), const Color(0xFFFFE6ED), onTap: () {
                      Get.to(() => const GameView());
                    }),
                    _buildTopIcon("Followers", Icons.people, const Color(0xFF4DB0FF), const Color(0xFFE6F4FF), onTap: () {
                      Get.to(() => const FollowersScreen());
                    }),
                    _buildTopIcon("Visitors", Icons.visibility, const Color(0xFF5AC58D), const Color(0xFFE6FFF2), onTap: () {
                      Get.to(() => const FollowersScreen());
                    }),
                  ],
                ),
              ),
              
              // 2. Recommend user in the room
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text("Recommend user in the room", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
              ),
              const SizedBox(height: 15),
              Obx(() {
                if (partyController.isLoading.value) {
                  return const SizedBox(height: 100, child: Center(child: CircularProgressIndicator()));
                }
                if (partyController.liveUsers.isEmpty) {
                  return const SizedBox(height: 100, child: Center(child: Text("No users", style: TextStyle(color: Colors.grey))));
                }
                return SizedBox(
                  height: 100,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: partyController.liveUsers.length,
                    itemBuilder: (context, index) {
                      var user = partyController.liveUsers[index];
                      return GestureDetector(
                        onTap: () => _joinRecommendedRoom(user),
                        child: _buildRecommendUser(
                          user['name'] ?? "User", 
                          _resolveImageStatic(user['profileImage'] ?? user['image']), 
                          true,
                          frameId: user['currentFrame'] ?? user['frame'] ?? (user['userId'] == userID ? getstorage.read("currentFrame") : null),
                        ),
                      );
                    },
                  ),
                );
              }),
              
              // 3. Chatlist Section
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text("Chatlist", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black)),
              ),
              
              // 4. Actual Chats
              Obx(
                () => (messagesController.isLoading.value)
                    ? _buildShimmer()
                    : (messagesController.chatList.isEmpty)
                        ? const Center(child: Padding(
                            padding: EdgeInsets.only(top: 50),
                            child: Text("No chats yet", style: TextStyle(color: Colors.grey)),
                          ))
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: messagesController.chatList.length,
                            separatorBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.only(left: 92, right: 20),
                                child: Divider(color: Colors.grey.withOpacity(0.1), thickness: 1, height: 16),
                              );
                            },
                            itemBuilder: (context, index) {
                              final chatItem = messagesController.chatList[index];
                              return _buildChatItem(chatItem);
                            },
                          ),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopIcon(String label, IconData icon, Color iconColor, Color bgColor, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 60,
            width: 60,
            decoration: BoxDecoration(
              color: bgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Future<void> _joinRecommendedRoom(dynamic rawRoom) async {
    if (rawRoom is! Map) return;
    final verified18 = await AgeVerificationDialog.ensureVerified();
    if (!verified18) return;
    final user = Map<String, dynamic>.from(rawRoom);
    final String hostId = (user['userId'] is Map
            ? user['userId']['_id']
            : (user['userId'] ?? user['_id'] ?? "host_id"))
        .toString();
    final bool isMeHost = hostId == userID;
    final role = isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience;
    final String? effectiveTitle =
        (user['roomName'] != null && user['roomName'].toString().trim().isNotEmpty)
            ? user['roomName'].toString().trim()
            : user['roomTitle']?.toString();
    final String? effectiveRoomNumber = user['roomNumber']?.toString();
    final bool isAudio = user['isAudioLive'] == true || user['liveType'] == 'audio' || user['type'] == 2;
    final bool isVideoRoom = user['isVideoRoom'] == true || user['liveType'] == 'videoRoom';

    if (isAudio) {
      Get.to(() => AudioLiveScreen(
        token: (user['token'] ?? "").toString(),
        liveRoomId: (user['liveStreamingId'] ?? user['_id'] ?? "room").toString(),
        channelName: (user['channel'] ?? "room").toString(),
        liveHostId: hostId,
        clientRole: role,
        mongoID: (user['_id'] ?? "room").toString(),
        liveHostName: (user['name'] ?? user['hostName'])?.toString(),
        liveHostImage: (user['image'] ?? user['profileImage'] ?? user['avatar'])?.toString(),
        backgroundSkin: (user['roomSkin'] ?? user['backgroundSkin'])?.toString(),
        adminId: user['adminId']?.toString(),
        adminName: user['adminName']?.toString(),
        adminImage: user['adminImage']?.toString(),
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
      ));
    } else if (isVideoRoom) {
      Get.to(() => VideoRoomScreen(
        token: (user['token'] ?? "").toString(),
        liveRoomId: (user['liveStreamingId'] ?? user['_id'] ?? "room").toString(),
        channelName: (user['channel'] ?? "room").toString(),
        liveHostId: hostId,
        clientRole: role,
        mongoID: (user['_id'] ?? "room").toString(),
        liveHostName: (user['name'] ?? user['hostName'])?.toString(),
        liveHostImage: (user['image'] ?? user['profileImage'] ?? user['avatar'])?.toString(),
        adminId: user['adminId']?.toString(),
        adminName: user['adminName']?.toString(),
        adminImage: user['adminImage']?.toString(),
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
      ));
    } else {
      Get.to(() => LiveUserScreen(
        token: (user['token'] ?? "").toString(),
        liveRoomId: (user['liveStreamingId'] ?? user['_id'] ?? "room").toString(),
        channelName: (user['channel'] ?? "room").toString(),
        liveHostId: hostId,
        clientRole: role,
        mongoID: (user['_id'] ?? "room").toString(),
        isMultiLive: user['isMultiLive'] == true || user['type'] == 1,
        liveHostName: (user['name'] ?? user['hostName'] ?? user['userName'])?.toString(),
        liveHostImage: (user['profileImage'] ?? user['image'])?.toString(),
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
      ));
    }
  }

  Widget _buildRecommendUser(String name, String imagePath, bool isLive, {dynamic frameId}) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          SizedBox(
            width: 66,
            height: 66,
            child: Center(
              child: AvatarFrameWidget(
                imageUrl: imagePath,
                size: 46,
                frameScale: 1.32,
                frameId: frameId,
                showLiveBadge: isLive,
                placeholder: Container(
                  color: Colors.purple.shade50,
                  child: const Icon(Icons.person, color: Color(0xFF6B48FF), size: 26),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            width: 68,
            child: Text(
              name,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatItem(dynamic chatItem) {
    String? room = chatItem.topic;
    String userId2 = '${chatItem.userId}';
    
    return InkWell(
      onTap: () async {
        if (room == null || room!.isEmpty || room == "undefined") {
          Fluttertoast.showToast(msg: "Initializing persistent chat...");
          MessageShowController controller = Get.put(MessageShowController());
          await controller.chatTopic(userID2: userId2);
          room = controller.topicId;
        }

        if (room == null || room!.isEmpty) {
          Fluttertoast.showToast(msg: "Failed to initialize chat.");
          return;
        }

        await Get.to(() => MessageShow(
          images: "${chatItem.profileImage}",
          name: "${chatItem.name}",
          userId2: userId2,
          senderId: userID,
          chatRoomId: room!,
        ));
        messagesController.chatThumbList(silent: true);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Center(
                child: AvatarFrameWidget(
                  imageUrl: "${chatItem.profileImage}",
                  size: 46,
                  frameScale: 1.32,
                  frameId: chatItem.userId == userID
                      ? getstorage.read("currentFrame")
                      : (chatItem.currentFrame != null && chatItem.currentFrame!.toString().isNotEmpty
                          ? chatItem.currentFrame
                          : (chatItem.vipLevel != null && num.tryParse(chatItem.vipLevel.toString()) != null && num.parse(chatItem.vipLevel.toString()) > 0
                              ? "vip_badge_${chatItem.vipLevel}"
                              : null)),
                  placeholder: AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                "${chatItem.name}",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16.5, color: Colors.black),
                              ),
                            ),
                            if (chatItem.isFake == true) ...[
                              const SizedBox(width: 5),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Text("Match", style: TextStyle(fontSize: 9, color: Colors.purple, fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Text(
                        "${chatItem.time}",
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (chatItem.messageType == 1)
                        ? "🎁 Gift (${chatItem.coin ?? 0} diamonds)"
                        : (chatItem.messageType == 2)
                          ? "📸 Image"
                          : (chatItem.messageType == 4)
                            ? "🎤 Audio Message"
                            : (chatItem.message == null || chatItem.message!.isEmpty || chatItem.message == "null")
                                ? "Sent a message"
                                : (DeepLinkRoomService.isRoomInviteMessage("${chatItem.message}")
                                    ? DeepLinkRoomService.formatRoomInviteDisplayText("${chatItem.message}")
                                    : "${chatItem.message}"),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Container(
                  height: 56,
                  width: 56,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 15, width: 150, color: Colors.white),
                      const SizedBox(height: 10),
                      Container(height: 12, width: double.infinity, color: Colors.white),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
