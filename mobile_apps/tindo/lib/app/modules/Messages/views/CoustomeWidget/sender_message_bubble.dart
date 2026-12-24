import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:agora_rtc_engine/rtc_engine.dart';
import 'package:just_audio/just_audio.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/openImage.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:get_storage/get_storage.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class SenderMessageBubble extends StatefulWidget {
  final String message;
  final String time;
  final String profilePic;
  final int messageType;
  final int index;
  final String? coin;
  final dynamic frameId;
  final String? chatBubble;
  
  const SenderMessageBubble({
    Key? key,
    required this.message,
    required this.time,
    required this.profilePic,
    required this.messageType,
    required this.index,
    this.coin,
    this.frameId,
    this.chatBubble,
  }) : super(key: key);

  @override
  State<SenderMessageBubble> createState() => _SenderMessageBubbleState();
}

class _SenderMessageBubbleState extends State<SenderMessageBubble> {
  final player = AudioPlayer();
  Duration? duration;

  @override
  void initState() {
    super.initState();
    if (widget.messageType == 4) {
      player.setUrl(widget.message).then((value) {
        if (mounted) {
          setState(() {
            duration = value;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (widget.messageType == 5)
                    ? MediaQuery.of(context).size.width - 200
                    : MediaQuery.of(context).size.width - 130,
              ),
              child: Builder(builder: (context) {
                final customDeco = ChatBubbleStyle.dmDecoration(widget.chatBubble, isSender: true);
                final cardChild = Stack(
                  children: [
                    (widget.messageType == 1 || widget.messageType == 3)
                        ? Container(
                            height: 110,
                            width: 100,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: CachedNetworkImage(
                                    imageUrl: (() {
                                      String url = widget.message.toString();
                                      if (url.isEmpty) return "";
                                      if (url.startsWith('http')) return url;
                                      String base = Constant.BASE_URL;
                                      if (base.endsWith('/')) base = base.substring(0, base.length - 1);
                                      if (url.startsWith('/')) url = url.substring(1);
                                      return '$base/$url';
                                    }()),
                                    fit: BoxFit.contain,
                                    placeholder: (context, url) => const Center(child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
                                    errorWidget: (context, url, error) => const Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.card_giftcard, color: Colors.white, size: 32),
                                        Text("Gift", style: TextStyle(color: Colors.white, fontSize: 10)),
                                      ],
                                    ),
                                  ),
                                ),
                                if (widget.messageType == 1)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 2),
                                    child: Text("🎁 Gift", style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500)),
                                  ),
                                if (widget.messageType == 1 && widget.coin != null && widget.coin != "0")
                                  Container(
                                    margin: const EdgeInsets.only(top: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AppMediaImage(AppImages.coinImages, height: 12),
                                        const SizedBox(width: 4),
                                        Text(
                                          "${widget.coin}",
                                          style: const TextStyle(color: Colors.yellowAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          )
                        : (widget.messageType == 2)
                            ? GestureDetector(
                                onTap: () => Get.to(() => OpenImage(images: widget.message)),
                                child: Padding(
                                  padding: const EdgeInsets.all(3),
                                  child: ClipRRect(
                                    borderRadius: const BorderRadius.all(Radius.circular(12)),
                                    child: CachedNetworkImage(
                                      imageUrl: (() {
                                        String url = widget.message.toString();
                                        if (url.isEmpty) return "";
                                        if (url.startsWith('http')) return url;
                                        String base = Constant.BASE_URL;
                                        if (base.endsWith('/')) base = base.substring(0, base.length - 1);
                                        if (url.startsWith('/')) url = url.substring(1);
                                        return '$base/$url';
                                      }()),
                                      height: 250,
                                      width: 200,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        height: 250,
                                        width: 200,
                                        color: Colors.black12,
                                        child: const Center(child: CircularProgressIndicator(color: Colors.white)),
                                      ),
                                      errorWidget: (context, url, error) => Container(
                                        height: 250,
                                        width: 200,
                                        color: Colors.black12,
                                        child: const Icon(Icons.image_not_supported, color: Colors.white54, size: 40),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : (widget.messageType == 5)
                                ? _videoCallBubble()
                                : DeepLinkRoomService.isRoomInviteMessage(widget.message)
                                    ? _roomInviteBubble()
                                    : Padding(
                                        padding: const EdgeInsets.fromLTRB(12, 10, 45, 20),
                                        child: Text(
                                          widget.message,
                                          style: const TextStyle(fontSize: 16, color: Colors.white),
                                        ),
                                      ),
                    Positioned(
                      bottom: 4,
                      right: 8,
                      child: Text(
                        widget.time,
                        style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.7)),
                      ),
                    ),
                  ],
                );
                if (customDeco != null) {
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: customDeco,
                    child: cardChild,
                  );
                }
                return Card(
                  elevation: 2,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(15),
                          bottomLeft: Radius.circular(15),
                          topRight: Radius.circular(15))),
                  color: ThemeColor.pink,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  child: cardChild,
                );
              }),
            ),
          ),
          _profileAvatar(),
        ],
      ),
    );
  }

  Widget _videoCallBubble() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
      child: Row(
        children: [
          const Icon(Icons.videocam_rounded, color: Colors.white, size: 24),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Video call", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text(widget.message, style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  String? _extractRoomId(String msg) {
    return DeepLinkRoomService.extractRoomId(msg);
  }

  Future<void> _joinLiveRoom(String roomId) async {
    await DeepLinkRoomService.joinLiveRoomById(roomId);
  }

  Widget _roomInviteBubble() {
    final roomId = _extractRoomId(widget.message);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.mic, color: Colors.amberAccent, size: 16),
              SizedBox(width: 6),
              Text(
                "Live Room Invitation",
                style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            widget.message,
            style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.3),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: () {
              if (roomId != null && roomId.isNotEmpty) {
                _joinLiveRoom(roomId);
              } else {
                Fluttertoast.showToast(msg: "Joining room...");
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.login_rounded, color: Colors.black87, size: 15),
                  SizedBox(width: 5),
                  Text(
                    "Join Room",
                    style: TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileAvatar() {
    return AvatarFrameWidget(
      imageUrl: widget.profilePic,
      size: 28,
      frameId: widget.frameId ?? GetStorage().read("currentFrame"),
    );
  }
}
