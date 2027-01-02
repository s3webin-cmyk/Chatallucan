import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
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
import 'room_invite_card.dart';

class SenderMessageBubble extends StatefulWidget {
  final String message;
  final String time;
  final String profilePic;
  final int messageType;
  final int index;
  final String? coin;
  final dynamic frameId;
  final String? chatBubble;
  final bool isRead;
  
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
    this.isRead = false,
  }) : super(key: key);

  @override
  State<SenderMessageBubble> createState() => _SenderMessageBubbleState();
}

class _SharedSenderAudioManager {
  static AudioPlayer? _player;
  static String? activeUrl;
  static final ValueNotifier<String?> activeUrlNotifier = ValueNotifier<String?>(null);

  static Future<void> togglePlay(String url) async {
    if (url.trim().isEmpty) return;
    _player ??= AudioPlayer();
    if (activeUrl == url && _player!.playing) {
      await _player!.pause();
      activeUrl = null;
      activeUrlNotifier.value = null;
      return;
    }
    try {
      activeUrl = url;
      activeUrlNotifier.value = url;
      await _player!.setUrl(url);
      await _player!.play();
      activeUrl = null;
      activeUrlNotifier.value = null;
    } catch (_) {
      activeUrl = null;
      activeUrlNotifier.value = null;
    }
  }
}

class _SenderMessageBubbleState extends State<SenderMessageBubble> {
  String _resolveMediaUrl(String raw) {
    String url = raw.trim();
    if (url.isEmpty) return "";
    if (url.startsWith('http')) return url;
    String base = Constant.BASE_URL;
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);
    if (url.startsWith('/')) url = url.substring(1);
    return '$base/$url';
  }

  void _openVideoDialog(String url) {
    if (url.isEmpty) return;
    showDialog(
      context: context,
      builder: (_) => _ChatVideoPreviewDialog(videoUrl: url),
    );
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
                    (widget.messageType == 1)
                        ? Container(
                            height: 110,
                            width: 100,
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: CachedNetworkImage(
                                    imageUrl: _resolveMediaUrl(widget.message),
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
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Text("🎁 Gift", style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500)),
                                ),
                                if (widget.coin != null && widget.coin != "0")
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
                                      imageUrl: _resolveMediaUrl(widget.message),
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
                            : (widget.messageType == 3)
                                ? _videoMediaBubble()
                                : (widget.messageType == 4)
                                    ? _audioBubble()
                                    : (widget.messageType == 5)
                                        ? _videoCallBubble()
                                        : DeepLinkRoomService.isRoomInviteMessage(widget.message)
                                            ? _roomInviteBubble()
                                            : Padding(
                                                padding: const EdgeInsets.fromLTRB(12, 10, 58, 20),
                                                child: Text(
                                                  widget.message,
                                                  style: const TextStyle(fontSize: 16, color: Colors.white),
                                                ),
                                              ),
                    Positioned(
                      bottom: 4,
                      right: 8,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.time,
                            style: TextStyle(fontSize: 9, color: Colors.white.withOpacity(0.75)),
                          ),
                          const SizedBox(width: 3),
                          Icon(
                            widget.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                            size: 13,
                            color: widget.isRead
                                ? const Color(0xFF4FC3F7)
                                : Colors.white.withOpacity(0.7),
                          ),
                        ],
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

  Widget _videoMediaBubble() {
    final resolved = _resolveMediaUrl(widget.message);
    return GestureDetector(
      onTap: () => _openVideoDialog(resolved),
      child: Container(
        width: 190,
        height: 120,
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 48),
            Positioned(
              left: 10,
              bottom: 8,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_rounded, color: Colors.white70, size: 14),
                  SizedBox(width: 4),
                  Text("Video", style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _audioBubble() {
    final resolved = _resolveMediaUrl(widget.message);
    return ValueListenableBuilder<String?>(
      valueListenable: _SharedSenderAudioManager.activeUrlNotifier,
      builder: (context, activeUrl, _) {
        final isPlaying = activeUrl != null && activeUrl == resolved;
        return InkWell(
          onTap: () => _SharedSenderAudioManager.togglePlay(resolved),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 62, 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                  color: Colors.white,
                  size: 28,
                ),
                const SizedBox(width: 8),
                const Text(
                  "Voice message",
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        );
      },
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
    return RoomInviteBoxCard(rawMessage: widget.message);
  }

  Widget _profileAvatar() {
    return AvatarFrameWidget(
      imageUrl: widget.profilePic,
      size: 28,
      frameId: widget.frameId ?? GetStorage().read("currentFrame"),
    );
  }
}

class _ChatVideoPreviewDialog extends StatefulWidget {
  final String videoUrl;
  const _ChatVideoPreviewDialog({required this.videoUrl});

  @override
  State<_ChatVideoPreviewDialog> createState() => _ChatVideoPreviewDialogState();
}

class _ChatVideoPreviewDialogState extends State<_ChatVideoPreviewDialog> {
  VideoPlayerController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    final ctrl = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
    _controller = ctrl;
    ctrl.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      ctrl.play();
    }).catchError((_) {
      if (mounted) setState(() => _hasError = true);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = _controller;
    return Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_hasError)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text("Unable to play video", style: TextStyle(color: Colors.white70)),
            )
          else if (ctrl != null && ctrl.value.isInitialized)
            AspectRatio(
              aspectRatio: ctrl.value.aspectRatio > 0 ? ctrl.value.aspectRatio : 16 / 9,
              child: VideoPlayer(ctrl),
            )
          else
            const Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(color: Colors.white),
            ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}
