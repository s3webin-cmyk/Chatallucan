import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../../API_Services/app_url.dart';

class GiftAnimationOverlay extends StatefulWidget {
  final String senderName;
  final String senderImage;
  final String recipientName;
  final String giftName;
  final String giftImage;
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
    required this.isAsset,
    required this.multiplier,
    required this.onDismiss,
  }) : super(key: key);

  @override
  State<GiftAnimationOverlay> createState() => _GiftAnimationOverlayState();
}

class _GiftAnimationOverlayState extends State<GiftAnimationOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool get _isLocalAsset {
    final img = widget.giftImage.trim();
    return widget.isAsset ||
        img.startsWith("Images/") ||
        img.startsWith("assets/") ||
        img.startsWith("asset/") ||
        (!img.startsWith("http://") &&
            !img.startsWith("https://") &&
            (img.endsWith(".jpg") ||
                img.endsWith(".png") ||
                img.endsWith(".jpeg") ||
                img.endsWith(".webp") ||
                img.endsWith(".gif") ||
                img.contains("icon_")));
  }

  Widget _buildGiftArtwork() {
    final raw = widget.giftImage.trim();
    if (_isLocalAsset) {
      return Image.asset(
        raw,
        fit: BoxFit.contain,
        errorBuilder: (ctx, err, stack) {
          if (widget.giftName.toLowerCase().contains("tomato") || raw.contains("tomato")) {
            return Image.asset("Images/icon_gift_tomato.jpg", fit: BoxFit.contain);
          }
          if (raw.contains("emerald")) {
            return Image.asset("Images/icon_gift_emerald_box.jpg", fit: BoxFit.contain);
          }
          if (raw.contains("cup")) {
            return Image.asset("Images/icon_gift_golden_cup.jpg", fit: BoxFit.contain);
          }
          if (raw.contains("romance")) {
            return Image.asset("Images/icon_gift_romance.jpg", fit: BoxFit.contain);
          }
          return const Icon(Icons.card_giftcard, size: 90, color: Colors.amber);
        },
      );
    }

    String fullUrl = raw;
    if (!fullUrl.startsWith("http://") && !fullUrl.startsWith("https://")) {
      fullUrl = "${Constant.BASE_URL}$fullUrl";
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
      errorWidget: (context, url, error) {
        if (widget.giftName.toLowerCase().contains("tomato") || raw.contains("tomato")) {
          return Image.asset("Images/icon_gift_tomato.jpg", fit: BoxFit.contain);
        }
        if (raw.contains("emerald")) {
          return Image.asset("Images/icon_gift_emerald_box.jpg", fit: BoxFit.contain);
        }
        if (raw.contains("cup")) {
          return Image.asset("Images/icon_gift_golden_cup.jpg", fit: BoxFit.contain);
        }
        if (raw.contains("romance")) {
          return Image.asset("Images/icon_gift_romance.jpg", fit: BoxFit.contain);
        }
        return const Icon(Icons.card_giftcard, size: 90, color: Colors.amber);
      },
    );
  }

  ImageProvider? _resolveSenderImageProvider(String img) {
    if (img.isEmpty) return null;
    if (img.startsWith("http://") || img.startsWith("https://")) {
      return NetworkImage(img);
    }
    if (img.startsWith("Images/") || img.startsWith("assets/")) {
      return AssetImage(img);
    }
    return NetworkImage("${Constant.BASE_URL}$img");
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    // Banner slides down from top
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1.0),
      end: const Offset(0, 0),
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.25, curve: Curves.easeOutBack),
    ));

    // Gift scales up in center with bounce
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
        tween: Tween<double>(begin: 1.0, end: 1.05).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.05, end: 0.0).chain(CurveTween(curve: Curves.easeInBack)),
        weight: 20,
      ),
    ]).animate(_controller);

    // Fade out at end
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
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final senderProvider = _resolveSenderImageProvider(widget.senderImage);

    return SizedBox.expand(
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
                          child: senderProvider == null ? const Icon(Icons.person, color: Colors.white, size: 16) : null,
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
                        const Text("✨", style: TextStyle(fontSize: 16)),
                      ],
                    ),
                  ),
                ),
              ),

              // Center Animated 3D Gift with Aura
              Center(
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Radial Aura / Sparkle glow behind gift
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              Colors.amber.withOpacity(0.4),
                              Colors.purpleAccent.withOpacity(0.2),
                              Colors.transparent,
                            ],
                            stops: const [0.2, 0.6, 1.0],
                          ),
                        ),
                      ),
                      // 3D Gift Artwork
                      SizedBox(
                        width: 170,
                        height: 170,
                        child: _buildGiftArtwork(),
                      ),
                      // Multiplier Bubble
                      if (widget.multiplier > 1)
                        Positioned(
                          bottom: 10,
                          right: 20,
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
            ],
          ),
        ),
      ),
    );
  }
}
