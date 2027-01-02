import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class GlobalRoomOverlay extends StatelessWidget {
  const GlobalRoomOverlay({Key? key}) : super(key: key);

  String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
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

  Widget _buildFallbackAvatar() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF4A148C), Color(0xFF2E1A47)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: const Center(
        child: Icon(Icons.mic_rounded, color: Colors.white70, size: 28),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // ONLY render if there is an active room AND it is currently MINIMIZED!
      if (globalRoomManager.activeRoom.value == null || !globalRoomManager.isMinimized.value) {
        return const SizedBox.shrink();
      }

      final rawRoomImg = globalRoomManager.roomImage.value.trim();
      final rawHostImg = globalRoomManager.hostImage.value.trim();
      final resolvedUrl = _resolveImageStatic(rawRoomImg.isNotEmpty ? rawRoomImg : rawHostImg);

      return Align(
        alignment: Alignment.bottomLeft,
        child: Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 82),
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: () => globalRoomManager.maximizeRoom(),
              child: Container(
                width: 76,
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF821CED), width: 1.6),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.55),
                      blurRadius: 10,
                      spreadRadius: 2,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Broadcaster / Room DP image filling tile
                      if (resolvedUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: resolvedUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => _buildFallbackAvatar(),
                          errorWidget: (context, url, error) => _buildFallbackAvatar(),
                        )
                      else
                        _buildFallbackAvatar(),
                      // Subtle bottom gradient for equalizer readability
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 34,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Colors.transparent, Colors.black.withOpacity(0.85)],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      // Live Sound Wave / Audio Equalizer at bottom-left matching screenshot
                      const Positioned(
                        left: 8,
                        bottom: 8,
                        child: _EqualizerBars(),
                      ),
                      // Small close icon on top-right
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => globalRoomManager.closeRoom(),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.75),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded, color: Colors.white, size: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _EqualizerBars extends StatefulWidget {
  const _EqualizerBars({Key? key}) : super(key: key);

  @override
  State<_EqualizerBars> createState() => _EqualizerBarsState();
}

class _EqualizerBarsState extends State<_EqualizerBars> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double v = _controller.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 3,
              height: 6 + (v * 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 3,
              height: 16 - (v * 9),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 3,
              height: 8 + (v * 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        );
      },
    );
  }
}
