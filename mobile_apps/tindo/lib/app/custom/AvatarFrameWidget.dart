import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:get_storage/get_storage.dart';

/// Extensible Avatar Frame definition
class AvatarFrameItem {
  final String id;
  final String name;
  final String category;
  final String? assetPath;
  final String? networkUrl;
  final Color primaryColor;
  final Color secondaryColor;
  final String description;
  final int price;
  final String unlockHint;
  final bool isFree;
  final String currency;
  final int minLevel;
  final int vipRequirement;
  final String unlockType;
  final bool inBackpack;

  const AvatarFrameItem({
    required this.id,
    required this.name,
    this.category = 'Standard',
    this.assetPath,
    this.networkUrl,
    this.primaryColor = const Color(0xFFFFD700),
    this.secondaryColor = const Color(0xFFFFA000),
    this.description = '',
    this.price = 0,
    this.unlockHint = 'Store Purchase or VIP Level',
    this.isFree = false,
    this.currency = 'coin',
    this.minLevel = 1,
    this.vipRequirement = 0,
    this.unlockType = 'coin',
    this.inBackpack = true,
  });
}

/// Global Registry for all Avatar Frames with extensible slots
class AvatarFrameRegistry {
  static final Map<String, AvatarFrameItem> _frames = {
    // 16 Unique VIP Avatar Frames
    'vip_badge_1': const AvatarFrameItem(
      id: 'vip_badge_1',
      name: 'Azure Wings VIP 1 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_1.png',
      primaryColor: Color(0xFF00E5FF),
      secondaryColor: Color(0xFF00B0FF),
      description: 'Luminous cyan winged shield VIP avatar frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 1 (9,000 Points)',
    ),
    'vip_badge_2': const AvatarFrameItem(
      id: 'vip_badge_2',
      name: 'Solar Crown VIP 2 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_2.png',
      primaryColor: Color(0xFFFFD700),
      secondaryColor: Color(0xFFFF8F00),
      description: 'Gilded solar frame with floating crown jewels',
      price: 0,
      unlockHint: 'Unlocked at VIP 2 (18,000 Points)',
    ),
    'vip_badge_3': const AvatarFrameItem(
      id: 'vip_badge_3',
      name: 'Amethyst Crest VIP 3 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_3.png',
      primaryColor: Color(0xFF9C27B0),
      secondaryColor: Color(0xFFE040FB),
      description: 'Purple gem-studded royal crest avatar frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 3 (27,000 Points)',
    ),
    'vip_badge_4': const AvatarFrameItem(
      id: 'vip_badge_4',
      name: 'Emerald Dragon VIP 4 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_4.png',
      primaryColor: Color(0xFF00E676),
      secondaryColor: Color(0xFF1DE9B6),
      description: 'Emerald dragon scale warrior avatar frame with horns',
      price: 0,
      unlockHint: 'Unlocked at VIP 4 (36,000 Points)',
    ),
    'vip_badge_5': const AvatarFrameItem(
      id: 'vip_badge_5',
      name: 'Imperial Diamond VIP 5 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_diamond_5.png',
      primaryColor: Color(0xFFE0F7FA),
      secondaryColor: Color(0xFF80DEEA),
      description: 'Imperial diamond crown avatar frame with platinum wings',
      price: 0,
      unlockHint: 'Unlocked at VIP 5 (45,000 Points)',
    ),
    'vip_badge_6': const AvatarFrameItem(
      id: 'vip_badge_6',
      name: 'Cyber Valkyrie VIP 6 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_6.png',
      primaryColor: Color(0xFF00E5FF),
      secondaryColor: Color(0xFFD500F9),
      description: 'High-tech electric cyan and magenta cyber laser frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 6 (54,000 Points)',
    ),
    'vip_badge_7': const AvatarFrameItem(
      id: 'vip_badge_7',
      name: 'Solar Flare VIP 7 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_solar_7.png',
      primaryColor: Color(0xFFFF3D00),
      secondaryColor: Color(0xFFFFAB00),
      description: 'Burning solar flare golden phoenix avatar frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 7 (63,000 Points)',
    ),
    'vip_badge_8': const AvatarFrameItem(
      id: 'vip_badge_8',
      name: 'Poseidon Leviathan VIP 8 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_ocean_8.png',
      primaryColor: Color(0xFF0288D1),
      secondaryColor: Color(0xFF00E5FF),
      description: 'Aquamarine trident and sapphire ocean vortex frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 8 (72,000 Points)',
    ),
    'vip_badge_9': const AvatarFrameItem(
      id: 'vip_badge_9',
      name: 'Ice Dragon VIP 9 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_ice_9.png',
      primaryColor: Color(0xFF80D8FF),
      secondaryColor: Color(0xFFE0F7FA),
      description: 'Glacial ice crystal spikes and frost dragon wings frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 9 (81,000 Points)',
    ),
    'vip_badge_10': const AvatarFrameItem(
      id: 'vip_badge_10',
      name: 'Astral Galaxy VIP 10 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_galaxy_10.png',
      primaryColor: Color(0xFF7C4DFF),
      secondaryColor: Color(0xFFE040FB),
      description: 'Deep violet cosmic stardust & orbiting planets frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 10 (90,000 Points)',
    ),
    'vip_badge_11': const AvatarFrameItem(
      id: 'vip_badge_11',
      name: 'Seraph Archangel VIP 11 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_seraph_11.png',
      primaryColor: Color(0xFFFFD54F),
      secondaryColor: Color(0xFFFFAB00),
      description: 'Six glowing golden archangel wings & holy halo frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 11 (99,000 Points)',
    ),
    'vip_badge_12': const AvatarFrameItem(
      id: 'vip_badge_12',
      name: 'Sovereign Emperor VIP 12 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_emperor_12.png',
      primaryColor: Color(0xFF512DA8),
      secondaryColor: Color(0xFFFFD700),
      description: 'Royal midnight blue velvet & imperial gold crown frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 12 (108,000 Points)',
    ),
    'vip_badge_13': const AvatarFrameItem(
      id: 'vip_badge_13',
      name: 'Titan Thunder VIP 13 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_titan_13.png',
      primaryColor: Color(0xFFFFEA00),
      secondaryColor: Color(0xFFFF9100),
      description: 'Olympian Zeus lightning bolts and gold laurel frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 13 (117,000 Points)',
    ),
    'vip_badge_14': const AvatarFrameItem(
      id: 'vip_badge_14',
      name: 'Obsidian Dragon VIP 14 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_obsidian_14.png',
      primaryColor: Color(0xFF212121),
      secondaryColor: Color(0xFFFF1744),
      description: 'Black diamond dragon scales and glowing ruby eye frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 14 (126,000 Points)',
    ),
    'vip_badge_15': const AvatarFrameItem(
      id: 'vip_badge_15',
      name: 'Celestial Universe VIP 15 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_celestial_15.png',
      primaryColor: Color(0xFF651FFF),
      secondaryColor: Color(0xFF00E5FF),
      description: 'Prismatic rainbow holographic angel wings & multiverse frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 15 (135,000 Points)',
    ),
    'vip_badge_16': const AvatarFrameItem(
      id: 'vip_badge_16',
      name: 'Supreme Sovereign VIP 16 Frame',
      category: 'VIP',
      assetPath: 'Images/vip_frame_god_16.png',
      primaryColor: Color(0xFFFFD700),
      secondaryColor: Color(0xFFFFFFFF),
      description: 'The pinnacle Supreme Sovereign diamond avatar frame',
      price: 0,
      unlockHint: 'Unlocked at VIP 16 (144,000 Points)',
    ),

    // Standard & Store Frames
    'frame_royal_gold': const AvatarFrameItem(
      id: 'frame_royal_gold',
      name: 'Royal Golden Wings',
      category: 'Royal',
      assetPath: 'Images/frame_royal_gold.png',
      primaryColor: Color(0xFFFFD700),
      secondaryColor: Color(0xFFFF8F00),
      description: 'Glorious golden wings, filigree laurels and royal crest',
      price: 5000,
      unlockHint: '5,000 Coins or VIP 3',
    ),
    'frame_cyber_neon': const AvatarFrameItem(
      id: 'frame_cyber_neon',
      name: 'Cyber Neon VIP',
      category: 'Futuristic',
      assetPath: 'Images/vip_frame_6.png',
      primaryColor: Color(0xFF00E5FF),
      secondaryColor: Color(0xFFD500F9),
      description: 'Pulsing dual-tone cyan & magenta neon tech halo',
      price: 3000,
      unlockHint: '3,000 Coins or PK Challenge',
    ),
    'frame_dragon_fire': const AvatarFrameItem(
      id: 'frame_dragon_fire',
      name: 'Dragon Blaze',
      category: 'Mythic',
      assetPath: 'Images/vip_frame_solar_7.png',
      primaryColor: Color(0xFFFF3D00),
      secondaryColor: Color(0xFFFFAB00),
      description: 'Fierce roaring dragon fire aura and embers',
      price: 4500,
      unlockHint: '4,500 Coins or 10 PK Wins',
    ),
    'frame_galaxy_nebula': const AvatarFrameItem(
      id: 'frame_galaxy_nebula',
      name: 'Galactic Astral',
      category: 'Cosmic',
      assetPath: 'Images/vip_frame_galaxy_10.png',
      primaryColor: Color(0xFF7C4DFF),
      secondaryColor: Color(0xFF00E5FF),
      description: 'Cosmic astral shimmer with starlight sparkles',
      price: 3500,
      unlockHint: '3,500 Coins or VIP 2',
    ),
    'frame_rose_gold': const AvatarFrameItem(
      id: 'frame_rose_gold',
      name: 'Romantic Rose',
      category: 'Romantic',
      primaryColor: Color(0xFFFF4081),
      secondaryColor: Color(0xFFFFD180),
      description: 'Enchanted rose gold crystal laurel wreath',
      price: 2500,
      unlockHint: '2,500 Coins or Store',
    ),
    'frame_diamond_monarch': const AvatarFrameItem(
      id: 'frame_diamond_monarch',
      name: 'Diamond Monarch',
      category: 'Royal',
      assetPath: 'Images/vip_frame_diamond_5.png',
      primaryColor: Color(0xFFE0F7FA),
      secondaryColor: Color(0xFF80DEEA),
      description: 'Radiant crystal diamond crown halo',
      price: 8000,
      unlockHint: '8,000 Coins or VIP 5',
    ),
    'frame_emerald_glory': const AvatarFrameItem(
      id: 'frame_emerald_glory',
      name: 'Emerald Grandee',
      category: 'Noble',
      assetPath: 'Images/vip_frame_4.png',
      primaryColor: Color(0xFF00E676),
      secondaryColor: Color(0xFF1DE9B6),
      description: 'Luminous emerald gemstone frame',
      price: 4000,
      unlockHint: '4,000 Coins or Noble Rank',
    ),
    'frame_ruby_warlord': const AvatarFrameItem(
      id: 'frame_ruby_warlord',
      name: 'Ruby Champion',
      category: 'Battle',
      assetPath: 'Images/vip_frame_obsidian_14.png',
      primaryColor: Color(0xFFFF1744),
      secondaryColor: Color(0xFFFF5252),
      description: 'Fiery battle-hardened ruby warlord crest',
      price: 4200,
      unlockHint: '4,200 Coins or PK Legend',
    ),
    'frame_silver': const AvatarFrameItem(
      id: 'frame_silver',
      name: 'Silver Glow',
      category: 'Classic',
      primaryColor: Color(0xFFCFD8DC),
      secondaryColor: Color(0xFF90A4AE),
      description: 'Sleek silver metal rim',
      price: 500,
      unlockHint: '500 Coins or Level 1',
    ),
    'frame_gold': const AvatarFrameItem(
      id: 'frame_gold',
      name: 'Golden Crown',
      category: 'Classic',
      assetPath: 'Images/vip_frame_2.png',
      primaryColor: Color(0xFFFFD700),
      secondaryColor: Color(0xFFFFA000),
      description: 'Classic gold rim with crown',
      price: 2000,
      unlockHint: '2,000 Coins or VIP 1',
    ),
  };

  static List<AvatarFrameItem> getAllFrames() {
    RemoteAssetService.instance.loadFromCacheSync();
    return _frames.values.toList();
  }

  static AvatarFrameItem? getFrame(dynamic rawFrameId) {
    RemoteAssetService.instance.loadFromCacheSync();
    if (rawFrameId == null) return null;
    String id = rawFrameId.toString().trim();
    if (id.isEmpty || id == 'null' || id == 'none' || id == '0') return null;

    // Direct match
    if (_frames.containsKey(id)) return _frames[id];

    // Cleaned string
    String clean = id.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (_frames.containsKey(clean)) return _frames[clean];

    // vip_badge_X or vip_frame_X or vipX or just number X
    final numMatch = RegExp(r'^(?:vip|badge|frame)?_?([0-9]{1,2})$', caseSensitive: false).firstMatch(clean);
    if (numMatch != null) {
      String standardId = 'vip_badge_${numMatch.group(1)}';
      if (_frames.containsKey(standardId)) return _frames[standardId];
    }

    // Search by title or prefix
    for (var entry in _frames.entries) {
      if (entry.key.toLowerCase() == clean || 
          entry.value.name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '') == clean) {
        return entry.value;
      }
    }

    return null;
  }

  /// Extensibility: Add a newly created frame at runtime
  static void registerFrame(AvatarFrameItem frame) {
    _frames[frame.id] = frame;
  }
}

/// Dynamic, High-Resolution Animated Avatar Widget with Moving Photorealistic 3D Frames
class AvatarFrameWidget extends StatefulWidget {
  final String? imageUrl;
  final double size; // Inner avatar diameter
  final dynamic frameId;
  final int? vipLevel;
  final Widget? placeholder;
  final VoidCallback? onTap;
  final bool showLiveBadge;
  final Widget? badgeWidget;
  final bool animate;

  const AvatarFrameWidget({
    Key? key,
    this.imageUrl,
    this.size = 50.0,
    this.frameId,
    this.vipLevel,
    this.placeholder,
    this.onTap,
    this.showLiveBadge = false,
    this.badgeWidget,
    this.animate = true,
  }) : super(key: key);

  @override
  State<AvatarFrameWidget> createState() => _AvatarFrameWidgetState();
}

class _AvatarFrameWidgetState extends State<AvatarFrameWidget>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _rotateController;
  late Animation<double> _scaleAnim;
  late Animation<double> _glowAnim;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );

    // Prominent breathing & flapping scale motion (0.93 -> 1.07)
    _scaleAnim = Tween<double>(begin: 0.93, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOutSine),
    );

    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    if (widget.animate) {
      _pulseController.repeat(reverse: true);
      _rotateController.repeat();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Resolve frame ID strictly: only show frame if user has equipped one or has valid frame ID
    dynamic targetId = widget.frameId;
    if (targetId == null || targetId.toString().isEmpty || targetId.toString() == "null" || targetId.toString() == "none" || targetId.toString() == "0") {
      targetId = null;
    }

    if (targetId == null && widget.vipLevel != null && widget.vipLevel! > 0) {
      targetId = "vip_badge_${widget.vipLevel}";
    }

    // If targetId is still null, check if current user is rendering and has equipped frame or VIP
    if (targetId == null) {
      bool isCurrentUserImage = false;
      if (widget.imageUrl != null && userProfile.value.isNotEmpty) {
        String cleanImg = widget.imageUrl!.split('?')[0].trim();
        String cleanUserImg = userProfile.value.split('?')[0].trim();
        if (cleanImg.isNotEmpty && cleanUserImg.isNotEmpty && (cleanImg == cleanUserImg || cleanImg.endsWith(cleanUserImg) || cleanUserImg.endsWith(cleanImg))) {
          isCurrentUserImage = true;
        }
      }
      if (isCurrentUserImage) {
        final stored = getstorage.read("currentFrame");
        if (stored != null && stored.toString().isNotEmpty && stored.toString() != "null" && stored.toString() != "none" && stored.toString() != "0") {
          targetId = stored.toString();
        } else if (userVipLevel.value > 0) {
          targetId = "vip_badge_${userVipLevel.value}";
        }
      }
    }

    final frame = targetId != null ? AvatarFrameRegistry.getFrame(targetId) : null;
    final hasFrame = frame != null;

    // Frame outer margin ratio for 3D overlay
    final double frameMultiplier = 1.95;
    final outerSize = hasFrame ? widget.size * frameMultiplier : widget.size;

    Widget avatarContent = ClipOval(
      child: Container(
        width: widget.size,
        height: widget.size,
        color: const Color(0xFF2A263D),
        child: (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: widget.imageUrl!.startsWith('http')
                    ? widget.imageUrl!
                    : '${Constant.BASE_URL}${widget.imageUrl!.startsWith('/') ? widget.imageUrl!.substring(1) : widget.imageUrl!}',
                width: widget.size,
                height: widget.size,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => widget.placeholder ?? _buildDefaultAvatar(),
                placeholder: (_, __) => widget.placeholder ?? _buildDefaultAvatar(),
              )
            : widget.placeholder ?? _buildDefaultAvatar(),
      ),
    );

    Widget frameOverlay;
    if (!hasFrame) {
      frameOverlay = const SizedBox.shrink();
    } else if (widget.animate) {
      final remoteFrameUrl = (frame?.networkUrl != null && frame!.networkUrl!.isNotEmpty)
          ? frame.networkUrl
          : RemoteAssetService.instance.resolveUrl(frame?.assetPath);
      final bool isAnimatedWebMedia = remoteFrameUrl != null &&
          (remoteFrameUrl.toLowerCase().contains('.webp') ||
              remoteFrameUrl.toLowerCase().contains('.gif'));

      if (isAnimatedWebMedia) {
        // Keep the circular frame bezel 100% steady when the remote WebP/GIF carries its own multi-part animation.
        frameOverlay = CachedNetworkImage(
          imageUrl: remoteFrameUrl,
          width: outerSize,
          height: outerSize,
          fit: BoxFit.contain,
          placeholder: (_, __) => CustomPaint(
            painter: _AvatarFramePainter(
              frame: frame,
              frameId: targetId?.toString() ?? '',
            ),
          ),
          errorWidget: (_, __, ___) => CustomPaint(
            painter: _AvatarFramePainter(
              frame: frame,
              frameId: targetId?.toString() ?? '',
            ),
          ),
        );
      } else {
        frameOverlay = AnimatedBuilder(
          animation: Listenable.merge([_pulseController, _rotateController]),
          builder: (context, child) {
            final double floatOffset = math.sin(_pulseController.value * 2 * math.pi) * 3.0;
            final double rotAngle = _rotateController.value * 2 * math.pi;

            return Transform.translate(
              offset: Offset(0, floatOffset),
              child: Transform.scale(
                scale: _scaleAnim.value,
                child: Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Prominent Rotating Neon Celestial Aura Halo (Hollow ring strictly around avatar)
                    if (frame != null)
                      Transform.rotate(
                        angle: rotAngle,
                        child: Container(
                          width: outerSize * 0.78,
                          height: outerSize * 0.78,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: frame.primaryColor.withOpacity(0.85 * _glowAnim.value),
                              width: 3.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: frame.primaryColor.withOpacity(0.55 * _glowAnim.value),
                                blurRadius: 18 * _glowAnim.value,
                                spreadRadius: 3 * _glowAnim.value,
                              ),
                              BoxShadow(
                                color: frame.secondaryColor.withOpacity(0.35 * _glowAnim.value),
                                blurRadius: 26 * _glowAnim.value,
                                spreadRadius: 4 * _glowAnim.value,
                              ),
                            ],
                          ),
                        ),
                      ),

                    // 2. Real 3D Photorealistic Transparent Avatar Frame Asset (Remote cached or fallback)
                    Builder(builder: (context) {
                      final fallbackPainter = CustomPaint(
                        painter: _AvatarFramePainter(
                          frame: frame,
                          frameId: targetId?.toString() ?? '',
                        ),
                      );
                      if (remoteFrameUrl != null && remoteFrameUrl.isNotEmpty) {
                        return CachedNetworkImage(
                          imageUrl: remoteFrameUrl,
                          width: outerSize,
                          height: outerSize,
                          fit: BoxFit.contain,
                          placeholder: (_, __) => fallbackPainter,
                          errorWidget: (_, __, ___) => fallbackPainter,
                        );
                      }
                      if (frame != null && frame.assetPath != null && frame.assetPath!.isNotEmpty) {
                        return Image.asset(
                          frame.assetPath!,
                          width: outerSize,
                          height: outerSize,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, err, stack) => fallbackPainter,
                        );
                      }
                      return fallbackPainter;
                    }),

                    // 3. Prominent Sparkling & Rotating Starlight Gem Particles
                    if (frame != null) ...[
                      // Sparkle 1 (Top-Right Crown/Wing Tip)
                      Positioned(
                        top: outerSize * 0.08,
                        right: outerSize * 0.16,
                        child: Opacity(
                          opacity: _glowAnim.value,
                          child: Transform.rotate(
                            angle: rotAngle,
                            child: Icon(
                              Icons.auto_awesome,
                              color: Colors.white,
                              size: widget.size * 0.32,
                              shadows: [
                                Shadow(color: frame.primaryColor, blurRadius: 8),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Sparkle 2 (Top-Left Wing Tip)
                      Positioned(
                        top: outerSize * 0.12,
                        left: outerSize * 0.14,
                        child: Opacity(
                          opacity: (1.0 - _glowAnim.value + 0.3).clamp(0.0, 1.0),
                          child: Transform.rotate(
                            angle: -rotAngle * 1.2,
                            child: Icon(
                              Icons.star_rounded,
                              color: frame.secondaryColor,
                              size: widget.size * 0.26,
                              shadows: [
                                Shadow(color: Colors.white, blurRadius: 6),
                              ],
                            ),
                          ),
                        ),
                      ),
                      // Sparkle 3 (Bottom Shield Emblem)
                      Positioned(
                        bottom: outerSize * 0.06,
                        child: Opacity(
                          opacity: _glowAnim.value,
                          child: Transform.scale(
                            scale: 0.8 + 0.4 * _glowAnim.value,
                            child: Icon(
                              Icons.brightness_7,
                              color: Colors.white.withOpacity(0.95),
                              size: widget.size * 0.22,
                              shadows: [
                                Shadow(color: frame.primaryColor, blurRadius: 10),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      }
    } else {
      frameOverlay = (frame != null && frame.assetPath != null && frame.assetPath!.isNotEmpty)
          ? Image.asset(
              frame.assetPath!,
              width: outerSize,
              height: outerSize,
              fit: BoxFit.contain,
              errorBuilder: (ctx, err, stack) => CustomPaint(
                painter: _AvatarFramePainter(
                  frame: frame,
                  frameId: targetId?.toString() ?? '',
                ),
              ),
            )
          : CustomPaint(
              painter: _AvatarFramePainter(
                frame: frame,
                frameId: targetId?.toString() ?? '',
              ),
            );
    }

    Widget combined = SizedBox(
      width: outerSize,
      height: outerSize,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // 1. Real 3D Animated Frame Overlay (wings, halo, crown & gems strictly around outer bounds)
          if (hasFrame)
            Positioned.fill(
              child: IgnorePointer(
                child: frameOverlay,
              ),
            ),

          // 2. Inner Avatar Profile Photo (Rendered ON TOP of frame background with 100% crisp clarity)
          Center(child: avatarContent),

          // Optional Live badge at bottom
          if (widget.showLiveBadge)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF2A6D), Color(0xFF9100FF)],
                  ),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withOpacity(0.4),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.home, color: Colors.white, size: 8),
                    SizedBox(width: 2),
                    Text(
                      "Live",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Extra Badge Widget (e.g. VIP / Level)
          if (widget.badgeWidget != null)
            Positioned(
              bottom: -2,
              right: -2,
              child: widget.badgeWidget!,
            ),
        ],
      ),
    );

    if (widget.onTap != null) {
      return GestureDetector(onTap: widget.onTap, child: combined);
    }
    return combined;
  }

  Widget _buildDefaultAvatar() {
    return Container(
      width: widget.size,
      height: widget.size,
      color: const Color(0xFF3B3355),
      child: Icon(
        Icons.person,
        size: widget.size * 0.6,
        color: Colors.white70,
      ),
    );
  }
}

/// Custom Painter that renders exquisite 3D wings, coronets, jewels, and filigree frames
class _AvatarFramePainter extends CustomPainter {
  final AvatarFrameItem? frame;
  final String frameId;

  _AvatarFramePainter({
    required this.frame,
    required this.frameId,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final avatarRadius = size.width * 0.32; // Avatar boundary

    final fid = frame?.id ?? frameId;

    switch (fid) {
      case 'vip_badge_1':
        _paintAzureWingsVip1(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_2':
      case 'frame_gold':
        _paintSolarCrownVip2(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_3':
        _paintAmethystCrestVip3(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_4':
      case 'frame_emerald_glory':
        _paintEmeraldDragonVip4(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_5':
      case 'frame_diamond_monarch':
        _paintImperialDiamondVip5(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_6':
      case 'frame_cyber_neon':
        _paintCyberValkyrieVip6(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_7':
      case 'frame_dragon_fire':
        _paintSolarFlareVip7(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_8':
        _paintPoseidonLeviathanVip8(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_9':
        _paintIceDragonVip9(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_10':
      case 'frame_galaxy_nebula':
        _paintAstralGalaxyVip10(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_11':
        _paintSeraphArchangelVip11(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_12':
        _paintSovereignEmperorVip12(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_13':
        _paintTitanThunderVip13(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_14':
      case 'frame_ruby_warlord':
        _paintObsidianDragonVip14(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_15':
        _paintCelestialUniverseVip15(canvas, size, center, avatarRadius);
        break;
      case 'vip_badge_16':
        _paintSupremeGodVip16(canvas, size, center, avatarRadius);
        break;
      case 'frame_royal_gold':
        _paintRoyalGoldWingsFrame(canvas, size, center, avatarRadius);
        break;
      case 'frame_rose_gold':
        _paintRoseGoldFrame(canvas, size, center, avatarRadius);
        break;
      case 'frame_silver':
        _paintSilverFrame(canvas, size, center, avatarRadius);
        break;
      default:
        _paintAzureWingsVip1(canvas, size, center, avatarRadius);
    }
  }

  /// 1. VIP 1 Azure Wings Frame (Glowing Cyan Angel Wings + Shield Crest)
  void _paintAzureWingsVip1(Canvas canvas, Size size, Offset center, double r) {
    // Outer Cyan Sweep Glow Ring
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [
          Color(0xFF00E5FF),
          Color(0xFF0091EA),
          Color(0xFF80D8FF),
          Color(0xFF00B0FF),
          Color(0xFF00E5FF),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    canvas.drawCircle(center, r + 2.5, ringPaint);

    final innerHighlight = Paint()
      ..color = const Color(0xFFE0F7FA).withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, r + 0.5, innerHighlight);

    // Cyan Angel Wings
    final wingPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF80D8FF), Color(0xFF00E5FF), Color(0xFF0091EA)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final wingStroke = Paint()
      ..color = const Color(0xFFE0F7FA)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    // Left Wing (3 Feathers)
    for (int i = 0; i < 3; i++) {
      final angle = math.pi * (0.65 + i * 0.16);
      final p1 = Offset(center.dx + (r + 2) * math.cos(angle), center.dy + (r + 2) * math.sin(angle));
      final tip = Offset(center.dx + (r + 14 + i * 2) * math.cos(angle - 0.18), center.dy + (r + 14 + i * 2) * math.sin(angle - 0.18));
      final p2 = Offset(center.dx + (r + 2) * math.cos(angle + 0.12), center.dy + (r + 2) * math.sin(angle + 0.12));

      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(tip.dx + 4, tip.dy - 3, tip.dx, tip.dy)
        ..quadraticBezierTo(tip.dx - 2, tip.dy + 3, p2.dx, p2.dy)
        ..close();

      canvas.drawPath(path, wingPaint);
      canvas.drawPath(path, wingStroke);
    }

    // Right Wing (3 Feathers)
    for (int i = 0; i < 3; i++) {
      final angle = math.pi * (0.35 - i * 0.16);
      final p1 = Offset(center.dx + (r + 2) * math.cos(angle), center.dy + (r + 2) * math.sin(angle));
      final tip = Offset(center.dx + (r + 14 + i * 2) * math.cos(angle + 0.18), center.dy + (r + 14 + i * 2) * math.sin(angle + 0.18));
      final p2 = Offset(center.dx + (r + 2) * math.cos(angle - 0.12), center.dy + (r + 2) * math.sin(angle - 0.12));

      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(tip.dx - 4, tip.dy - 3, tip.dx, tip.dy)
        ..quadraticBezierTo(tip.dx + 2, tip.dy + 3, p2.dx, p2.dy)
        ..close();

      canvas.drawPath(path, wingPaint);
      canvas.drawPath(path, wingStroke);
    }

    // Top Crest Crown
    final crownCenter = Offset(center.dx, center.dy - r - 5);
    final crownPath = Path()
      ..moveTo(crownCenter.dx - 12, crownCenter.dy + 3)
      ..lineTo(crownCenter.dx - 10, crownCenter.dy - 5)
      ..lineTo(crownCenter.dx - 4, crownCenter.dy - 1)
      ..lineTo(crownCenter.dx, crownCenter.dy - 8)
      ..lineTo(crownCenter.dx + 4, crownCenter.dy - 1)
      ..lineTo(crownCenter.dx + 10, crownCenter.dy - 5)
      ..lineTo(crownCenter.dx + 12, crownCenter.dy + 3)
      ..close();

    final crownPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFE0F7FA), Color(0xFF00E5FF), Color(0xFF0091EA)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromCircle(center: crownCenter, radius: 12))
      ..style = PaintingStyle.fill;

    canvas.drawPath(crownPath, crownPaint);
    canvas.drawPath(crownPath, wingStroke);
  }

  /// 2. VIP 2 Solar Crown Frame (Golden Sun Rays & Jewels)
  void _paintSolarCrownVip2(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFD700), Color(0xFFFF8F00), Color(0xFFFFE082), Color(0xFFFFD700)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8;
    canvas.drawCircle(center, r + 2.5, ringPaint);

    final jewelPaint = Paint()..color = const Color(0xFFFFD700);
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final pos = Offset(center.dx + (r + 7) * math.cos(angle), center.dy + (r + 7) * math.sin(angle));
      canvas.drawCircle(pos, 2.5, jewelPaint);
    }
  }

  /// 3. VIP 3 Amethyst Crest Frame (Purple Crystals & Violet Aura)
  void _paintAmethystCrestVip3(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF9C27B0), Color(0xFFE040FB), Color(0xFF7B1FA2), Color(0xFF9C27B0)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, r + 2.5, ringPaint);

    final gemPaint = Paint()..color = const Color(0xFFE040FB);
    for (int i = 0; i < 6; i++) {
      final angle = i * math.pi / 3;
      final pos = Offset(center.dx + (r + 6) * math.cos(angle), center.dy + (r + 6) * math.sin(angle));
      canvas.drawCircle(pos, 3.0, gemPaint);
    }
  }

  /// 4. VIP 4 Emerald Dragon Frame (Jade Scales & Emerald Flame)
  void _paintEmeraldDragonVip4(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF00E676), Color(0xFF1DE9B6), Color(0xFF00C853), Color(0xFF00E676)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 5. VIP 5 Imperial Diamond Frame (Platinum Wings & Diamond Prism)
  void _paintImperialDiamondVip5(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFE0F7FA), Color(0xFF80DEEA), Color(0xFF00E5FF), Color(0xFFE0F7FA)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 6. VIP 6 Cyber Valkyrie Frame (Laser Cyan & Neon Magenta Wings)
  void _paintCyberValkyrieVip6(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF00E5FF), Color(0xFFD500F9), Color(0xFF00E5FF)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 7. VIP 7 Solar Flare Frame (Blazing Phoenix Fire & Crimson Embers)
  void _paintSolarFlareVip7(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFF3D00), Color(0xFFFFAB00), Color(0xFFFF1744), Color(0xFFFF3D00)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 8. VIP 8 Poseidon Leviathan Frame (Sapphire Ocean Vortex & Trident)
  void _paintPoseidonLeviathanVip8(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF0288D1), Color(0xFF00E5FF), Color(0xFF01579B), Color(0xFF0288D1)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 9. VIP 9 Ice Dragon Frame (Glacial Blue Ice Spikes)
  void _paintIceDragonVip9(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF80D8FF), Color(0xFFE0F7FA), Color(0xFF40C4FF), Color(0xFF80D8FF)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 10. VIP 10 Astral Galaxy Frame (Violet Cosmic Stardust & Planets)
  void _paintAstralGalaxyVip10(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF7C4DFF), Color(0xFFE040FB), Color(0xFF651FFF), Color(0xFF7C4DFF)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 11. VIP 11 Seraph Archangel Frame (Six Golden Angel Wings)
  void _paintSeraphArchangelVip11(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFD54F), Color(0xFFFFAB00), Color(0xFFFFF9C4), Color(0xFFFFD54F)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 12. VIP 12 Sovereign Emperor Frame (Imperial Blue & Gold Filigree)
  void _paintSovereignEmperorVip12(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF512DA8), Color(0xFFFFD700), Color(0xFF311B92), Color(0xFF512DA8)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 13. VIP 13 Titan Thunder Frame (Zeus Golden Lightning & Laurel)
  void _paintTitanThunderVip13(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFEA00), Color(0xFFFF9100), Color(0xFFFFF176), Color(0xFFFFEA00)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 14. VIP 14 Obsidian Dragon Frame (Black Diamond & Ruby Glow)
  void _paintObsidianDragonVip14(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF212121), Color(0xFFFF1744), Color(0xFF424242), Color(0xFF212121)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 15. VIP 15 Celestial Universe Frame (Prismatic Rainbow Holographic)
  void _paintCelestialUniverseVip15(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFF651FFF), Color(0xFF00E5FF), Color(0xFFFF4081), Color(0xFFFFD700), Color(0xFF651FFF)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// 16. VIP 16 Supreme Sovereign Frame (Pure Diamond & Gold Halo)
  void _paintSupremeGodVip16(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFD700), Color(0xFFFFFFFF), Color(0xFFFFAB00), Color(0xFFE0F7FA), Color(0xFFFFD700)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 7))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// Standard Royal Gold Frame
  void _paintRoyalGoldWingsFrame(Canvas canvas, Size size, Offset center, double r) {
    final ringPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFFDF73), Color(0xFFB8860B), Color(0xFFFFD700), Color(0xFFFFDF73)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8;
    canvas.drawCircle(center, r + 2.5, ringPaint);
  }

  /// Standard Rose Gold Frame
  void _paintRoseGoldFrame(Canvas canvas, Size size, Offset center, double r) {
    final rosePaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFFF80AB), Color(0xFFFFD180), Color(0xFFFF4081), Color(0xFFFF80AB)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 5))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    canvas.drawCircle(center, r + 2.5, rosePaint);
  }

  /// Standard Silver Frame
  void _paintSilverFrame(Canvas canvas, Size size, Offset center, double r) {
    final silverPaint = Paint()
      ..shader = const SweepGradient(
        colors: [Color(0xFFCFD8DC), Color(0xFF90A4AE), Color(0xFFECEFF1), Color(0xFFCFD8DC)],
      ).createShader(Rect.fromCircle(center: center, radius: r + 4))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8;
    canvas.drawCircle(center, r + 2.0, silverPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
