import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/openImage.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';
import 'room_invite_card.dart';

class ReceiverMessageBubble extends StatefulWidget {
  final String message;
  final String time;
  final String profilePic;
  final int messageType;
  final int? callType;
  final String? coin;
  final dynamic frameId;
  final String? chatBubble;

  const ReceiverMessageBubble({
    Key? key,
    required this.message,
    required this.time,
    required this.profilePic,
    required this.messageType,
    this.callType,
    this.coin,
    this.frameId,
    this.chatBubble,
  }) : super(key: key);

  @override
  State<ReceiverMessageBubble> createState() => _ReceiverMessageBubbleState();
}

class _SharedReceiverAudioManager {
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

class _ReceiverMessageBubbleState extends State<ReceiverMessageBubble> {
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
      builder: (_) => _ReceiverChatVideoDialog(videoUrl: url),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _profileAvatar(),
          const SizedBox(width: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (widget.messageType == 5) ? MediaQuery.of(context).size.width - 200 : MediaQuery.of(context).size.width - 130,
              ),
              child: Builder(builder: (context) {
                final customDeco = ChatBubbleStyle.dmDecoration(widget.chatBubble, isSender: false);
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
                                    placeholder: (context, url) => const Center(child: CircularProgressIndicator(color: ThemeColor.pink, strokeWidth: 2)),
                                    errorWidget: (context, url, error) => Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.card_giftcard, color: ThemeColor.pink, size: 32),
                                        const Text("Gift", style: TextStyle(color: ThemeColor.pink, fontSize: 10)),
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
                                        const Icon(Icons.stars, color: Colors.cyanAccent, size: 12),
                                        const SizedBox(width: 4),
                                        Text(
                                          "${widget.coin}",
                                          style: const TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          )
                        : (widget.messageType == 2)
                            ? _imageBubble()
                            : (widget.messageType == 3)
                                ? _videoMediaBubble()
                                : (widget.messageType == 4)
                                    ? _audioBubble()
                                    : (widget.messageType == 5)
                                        ? _videoCallBubble()
                                        : DeepLinkRoomService.isRoomInviteMessage(widget.message)
                                            ? _roomInviteBubble()
                                            : _textBubble(),
                    Positioned(
                      bottom: 4,
                      right: 12,
                      child: Text(
                        widget.time,
                        style: TextStyle(
                          fontSize: 9,
                          color: (widget.messageType == 2) ? Colors.white : Colors.white.withOpacity(0.6),
                        ),
                      ),
                    )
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
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(15), bottomRight: Radius.circular(15), topRight: Radius.circular(15))),
                  color: ThemeColor.graymidum,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  child: cardChild,
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _textBubble() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 45, 20),
      child: Text(widget.message, style: const TextStyle(fontSize: 16, color: Colors.white)),
    );
  }

  Widget _imageBubble() {
    return GestureDetector(
      onTap: () => Get.to(OpenImage(images: widget.message)),
      child: Padding(
        padding: const EdgeInsets.all(4),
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
              child: const Center(child: CircularProgressIndicator(color: ThemeColor.pink)),
            ),
            errorWidget: (context, url, error) => Container(
              height: 250,
              width: 200,
              color: Colors.black12,
              child: const Icon(Icons.image_not_supported, color: ThemeColor.pink, size: 40),
            ),
          ),
        ),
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
      valueListenable: _SharedReceiverAudioManager.activeUrlNotifier,
      builder: (context, activeUrl, _) {
        final isPlaying = activeUrl != null && activeUrl == resolved;
        return InkWell(
          onTap: () => _SharedReceiverAudioManager.togglePlay(resolved),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 48, 20),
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
              Text(widget.message, style: TextStyle(color: ThemeColor.grayIcon, fontSize: 12)),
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
      frameId: widget.frameId,
    );
  }
}

class _ReceiverChatVideoDialog extends StatefulWidget {
  final String videoUrl;
  const _ReceiverChatVideoDialog({required this.videoUrl});

  @override
  State<_ReceiverChatVideoDialog> createState() => _ReceiverChatVideoDialogState();
}

class _ReceiverChatVideoDialogState extends State<_ReceiverChatVideoDialog> {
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
