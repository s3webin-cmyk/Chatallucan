import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/DressupStoreBottomSheet.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';

class Avatar3DDressupWidget extends StatefulWidget {
  final String? currentDressup;
  final String? gender;
  final bool isOwner;
  final String? targetUserId;
  final double height;
  final VoidCallback? onDressupChanged;

  const Avatar3DDressupWidget({
    Key? key,
    this.currentDressup = "casual_tank",
    this.gender = "male",
    this.isOwner = true,
    this.targetUserId,
    this.height = 240,
    this.onDressupChanged,
  }) : super(key: key);

  static String resolveAssetForOutfit(String? currentDressup, String? gender) {
    final outfit = (currentDressup ?? "casual_tank").trim();
    final isFemale = gender?.toLowerCase().trim() == "female";

    if (isFemale && (outfit == "casual_tank" || outfit == "summer_beach" || outfit == "angel_white")) {
      return "Images/avatar_3d_female.jpg";
    }

    switch (outfit) {
      case "cyber_neon":
        return "Images/avatar_3d_cyber.jpg";
      case "royal_tuxedo":
      case "warrior_gold":
        return "Images/avatar_3d_tuxedo.jpg";
      case "casual_tank":
      case "summer_beach":
      case "angel_white":
      default:
        return "Images/avatar_3d_casual.jpg";
    }
  }

  static String resolveTitleForOutfit(String? currentDressup) {
    switch ((currentDressup ?? "casual_tank").trim()) {
      case "cyber_neon":
        return "Cyber Neon Streetwear";
      case "royal_tuxedo":
        return "Royal Golden Tuxedo";
      case "summer_beach":
        return "Summer Sunset Breeze";
      case "warrior_gold":
        return "Golden Gladiator Armor";
      case "angel_white":
        return "Celestial Angel Wings";
      case "casual_tank":
      default:
        return "Sporty Tank & Shorts";
    }
  }

  static List<Color> resolveGlowColors(String? currentDressup) {
    switch ((currentDressup ?? "casual_tank").trim()) {
      case "cyber_neon":
        return [const Color(0xFF00E5FF), const Color(0xFFD500F9)];
      case "royal_tuxedo":
      case "warrior_gold":
        return [const Color(0xFFFFD700), const Color(0xFFFF8F00)];
      case "angel_white":
        return [const Color(0xFF80D8FF), const Color(0xFFE0F7FA)];
      case "summer_beach":
        return [const Color(0xFFFF7043), const Color(0xFFFFCA28)];
      case "casual_tank":
      default:
        return [const Color(0xFF7C4DFF), const Color(0xFF536DFE)];
    }
  }

  static String resolveSourceForOutfit(String? currentDressup, String? gender) {
    final outfit = (currentDressup ?? "casual_tank").trim();
    final isFemale = gender?.toLowerCase().trim() == "female";
    final list = RemoteAssetService.instance.dressups;
    for (final d in list) {
      if ((d['key'] ?? d['id'] ?? '').toString().trim() == outfit) {
        final meta = d['meta'] is Map ? d['meta'] as Map : const {};
        final femaleUrl = (meta['femaleUrl'] ?? d['femaleImageUrl'] ?? '').toString().trim();
        if (isFemale && femaleUrl.isNotEmpty) return femaleUrl;
        final url = (d['url'] ?? d['imageUrl'] ?? '').toString().trim();
        if (url.isNotEmpty) return url;
      }
    }
    return resolveAssetForOutfit(currentDressup, gender);
  }

  @override
  State<Avatar3DDressupWidget> createState() => _Avatar3DDressupWidgetState();
}

class _Avatar3DDressupWidgetState extends State<Avatar3DDressupWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assetSource = Avatar3DDressupWidget.resolveSourceForOutfit(
      widget.currentDressup,
      widget.gender,
    );
    final outfitTitle = Avatar3DDressupWidget.resolveTitleForOutfit(
      widget.currentDressup,
    );
    final glowColors = Avatar3DDressupWidget.resolveGlowColors(
      widget.currentDressup,
    );

    return GestureDetector(
      onTap: () {
        DressupStoreBottomSheet.show(
          context,
          onEquipped: () {
            widget.onDressupChanged?.call();
          },
        );
      },
      child: Container(
        width: double.infinity,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              glowColors[0].withOpacity(0.24),
              glowColors[1].withOpacity(0.16),
              const Color(0xFF151428),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(
            color: glowColors[0].withOpacity(0.35),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: glowColors[0].withOpacity(0.18),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: AnimatedBuilder(
            animation: _animController,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_animController.value);
              final floatOffset = (t - 0.5) * 6.0;
              final glowOpacity = 0.25 + (t * 0.2);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Soft full-card studio radial backdrop
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -0.15),
                          radius: 0.95,
                          colors: [
                            glowColors[0].withOpacity(glowOpacity),
                            glowColors[1].withOpacity(glowOpacity * 0.45),
                            const Color(0xFF161529),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Ambient sparkles across the back card
                  Positioned(
                    top: 18 + floatOffset * 0.5,
                    left: 24,
                    child: Icon(
                      Icons.auto_awesome,
                      size: 18,
                      color: glowColors[0].withOpacity(0.6 + t * 0.35),
                    ),
                  ),
                  Positioned(
                    top: 30 - floatOffset * 0.5,
                    right: 24,
                    child: Icon(
                      Icons.star_rounded,
                      size: 17,
                      color: glowColors[1].withOpacity(0.6 + (1 - t) * 0.35),
                    ),
                  ),

                  // Full-height character showcased cleanly on the back card (no head/legs cropping)
                  Positioned.fill(
                    top: 8,
                    bottom: 36,
                    child: Transform.translate(
                      offset: Offset(0, floatOffset * 0.6),
                      child: AppMediaImage(
                        assetSource,
                        fit: BoxFit.contain,
                        alignment: Alignment.center,
                        fallback: AppMediaImage(
                          "Images/avatar_3d_casual.jpg",
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),

                  // Bottom scrim gradient for readability
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 68,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity(0.55),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Bottom outfit pill + Change / Events hint
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 10,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: glowColors),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: glowColors[0].withOpacity(0.35),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.checkroom_rounded, color: Colors.white, size: 13),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    widget.isOwner ? "Dress Up • $outfitTitle" : "Look: $outfitTitle",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (widget.isOwner) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white38, width: 0.8),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.card_giftcard_rounded, color: Colors.amberAccent, size: 12),
                                SizedBox(width: 4),
                                Text(
                                  "Events & Wardrobe",
                                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
