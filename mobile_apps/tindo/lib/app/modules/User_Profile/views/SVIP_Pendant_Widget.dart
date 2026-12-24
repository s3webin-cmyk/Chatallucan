import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';

class SVIPPendantWidget extends StatelessWidget {
  final String imageUrl;
  final int level;
  final double size;
  final String? frameId;

  const SVIPPendantWidget({
    Key? key,
    required this.imageUrl,
    required this.level,
    this.size = 50,
    this.frameId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool hasCustomFrame = frameId != null && frameId != "";
    bool hasLevelFrame = level >= 61;

    if (!hasCustomFrame && !hasLevelFrame) {
      return _buildProfileOnly();
    }

    if (hasCustomFrame && AvatarFrameRegistry.getFrame(frameId) != null) {
      return AvatarFrameWidget(
        imageUrl: imageUrl,
        size: size,
        frameId: frameId,
        animate: true,
      );
    }

    return _buildWithFrame(hasCustomFrame);
  }

  /// Builds the profile photo with a proper decorative ring AROUND it
  Widget _buildWithFrame(bool isCustom) {
    final frameColor = _getFrameColor(isCustom);
    final gradientColors = _getGradientColors(isCustom, frameColor);
    final ringThickness = size * 0.07; // ~7% of avatar size
    final totalSize = size + ringThickness * 2 + 4; // photo + ring + gap

    return SizedBox(
      width: totalSize,
      height: totalSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // === OUTER GLOW LAYER ===
          Container(
            width: totalSize,
            height: totalSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: frameColor.withOpacity(0.55),
                  blurRadius: 18,
                  spreadRadius: 3,
                ),
                BoxShadow(
                  color: frameColor.withOpacity(0.2),
                  blurRadius: 30,
                  spreadRadius: 6,
                ),
              ],
            ),
          ),

          // === FRAME RING (gradient sweep around the photo) ===
          Container(
            width: totalSize,
            height: totalSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(
                colors: gradientColors,
                stops: const [0.0, 0.33, 0.66, 1.0],
              ),
            ),
          ),

          // === WHITE GAP BETWEEN RING AND PHOTO ===
          Container(
            width: totalSize - ringThickness * 0.5,
            height: totalSize - ringThickness * 0.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              // Subtle dark gap instead of bright white for premium look
              color: const Color(0xFF1A1A2E),
            ),
          ),

          // === PROFILE PHOTO ===
          Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(shape: BoxShape.circle),
            child: ClipOval(
              child: imageUrl.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          Container(color: Colors.grey[800]),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.person, color: Colors.white, size: 36),
                    )
                  : const Icon(Icons.person, color: Colors.white, size: 36),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds just the profile photo without a frame
  Widget _buildProfileOnly() {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(shape: BoxShape.circle),
      child: ClipOval(
        child: imageUrl.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                placeholder: (context, url) => Container(color: Colors.grey[800]),
                errorWidget: (context, url, error) =>
                    const Icon(Icons.person, color: Colors.white, size: 36),
              )
            : const Icon(Icons.person, color: Colors.white, size: 36),
      ),
    );
  }

  Color _getFrameColor(bool isCustom) {
    if (isCustom) {
      if (frameId!.contains("silver")) return Colors.grey.shade400;
      if (frameId!.contains("gold")) return Colors.amber;
      if (frameId!.contains("diamond")) return Colors.blue.shade300;
      if (frameId!.contains("elite")) return const Color(0xFFBB86FC);
    } else {
      if (level >= 91) return const Color(0xFFFFD700);
      if (level >= 81) return const Color(0xFFC0C0C0);
      if (level >= 71) return const Color(0xFFCD7F32);
    }
    return Colors.blue;
  }

  List<Color> _getGradientColors(bool isCustom, Color base) {
    if (isCustom) {
      if (frameId!.contains("silver")) {
        return [Colors.white, Colors.grey.shade300, Colors.grey.shade600, Colors.white];
      }
      if (frameId!.contains("gold")) {
        return [Colors.yellow.shade100, Colors.amber, Colors.orange.shade700, Colors.yellow.shade200];
      }
      if (frameId!.contains("diamond")) {
        return [Colors.white, Colors.blue.shade200, Colors.cyan.shade400, Colors.white];
      }
      if (frameId!.contains("elite")) {
        return [const Color(0xFFE040FB), const Color(0xFF7B1FA2), const Color(0xFF311B92), const Color(0xFFE040FB)];
      }
    }
    return [base.withOpacity(0.7), base, base.withOpacity(0.9), base.withOpacity(0.7)];
  }
}
