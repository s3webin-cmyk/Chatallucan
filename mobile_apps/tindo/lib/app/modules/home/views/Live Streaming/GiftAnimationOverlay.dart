import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lottie/lottie.dart';
import 'package:video_player/video_player.dart';
import '../../../../API_Services/app_url.dart';
import '../../../../custom/app_media_widgets.dart';
import '../../../../services/remote_asset_service.dart';

class GiftAnimationOverlay extends StatefulWidget {
  final String senderName;
  final String senderImage;
  final String recipientName;
  final String giftName;
  final String giftImage;
  final String animationUrl;
  final String animationType;
  final String animationStyle;
  final bool isAsset;
  final int multiplier;
  final VoidCallback onDismiss;

  const GiftAnimationOverlay({
    Key? key,
    required this.senderName,
    required this.senderImage,
    required this.recipientName,
    required this.giftName,
    required this.giftImage,
    this.animationUrl = "",
    this.animationType = "none",
    this.animationStyle = "pulse_aura",
    required this.isAsset,
    required this.multiplier,
    required this.onDismiss,
  }) : super(key: key);

  @override
  State<GiftAnimationOverlay> createState() => _GiftAnimationOverlayState();
}

class _GiftAnimationOverlayState extends State<GiftAnimationOverlay>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  VideoPlayerController? _videoController;
  bool _videoReady = false;

  bool _isLocalAssetPath(String rawPath) {
    final img = rawPath.trim();
    if (img.isEmpty || img.startsWith("http://") || img.startsWith("https://")) {
      return false;
    }
    if (img.startsWith("storage/") || img.startsWith("/storage/")) {
      return false;
    }
    return img.startsWith("Images/") ||
        img.startsWith("assets/") ||
        img.startsWith("asset/") ||
        img.contains("icon_");
  }

  String _resolveMedia(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return "";
    if (t.startsWith("http://") || t.startsWith("https://")) return t;
    return Constant.resolveImage(t);
  }

  bool get _hasCustomAnimation => widget.animationUrl.trim().isNotEmpty;

  bool get _isLottieAnimation {
    final raw = widget.animationUrl.trim().toLowerCase();
    return widget.animationType == "lottie" || raw.endsWith(".json");
  }

  bool get _isVideoAnimation {
    final raw = widget.animationUrl.trim().toLowerCase();
    return widget.animationType == "video" ||
        raw.endsWith(".mp4") ||
        raw.endsWith(".webm") ||
        raw.endsWith(".mov");
  }

  Widget _buildGiftArtwork(String rawInput) {
    final raw = rawInput.trim();
    if (_isLocalAssetPath(raw)) {
      return AppMediaImage(
        raw,
        fit: BoxFit.contain,
        fallback: _fallbackGiftWidget(raw),
      );
    }

    final fullUrl = _resolveMedia(raw);
    if (fullUrl.isEmpty) {
      return _fallbackGiftWidget(raw);
    }

    return CachedNetworkImage(
      imageUrl: fullUrl,
      fit: BoxFit.contain,
      placeholder: (context, url) => const Center(
        child: SizedBox(
          width: 40,
          height: 40,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.amber),
        ),
      ),
      errorWidget: (context, url, error) => _fallbackGiftWidget(raw),
    );
  }

  Widget _buildMainAnimationContent() {
    if (_hasCustomAnimation) {
      final rawAnim = widget.animationUrl.trim();
      final resolvedAnim = _resolveMedia(rawAnim);

      if (_isVideoAnimation && resolvedAnim.isNotEmpty) {
        if (_videoReady && _videoController != null && _videoController!.value.isInitialized) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: _videoController!.value.aspectRatio,
              child: RepaintBoundary(
                child: VideoPlayer(_videoController!),
              ),
            ),
          );
        }
        return _buildGiftArtwork(widget.giftImage);
      }

      if (_isLottieAnimation && resolvedAnim.isNotEmpty) {
        return Lottie.network(
          resolvedAnim,
          fit: BoxFit.contain,
          repeat: true,
          errorBuilder: (_, __, ___) => _buildGiftArtwork(widget.giftImage),
        );
      }

      return _buildGiftArtwork(rawAnim);
    }

    return _buildGiftArtwork(widget.giftImage);
  }

  Widget _fallbackGiftWidget(String raw) {
    if (widget.giftName.toLowerCase().contains("tomato") || raw.contains("tomato")) {
      return AppMediaImage(
        "Images/icon_gift_tomato.jpg",
        fit: BoxFit.contain,
        fallback: const Icon(Icons.card_giftcard, size: 90, color: Colors.amber),
      );
    }
    if (raw.contains("emerald")) {
      return AppMediaImage(
        "Images/icon_gift_emerald_box.jpg",
        fit: BoxFit.contain,
        fallback: const Icon(Icons.card_giftcard, size: 90, color: Colors.amber),
      );
    }
    if (raw.contains("cup")) {
      return AppMediaImage(
        "Images/icon_gift_golden_cup.jpg",
        fit: BoxFit.contain,
        fallback: const Icon(Icons.card_giftcard, size: 90, color: Colors.amber),
      );
    }
    if (raw.contains("romance")) {
      return AppMediaImage(
        "Images/icon_gift_romance.jpg",
        fit: BoxFit.contain,
        fallback: const Icon(Icons.card_giftcard, size: 90, color: Colors.amber),
      );
    }
    return const Icon(Icons.card_giftcard, size: 90, color: Colors.amber);
  }

  ImageProvider? _resolveSenderImageProvider(String img) {
    if (img.isEmpty) return null;
    if (img.startsWith("http://") || img.startsWith("https://")) {
      return CachedNetworkImageProvider(img);
    }
    if (img.startsWith("Images/") || img.startsWith("assets/")) {
      return RemoteAssetService.instance.resolveImageProvider(img);
    }
    return CachedNetworkImageProvider(Constant.resolveImage(img));
  }

  List<Color> _auraColors() {
    switch (widget.animationStyle) {
      case "confetti_burst":
        return [Colors.cyanAccent.withOpacity(0.45), Colors.pinkAccent.withOpacity(0.25), Colors.transparent];
      case "fireworks":
        return [Colors.orangeAccent.withOpacity(0.5), Colors.deepPurpleAccent.withOpacity(0.3), Colors.transparent];
      case "heart_shower":
        return [Colors.pinkAccent.withOpacity(0.5), Colors.redAccent.withOpacity(0.25), Colors.transparent];
      case "rocket_launch":
        return [Colors.amberAccent.withOpacity(0.5), Colors.blueAccent.withOpacity(0.25), Colors.transparent];
      case "golden_glow":
        return [const Color(0xFFFFD700).withOpacity(0.55), Colors.amber.withOpacity(0.25), Colors.transparent];
      default:
        return [Colors.amber.withOpacity(0.4), Colors.purpleAccent.withOpacity(0.2), Colors.transparent];
    }
  }

  List<String> _styleParticles() {
    switch (widget.animationStyle) {
      case "confetti_burst":
        return ["🎉", "🎊", "✨", "💎"];
      case "fireworks":
        return ["🎆", "🎇", "✨", "🌟"];
      case "heart_shower":
        return ["💖", "💕", "💘", "🌹"];
      case "rocket_launch":
        return ["🚀", "🔥", "⭐", "✨"];
      case "golden_glow":
        return ["👑", "✨", "💎", "🏆"];
      default:
        return ["✨", "💫", "🌟", "🎁"];
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    if (_hasCustomAnimation && _isVideoAnimation) {
      final resolved = _resolveMedia(widget.animationUrl);
      if (resolved.isNotEmpty) {
        _videoController = VideoPlayerController.networkUrl(
          Uri.parse(resolved),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        );
        _videoController!.initialize().then((_) {
          if (!mounted) return;
          _videoController!.setVolume(0);
          _videoController!.setLooping(true);
          _videoController!.play();
          setState(() => _videoReady = true);
        }, onError: (_) {});
      }
    }

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0),
      end: const Offset(0, 0),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOutBack),
    ));

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.2).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.2, end: 1.0).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.06).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.06, end: 0.0).chain(CurveTween(curve: Curves.easeInBack)),
        weight: 20,
      ),
    ]).animate(_controller);

    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.85, 1.0, curve: Curves.easeOut),
    ));

    _controller.forward().then((_) {
      if (mounted) {
        widget.onDismiss();
      }
    });
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final senderProvider = _resolveSenderImageProvider(widget.senderImage);
    final particles = _styleParticles();

    return RepaintBoundary(
      child: SizedBox.expand(
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Top Announcement Banner
              Positioned(
                top: 100,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A1B9A), Color(0xFF4A148C)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.amber, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.amber.withOpacity(0.4),
                          blurRadius: 15,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor: Colors.purple,
                          backgroundImage: senderProvider,
                          child: senderProvider == null
                              ? const Icon(Icons.person, color: Colors.white, size: 16)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RichText(
                              text: TextSpan(
                                children: [
                                  TextSpan(
                                    text: widget.senderName,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  const TextSpan(
                                    text: " sent ",
                                    style: TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                  TextSpan(
                                    text: "${widget.giftName} ",
                                    style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13),
                                  ),
                                  TextSpan(
                                    text: "x${widget.multiplier}",
                                    style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              "to ${widget.recipientName}",
                              style: const TextStyle(color: Colors.white60, fontSize: 11),
                            ),
                          ],
                        ),
                        const SizedBox(width: 8),
                        Text(particles.first, style: const TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ),

              // Center Animated 3D Gift / Custom Lottie / GIF / Video with cached GPU layers (never rebuilds child 60x/sec)
              Center(
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: SizedBox(
                    width: 260,
                    height: 260,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Static radial glow cached once
                        RepaintBoundary(
                          child: Container(
                            width: 230,
                            height: 230,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: _auraColors(),
                                stops: const [0.2, 0.6, 1.0],
                              ),
                            ),
                          ),
                        ),
                        // Orbiting particle ring driven natively via RotationTransition
                        RepaintBoundary(
                          child: RotationTransition(
                            turns: _controller,
                            child: SizedBox(
                              width: 216,
                              height: 216,
                              child: Stack(
                                children: [
                                  Align(alignment: Alignment.topCenter, child: Text(particles[0], style: const TextStyle(fontSize: 20))),
                                  Align(alignment: Alignment.centerRight, child: Text(particles[1], style: const TextStyle(fontSize: 20))),
                                  Align(alignment: Alignment.bottomCenter, child: Text(particles[2], style: const TextStyle(fontSize: 20))),
                                  Align(alignment: Alignment.centerLeft, child: Text(particles[3], style: const TextStyle(fontSize: 20))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // Artwork / Animation cached outside animation tick
                        RepaintBoundary(
                          child: SizedBox(
                            width: 195,
                            height: 195,
                            child: _buildMainAnimationContent(),
                          ),
                        ),
                        // Multiplier Bubble
                        if (widget.multiplier > 1)
                          Positioned(
                            bottom: 16,
                            right: 24,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFFD600), Color(0xFFFF6D00)],
                                ),
                                borderRadius: BorderRadius.circular(15),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.5),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Text(
                                "x${widget.multiplier}",
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 18,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
