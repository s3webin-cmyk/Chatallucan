import 'package:flutter/material.dart';
import 'OfficialBadgesModalBottomSheet.dart';

class OfficialBadgeWidget extends StatelessWidget {
  final String title;
  final String? badgeType;
  final double fontSize;
  final EdgeInsetsGeometry padding;
  final bool showStar;
  final Map<String, dynamic>? userProfile;
  final bool isOwner;
  final VoidCallback? onTap;

  const OfficialBadgeWidget({
    Key? key,
    this.title = "Official",
    this.badgeType,
    this.fontSize = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
    this.showStar = true,
    this.userProfile,
    this.isOwner = false,
    this.onTap,
  }) : super(key: key);

  static bool isHiddenVolunteerBadge(String? badgeType, String? badgeTitle) {
    final t = (badgeType ?? '').toLowerCase().trim();
    final title = (badgeTitle ?? '').toLowerCase().trim();
    return t == 'volunteer' ||
        t == 'volunteer_captain' ||
        title.contains('volunteer');
  }

  static bool isOfficialUser(dynamic profile) {
    if (profile == null) return false;
    if (profile is Map) {
      if (isHiddenVolunteerBadge(
        profile['officialBadgeType']?.toString(),
        profile['officialBadgeTitle']?.toString(),
      )) {
        return false;
      }
      return profile['isOfficial'] == true ||
          profile['isAppAdmin'] == true ||
          profile['isAgent'] == true ||
          profile['isAdmin'] == true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    String resolvedType = badgeType ?? (userProfile?["officialBadgeType"] ?? "official");
    String resolvedTitle = title.isNotEmpty ? title : (userProfile?["officialBadgeTitle"] ?? "Official");
    if (isHiddenVolunteerBadge(resolvedType, resolvedTitle)) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: onTap ??
          () {
            OfficialBadgesModalBottomSheet.show(
              context,
              userProfile: userProfile,
              isOwner: isOwner,
            );
          },
      child: OfficialBadgePill(
        badgeType: resolvedType,
        title: resolvedTitle,
        fontSize: fontSize,
        padding: padding,
      ),
    );
  }
}

/// Official Pill Graphic representation matching Images 1, 2, 3, 4
class OfficialBadgePill extends StatelessWidget {
  final String badgeType;
  final String title;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const OfficialBadgePill({
    Key? key,
    required this.badgeType,
    required this.title,
    this.fontSize = 10,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  }) : super(key: key);

  List<Color> get _gradientColors {
    switch (badgeType.toLowerCase()) {
      case "superstar_host":
        return const [Color(0xFFFF9800), Color(0xFFFF5722), Color(0xFFE91E63)];
      case "trainee_host":
        return const [Color(0xFFB87333), Color(0xFFD4AF37), Color(0xFFC5832B)];
      case "volunteer_captain":
        return const [Color(0xFFD32F2F), Color(0xFFC2185B), Color(0xFF880E4F)];
      case "diamond_agency":
        return const [Color(0xFF1E88E5), Color(0xFF5E35B1), Color(0xFF8E24AA)];
      case "volunteer":
        return const [Color(0xFFEC407A), Color(0xFFF48FB1), Color(0xFFD81B60)];
      case "official":
      default:
        return const [Color(0xFF9C27B0), Color(0xFFBA68C8), Color(0xFFAB47BC)];
    }
  }

  Widget get _iconWidget {
    switch (badgeType.toLowerCase()) {
      case "superstar_host":
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFFF1744),
          ),
          child: const Icon(Icons.favorite, size: 10, color: Colors.white),
        );
      case "trainee_host":
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFD4AF37),
          ),
          child: const Icon(Icons.favorite, size: 10, color: Colors.white),
        );
      case "volunteer_captain":
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white24,
          ),
          child: const Icon(Icons.shield_rounded, size: 10, color: Colors.white),
        );
      case "diamond_agency":
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF00E5FF),
          ),
          child: const Icon(Icons.diamond_rounded, size: 10, color: Colors.white),
        );
      case "volunteer":
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white30,
          ),
          child: const Icon(Icons.favorite_rounded, size: 10, color: Colors.white),
        );
      case "official":
      default:
        return Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
            ),
            border: Border.all(color: Colors.white, width: 0.6),
          ),
          child: const Icon(Icons.star_rounded, size: 9, color: Colors.purple),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _gradientColors,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withOpacity(0.6),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: _gradientColors.first.withOpacity(0.35),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _iconWidget,
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white,
                fontSize: fontSize,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
                shadows: const [
                  Shadow(color: Colors.black45, blurRadius: 2, offset: Offset(0, 1)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Official Avatar Top Ribbon/Wing Badge (Matching Image 2 avatar top)
class OfficialAvatarRibbon extends StatelessWidget {
  final double size;
  const OfficialAvatarRibbon({Key? key, this.size = 20}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5B247A), Color(0xFF1BCEDF)],
        ),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.5),
            blurRadius: 4,
          ),
        ],
      ),
      child: const Text(
        "Official!",
        style: TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
