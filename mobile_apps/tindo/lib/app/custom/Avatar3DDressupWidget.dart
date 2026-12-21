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

    return SizedBox(
      height: widget.height,
      child: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_animController.value);
          final floatOffset = (t - 0.5) * 8.0; // smooth vertical hover
          final scale = 0.985 + (t * 0.03); // gentle breathing scale
          final glowOpacity = 0.22 + (t * 0.22);

          return Stack(
            alignment: Alignment.topCenter,
            children: [
              // Animated live dressup aura
              Positioned(
                top: 10,
                child: Container(
                  width: 185,
                  height: 185,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        glowColors[0].withOpacity(glowOpacity),
                        glowColors[1].withOpacity(glowOpacity * 0.5),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),

              // Floating animated sparkle accents
              Positioned(
                top: 16 + floatOffset * 0.5,
                left: 64,
                child: Icon(
                  Icons.auto_awesome,
                  size: 16,
                  color: glowColors[0].withOpacity(0.55 + t * 0.4),
                ),
              ),
              Positioned(
                top: 38 - floatOffset * 0.5,
                right: 64,
                child: Icon(
                  Icons.star_rounded,
                  size: 15,
                  color: glowColors[1].withOpacity(0.55 + (1 - t) * 0.4),
                ),
              ),

              GestureDetector(
                onTap: () {
                  DressupStoreBottomSheet.show(
                    context,
                    onEquipped: () {
                      widget.onDressupChanged?.call();
                    },
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Transform.translate(
                      offset: Offset(0, floatOffset),
                      child: Transform.scale(
                        scale: scale,
                        child: Container(
                          height: widget.height - 40,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: LinearGradient(
                              colors: [
                                glowColors[0].withOpacity(0.55),
                                glowColors[1].withOpacity(0.55),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: glowColors[0].withOpacity(0.28),
                                blurRadius: 16,
                                spreadRadius: 1,
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(19),
                            child: AppMediaImage(
                              assetSource,
                              fit: BoxFit.contain,
                              fallback: AppMediaImage(
                                "Images/avatar_3d_casual.jpg",
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3.5),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: glowColors),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: glowColors[0].withOpacity(0.32),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.checkroom_rounded, color: Colors.white, size: 12),
                          const SizedBox(width: 4),
                          Text(
                            widget.isOwner ? "Dress Up • $outfitTitle" : "Live: $outfitTitle",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
