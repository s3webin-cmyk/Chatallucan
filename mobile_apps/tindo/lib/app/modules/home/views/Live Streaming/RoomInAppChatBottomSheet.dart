import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messages_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messageShow_controller.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/Message_Show.dart';
import 'package:fluttertoast/fluttertoast.dart';

class RoomInAppChatBottomSheet extends StatefulWidget {
  const RoomInAppChatBottomSheet({Key? key}) : super(key: key);

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const RoomInAppChatBottomSheet(),
    );
  }

  @override
  State<RoomInAppChatBottomSheet> createState() => _RoomInAppChatBottomSheetState();
}

class _RoomInAppChatBottomSheetState extends State<RoomInAppChatBottomSheet> {
  final MessagesController _messagesController = Get.put(MessagesController());

  @override
  void initState() {
    super.initState();
    _messagesController.chatThumbList();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header matching Image 2
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back, color: Colors.black87, size: 20),
                    ),
                  ),
                ),
                const Text(
                  "Chats",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          // Dynamic Chat List matching Image 2
          Expanded(
            child: Obx(() {
              if (_messagesController.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(color: Color(0xFF3D70F5)),
                );
              }

              final list = _messagesController.chatList;
              if (list.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.chat_bubble_outline_rounded, size: 48, color: Colors.grey),
                      SizedBox(height: 10),
                      Text("No conversations yet", style: TextStyle(color: Colors.grey, fontSize: 14)),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                color: const Color(0xFF3D70F5),
                onRefresh: () async {
                  await _messagesController.chatThumbList();
                },
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 1,
                    indent: 76,
                    endIndent: 16,
                    color: Color(0xFFF0F0F0),
                  ),
                  itemBuilder: (context, index) {
                    final item = list[index];
                    final displayName = (item.name != null && item.name!.trim().isNotEmpty && item.name != "null")
                        ? item.name!
                        : (item.userId != null && item.userId!.isNotEmpty ? "User ${item.userId!.substring(0, math.min(6, item.userId!.length))}" : "User ${index + 1}");
                    final rawImg = item.profileImage ?? "";
                    final image = Constant.resolveImage(rawImg);
                    final displayMessage = (item.messageType == 1)
                        ? "🎁 Gift (${item.coin ?? 0} diamonds)"
                        : (item.messageType == 2)
                            ? "📸 Image"
                            : (item.messageType == 4)
                                ? "🎤 Audio Message"
                                : (item.message != null && item.message!.trim().isNotEmpty && item.message != "null")
                                    ? item.message!
                                    : "Start chatting";
                    final displayTime = (item.time != null && item.time!.isNotEmpty && item.time != "null")
                        ? item.time!
                        : (item.date != null && item.date!.isNotEmpty ? item.date! : "Now");
                    final userId2 = item.userId ?? "";
                    final topic = item.topic;
                    final isOfficial = displayName.toLowerCase().contains("official") || displayName.toLowerCase().contains("assistant");

                    return InkWell(
                      onTap: () async {
                        Get.back(); // close sheet
                        String? roomTopic = topic;
                        if (roomTopic == null || roomTopic.isEmpty || roomTopic == "undefined") {
                          Fluttertoast.showToast(msg: "Opening chat...");
                          MessageShowController msCtrl = Get.put(MessageShowController());
                          await msCtrl.chatTopic(userID2: userId2);
                          roomTopic = msCtrl.topicId;
                        }

                        if (roomTopic != null && roomTopic.isNotEmpty) {
                          Get.to(() => MessageShow(
                            images: image,
                            name: displayName,
                            userId2: userId2,
                            senderId: userID,
                            chatRoomId: roomTopic!,
                          ));
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  height: 52,
                                  width: 52,
                                  decoration: const BoxDecoration(shape: BoxShape.circle),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(100),
                                    child: CachedNetworkImage(
                                      imageUrl: image,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.purple.shade50,
                                        child: const Icon(Icons.person, color: Colors.purple, size: 28),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        color: Colors.purple.shade50,
                                        child: const Icon(Icons.person, color: Colors.purple, size: 28),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF00E676),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      if (isOfficial)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFEDE7F6),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: const Text(
                                            "Official",
                                            style: TextStyle(
                                              color: Color(0xFF673AB7),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      else
                                        const Icon(Icons.verified, color: Color(0xFF2979FF), size: 16),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    displayMessage,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  displayTime,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFF3B30),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                                  alignment: Alignment.center,
                                  child: Text(
                                    (item.coin != null && item.coin! > 0) ? "${item.coin}" : "1",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
