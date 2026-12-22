import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';

/// Manages remote asset manifests, disk-cached asset resolution, and live admin catalog hydration.
class RemoteAssetService {
  RemoteAssetService._();
  static final RemoteAssetService instance = RemoteAssetService._();

  static const String _cacheKey = "remote_asset_manifest_v1";
  final GetStorage _storage = GetStorage();

  bool _loadedFromCache = false;
  bool _isSyncing = false;
  String _version = "";

  final Map<String, String> _byKey = {};
  final Map<String, String> _byBasename = {};
  List<Map<String, dynamic>> _frames = [];
  List<Map<String, dynamic>> _vipLevels = [];
  List<Map<String, dynamic>> _dressups = [];
  List<Map<String, dynamic>> _skins = [];
  List<Map<String, dynamic>> _pkChests = [];
  List<Map<String, dynamic>> _pkRewards = [];
  List<Map<String, dynamic>> _quickAvatars = [];
  List<Map<String, dynamic>> _entrances = [];
  List<Map<String, dynamic>> _icons3d = [];

  static final Map<String, String> _deterministicFallbacks = _buildFallbacks();

  static Map<String, String> _buildFallbacks() {
    const String root = "https://api.chatallucan.com/storage/app-assets";
    final map = <String, String>{
      // Frames
      "Images/vip_frame_1.png": "$root/frames/vip_frame_1.png",
      "Images/vip_frame_2.png": "$root/frames/vip_frame_2.png",
      "Images/vip_frame_3.png": "$root/frames/vip_frame_3.png",
      "Images/vip_frame_4.png": "$root/frames/vip_frame_4.png",
      "Images/vip_frame_diamond_5.png": "$root/frames/vip_frame_diamond_5.png",
      "Images/vip_frame_6.png": "$root/frames/vip_frame_6.png",
      "Images/vip_frame_solar_7.png": "$root/frames/vip_frame_solar_7.png",
      "Images/vip_frame_ocean_8.png": "$root/frames/vip_frame_ocean_8.png",
      "Images/vip_frame_ice_9.png": "$root/frames/vip_frame_ice_9.png",
      "Images/vip_frame_galaxy_10.png": "$root/frames/vip_frame_galaxy_10.png",
      "Images/vip_frame_seraph_11.png": "$root/frames/vip_frame_seraph_11.png",
      "Images/vip_frame_emperor_12.png": "$root/frames/vip_frame_emperor_12.png",
      "Images/vip_frame_titan_13.png": "$root/frames/vip_frame_titan_13.png",
      "Images/vip_frame_obsidian_14.png": "$root/frames/vip_frame_obsidian_14.png",
      "Images/vip_frame_celestial_15.png": "$root/frames/vip_frame_celestial_15.png",
      "Images/vip_frame_god_16.png": "$root/frames/vip_frame_god_16.png",
      "Images/frame_royal_gold.png": "$root/frames/frame_royal_gold.png",

      // Skins
      "Images/skin_nature.jpg": "$root/skins/skin_nature.jpg",
      "Images/skin_party.jpg": "$root/skins/skin_party.jpg",
      "Images/skin_beach.jpg": "$root/skins/skin_beach.jpg",
      "Images/skin_jungle.jpg": "$root/skins/skin_jungle.jpg",
      "Images/skin_dj.jpg": "$root/skins/skin_dj.jpg",
      "Images/skin_space.jpg": "$root/skins/skin_space.jpg",

      // Dressups
      "Images/avatar_3d_casual.jpg": "$root/dressups/avatar_3d_casual.jpg",
      "Images/avatar_3d_female.jpg": "$root/dressups/avatar_3d_female.jpg",
      "Images/avatar_3d_cyber.jpg": "$root/dressups/avatar_3d_cyber.jpg",
      "Images/avatar_3d_tuxedo.jpg": "$root/dressups/avatar_3d_tuxedo.jpg",

      // PK Chests & Rewards (also maps previously broken legacy paths)
      "Images/pk_chest_wooden_3d.jpg": "$root/pk/pk_chest_wooden_3d.jpg",
      "Images/pk_chest_silver_3d.jpg": "$root/pk/pk_chest_silver_3d.jpg",
      "Images/pk_chest_purple_3d.jpg": "$root/pk/pk_chest_purple_3d.jpg",
      "Images/pk_chest_crown_3d.jpg": "$root/pk/pk_chest_crown_3d.jpg",
      "assets/copper_chest_1787651389571.jpg": "$root/pk/pk_chest_wooden_3d.jpg",
      "assets/silver_chest_1787651413111.jpg": "$root/pk/pk_chest_silver_3d.jpg",
      "assets/gold_chest_1787651424778.jpg": "$root/pk/pk_chest_purple_3d.jpg",
      "assets/diamond_chest_1787651437253.jpg": "$root/pk/pk_chest_crown_3d.jpg",
      "Images/pk_key_gold_3d.jpg": "$root/pk/pk_key_gold_3d.jpg",
      "Images/pk_reward_banner_3d.jpg": "$root/pk/pk_reward_banner_3d.jpg",
      "Images/pk_reward_couple_3d.jpg": "$root/pk/pk_reward_couple_3d.jpg",
      "Images/pk_reward_diamonds_3d.jpg": "$root/pk/pk_reward_diamonds_3d.jpg",
      "Images/pk_reward_wand_3d.jpg": "$root/pk/pk_reward_wand_3d.jpg",
      "assets/pk_border_reward_1787742117737.jpg": "$root/pk/pk_reward_banner_3d.jpg",
      "assets/pk_ring_reward_1787742093802.jpg": "$root/pk/pk_reward_couple_3d.jpg",

      // VIP previews
      "Images/vip_frame_amethyst_3.jpg": "$root/vip/vip_frame_amethyst_3.jpg",
      "Images/vip_frame_emerald_4.jpg": "$root/vip/vip_frame_emerald_4.jpg",
      "Images/vip_frame_diamond_5.jpg": "$root/vip/vip_frame_diamond_5.jpg",
      "Images/vip_frame_cyber_6.jpg": "$root/vip/vip_frame_cyber_6.jpg",
      "Images/vip_frame_solar_7.jpg": "$root/vip/vip_frame_solar_7.jpg",
      "Images/vip_frame_ocean_8.jpg": "$root/vip/vip_frame_ocean_8.jpg",
      "Images/vip_frame_ice_9.jpg": "$root/vip/vip_frame_ice_9.jpg",
      "Images/vip_frame_galaxy_10.jpg": "$root/vip/vip_frame_galaxy_10.jpg",
      "Images/vip_frame_seraph_11.jpg": "$root/vip/vip_frame_seraph_11.jpg",
      "Images/vip_frame_emperor_12.jpg": "$root/vip/vip_frame_emperor_12.jpg",
      "Images/vip_frame_titan_13.jpg": "$root/vip/vip_frame_titan_13.jpg",
      "Images/vip_frame_obsidian_14.jpg": "$root/vip/vip_frame_obsidian_14.jpg",
      "Images/vip_frame_celestial_15.jpg": "$root/vip/vip_frame_celestial_15.jpg",
      "Images/vip_frame_god_16.jpg": "$root/vip/vip_frame_god_16.jpg",
      "Images/vip_bubble_crimson.jpg": "$root/vip/vip_bubble_crimson.jpg",
      "Images/vip_bubble_cyber.jpg": "$root/vip/vip_bubble_cyber.jpg",
      "Images/vip_bubble_diamond.jpg": "$root/vip/vip_bubble_diamond.jpg",
      "Images/vip_bubble_purple.jpg": "$root/vip/vip_bubble_purple.jpg",
      "Images/vip_dress_banner.jpg": "$root/vip/vip_dress_banner.jpg",
      "Images/vip_dress_bubble.jpg": "$root/vip/vip_dress_bubble.jpg",
      "Images/vip_dress_frame.jpg": "$root/vip/vip_dress_frame.jpg",
      "Images/vip_entrance_cyber.jpg": "$root/vip/vip_entrance_cyber.jpg",

      // 3D icons
      "Images/icon_bond_3d.jpg": "$root/icons3d/icon_bond_3d.jpg",
      "Images/icon_chest_3d.jpg": "$root/icons3d/icon_chest_3d.jpg",
      "Images/icon_family_3d.jpg": "$root/icons3d/icon_family_3d.jpg",
      "Images/icon_game_3d.jpg": "$root/icons3d/icon_game_3d.jpg",
      "Images/icon_gift_emerald_box.jpg": "$root/icons3d/icon_gift_emerald_box.jpg",
      "Images/icon_gift_golden_cup.jpg": "$root/icons3d/icon_gift_golden_cup.jpg",
      "Images/icon_gift_romance.jpg": "$root/icons3d/icon_gift_romance.jpg",
      "Images/icon_gift_tomato.jpg": "$root/icons3d/icon_gift_tomato.jpg",
      "Images/icon_members_3d.jpg": "$root/icons3d/icon_members_3d.jpg",
      "Images/icon_pk_3d.jpg": "$root/icons3d/icon_pk_3d.jpg",
      "Images/icon_profile_frame_gold.jpg": "$root/icons3d/icon_profile_frame_gold.jpg",
      "Images/icon_ranking_3d.jpg": "$root/icons3d/icon_ranking_3d.jpg",
      "Images/icon_recharge_3d.jpg": "$root/icons3d/icon_recharge_3d.jpg",
      "Images/icon_reward_diamonds.jpg": "$root/icons3d/icon_reward_diamonds.jpg",
      "Images/icon_tasks_star_3d.jpg": "$root/icons3d/icon_tasks_star_3d.jpg",
      "Images/gift_emerald_box.jpg": "$root/icons3d/icon_gift_emerald_box.jpg",
      "Images/gift/gift1.png": "$root/icons3d/icon_gift_romance.jpg",
      "Images/gift/gift2.png": "$root/icons3d/icon_gift_golden_cup.jpg",
      "Images/gift/gift3.png": "$root/icons3d/icon_gift_emerald_box.jpg",
      "Images/gift/gift4.png": "$root/icons3d/icon_gift_tomato.jpg",
      "Images/IconsImage/gift.png": "$root/icons3d/icon_gift_romance.jpg",
      "Images/icon_gift_crown.png": "$root/icons3d/icon_gift_golden_cup.jpg",
      "Images/intimacy_chest.png": "$root/icons3d/icon_chest_3d.jpg",

      // Heavy UI Graphics
      "Images/IconsImage/NoDataImage3.gif": "$root/ui/NoDataImage3.gif",
      "Images/diamond.png": "$root/ui/diamond.png",
      "Images/profile_placeholder.png": "$root/ui/profile_placeholder.png",
      "Images/Message/message_BG.png": "$root/ui/message_BG.png",
      "Images/Home/banner.jpg": "$root/ui/banner.jpg",
      "Images/MyCoinBG.png": "$root/ui/MyCoinBG.png",
      "Images/MyCoinBG2.png": "$root/ui/MyCoinBG2.png",
      "Images/withdraw_backgroud.png": "$root/ui/withdraw_backgroud.png",
      "Images/Gender/B&W/Boy.png": "$root/ui/Boy_bw.png",
      "Images/Gender/B&W/Girl.png": "$root/ui/Girl_bw.png",
      "Images/Gender/Color/Boy.png": "$root/ui/Boy_color.png",
      "Images/Gender/Color/Girl.png": "$root/ui/Girl_color.png",
      "Images/vip_star.png": "$root/ui/vip_star.png",
      "assets/images/vip_star.png": "$root/ui/vip_star.png",
      "assets/images/stars.png": "$root/ui/vip_star.png",
    };

    for (int i = 1; i <= 16; i++) {
      map["Images/vip_badge_${i}_3d.jpg"] = "$root/badges/vip_badge_${i}_3d.jpg";
    }
    for (int i = 1; i <= 10; i++) {
      map["Images/quick_login_image/female/$i.jpg"] = "$root/avatars/female/$i.jpg";
      map["Images/quick_login_image/male/$i.jpg"] = "$root/avatars/male/$i.jpg";
    }
    return map;
  }

  /// Synchronously loads cached manifest from GetStorage and populates dynamic registries.
  void loadFromCacheSync() {
    if (_loadedFromCache) return;
    _loadedFromCache = true;
    try {
      final raw = _storage.read(_cacheKey);
      if (raw is Map) {
        _applyManifest(Map<String, dynamic>.from(raw));
      } else if (raw is String && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _applyManifest(decoded);
        }
      }
    } catch (e) {
      debugPrint("RemoteAssetService.loadFromCacheSync error: $e");
    }
  }

  Future<void> init({bool forceRefresh = false}) async {
    loadFromCacheSync();
    await syncManifest(force: forceRefresh);
  }

  Future<void> syncManifest({bool force = false}) async {
    if (_isSyncing) return;
    _isSyncing = true;
    try {
      final res = await http
          .get(
            Uri.parse("${Constant.BASE_URL}appAssets/manifest"),
            headers: {"key": Constant.SECRET_KEY},
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['status'] == true) {
          final map = Map<String, dynamic>.from(data);
          final nextVer = (map['version'] ?? '').toString();
          if (force || nextVer != _version || _byKey.isEmpty) {
            _applyManifest(map);
            _storage.write(_cacheKey, jsonEncode(map));
          }
        }
      }
    } catch (e) {
      debugPrint("RemoteAssetService.syncManifest error: $e");
    } finally {
      _isSyncing = false;
    }
  }

  void _applyManifest(Map<String, dynamic> data) {
    _version = (data['version'] ?? '').toString();

    _byKey.clear();
    _byBasename.clear();
    final rawByKey = data['byKey'];
    if (rawByKey is Map) {
      rawByKey.forEach((k, v) {
        final keyStr = k.toString().trim();
        final urlStr = v?.toString().trim() ?? '';
        if (keyStr.isNotEmpty && urlStr.isNotEmpty) {
          _byKey[keyStr] = urlStr;
          _byKey[keyStr.toLowerCase()] = urlStr;
          final base = keyStr.split('/').last.toLowerCase();
          if (base.isNotEmpty) _byBasename[base] = urlStr;
        }
      });
    }

    _frames = _toMapList(data['frames']);
    _vipLevels = _toMapList(data['vipLevels']);
    _dressups = _toMapList(data['dressups']);
    _skins = _toMapList(data['skins']);
    _pkChests = _toMapList(data['pkChests']);
    _pkRewards = _toMapList(data['pkRewards']);
    _quickAvatars = _toMapList(data['quickAvatars']);
    _entrances = _toMapList(data['entrances']);
    _icons3d = _toMapList(data['icons3d']);

    _hydrateFrameRegistry();
  }

  List<Map<String, dynamic>> _toMapList(dynamic raw) {
    if (raw is! List) return [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Color _parseHexColor(dynamic val, Color fallback) {
    if (val == null) return fallback;
    if (val is int) return Color(val);
    final s = val.toString().trim();
    if (s.isEmpty) return fallback;
    try {
      if (s.startsWith('0x') || s.startsWith('0X')) {
        return Color(int.parse(s.substring(2), radix: 16));
      }
      if (s.startsWith('#')) {
        final hex = s.substring(1);
        return Color(int.parse(hex.length == 6 ? 'FF$hex' : hex, radix: 16));
      }
    } catch (_) {}
    return fallback;
  }

  void _hydrateFrameRegistry() {
    for (final f in _frames) {
      final id = (f['key'] ?? f['id'] ?? '').toString().trim();
      final name = (f['name'] ?? id).toString().trim();
      if (id.isEmpty) continue;
      final meta = (f['meta'] is Map) ? Map<String, dynamic>.from(f['meta']) : <String, dynamic>{};
      final url = (f['url'] ?? '').toString().trim();
      final existing = AvatarFrameRegistry.getFrame(id);
      final isFree = meta['isFree'] == true || meta['unlockType'] == 'free';
      final parsedPrice = isFree
          ? 0
          : ((meta['price'] is num)
              ? (meta['price'] as num).toInt()
              : (int.tryParse((meta['price'] ?? '').toString()) ?? existing?.price ?? 0));
      final parsedMinLvl = int.tryParse((meta['minLevel'] ?? meta['unlockLevel'] ?? '1').toString()) ?? 1;
      final parsedVipReq = int.tryParse((meta['vipRequirement'] ?? meta['vipLevel'] ?? '0').toString()) ?? 0;
      AvatarFrameRegistry.registerFrame(AvatarFrameItem(
        id: id,
        name: name,
        category: (meta['subCategory'] ?? existing?.category ?? 'Standard').toString(),
        assetPath: existing?.assetPath,
        networkUrl: url.isNotEmpty ? url : existing?.networkUrl,
        primaryColor: _parseHexColor(meta['primaryColor'], existing?.primaryColor ?? const Color(0xFFFFD700)),
        secondaryColor: _parseHexColor(meta['secondaryColor'], existing?.secondaryColor ?? const Color(0xFFFFA000)),
        description: (f['description'] ?? existing?.description ?? '').toString(),
        price: parsedPrice,
        unlockHint: (meta['unlockHint'] ?? existing?.unlockHint ?? (isFree ? 'Free for all users' : 'Store Purchase')).toString(),
        isFree: isFree,
        currency: (meta['currency'] ?? 'coin').toString(),
        minLevel: parsedMinLvl < 1 ? 1 : parsedMinLvl,
        vipRequirement: parsedVipReq < 0 ? 0 : parsedVipReq,
        unlockType: (meta['unlockType'] ?? (isFree ? 'free' : 'coin')).toString(),
        inBackpack: meta['inBackpack'] is bool ? meta['inBackpack'] as bool : true,
      ));
    }
  }

  /// Resolves a key, legacy `Images/...` path, or URL to a remote URL if available.
  String? resolveUrl(String? keyOrPath) {
    loadFromCacheSync();
    if (keyOrPath == null) return null;
    final clean = keyOrPath.trim().replaceFirst(RegExp(r'^/+'), '');
    if (clean.isEmpty) return null;
    if (clean.startsWith('http://') || clean.startsWith('https://')) return clean;

    final direct = _byKey[clean] ?? _byKey[clean.toLowerCase()];
    if (direct != null && direct.isNotEmpty) return direct;

    final fallback = _deterministicFallbacks[clean];
    if (fallback != null && fallback.isNotEmpty) return fallback;

    final base = clean.split('/').last.toLowerCase();
    final byBase = _byBasename[base];
    if (byBase != null && byBase.isNotEmpty) return byBase;

    return null;
  }

  /// Returns a CachedNetworkImageProvider when remote URL exists, else AssetImage.
  ImageProvider resolveImageProvider(String keyOrPath) {
    final url = resolveUrl(keyOrPath);
    if (url != null && url.isNotEmpty) {
      return CachedNetworkImageProvider(url);
    }
    return AssetImage(keyOrPath);
  }

  List<Map<String, String>> getSkins() {
    loadFromCacheSync();
    if (_skins.isNotEmpty) {
      return _skins.map((s) {
        final name = (s['name'] ?? 'Nature').toString();
        final url = (s['url'] ?? '').toString();
        return {'name': name, 'image': url, 'key': (s['key'] ?? '').toString()};
      }).toList();
    }
    return const [
      {'name': 'Nature', 'image': 'Images/skin_nature.jpg'},
      {'name': 'Party', 'image': 'Images/skin_party.jpg'},
      {'name': 'Beach', 'image': 'Images/skin_beach.jpg'},
      {'name': 'Jungle', 'image': 'Images/skin_jungle.jpg'},
      {'name': 'DJ', 'image': 'Images/skin_dj.jpg'},
    ];
  }

  String resolveSkinImage(String? skinName) {
    final target = (skinName ?? 'Nature').trim().toLowerCase();
    final list = getSkins();
    for (final s in list) {
      final n = (s['name'] ?? '').toLowerCase();
      final k = (s['key'] ?? '').toLowerCase();
      if (n == target || k == 'skin_$target' || n.contains(target)) {
        return s['image'] ?? 'Images/skin_nature.jpg';
      }
    }
    return list.isNotEmpty ? (list.first['image'] ?? 'Images/skin_nature.jpg') : 'Images/skin_nature.jpg';
  }

  List<String> getQuickAvatars(String gender) {
    loadFromCacheSync();
    final g = gender.toLowerCase().trim() == 'female' ? 'female' : 'male';
    final filtered = _quickAvatars.where((a) {
      final meta = a['meta'] is Map ? a['meta'] as Map : const {};
      return (meta['gender'] ?? '').toString().toLowerCase() == g;
    }).toList();
    if (filtered.isNotEmpty) {
      return filtered.map((a) => (a['url'] ?? '').toString()).where((u) => u.isNotEmpty).toList();
    }
    return List.generate(10, (i) => 'https://api.chatallucan.com/storage/app-assets/avatars/$g/${i + 1}.jpg');
  }

  /// Downloads bytes from backend URL (or falls back to bundled asset) and writes a temp avatar file.
  Future<File> writeTempAvatarFile(String keyOrPath) async {
    Uint8List? bytes;
    final url = resolveUrl(keyOrPath);
    if (url != null && url.isNotEmpty) {
      try {
        final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          bytes = res.bodyBytes;
        }
      } catch (e) {
        debugPrint("writeTempAvatarFile HTTP error: $e");
      }
    }
    if (bytes == null) {
      try {
        final bd = await rootBundle.load(keyOrPath);
        bytes = bd.buffer.asUint8List();
      } catch (_) {
        final bd = await rootBundle.load("Images/chatallucan_logo.png");
        bytes = bd.buffer.asUint8List();
      }
    }
    final tempDir = await getTemporaryDirectory();
    return File('${tempDir.path}/${DateTime.now().microsecondsSinceEpoch}.jpg').writeAsBytes(bytes);
  }

  List<Map<String, dynamic>> get frames => _frames;
  List<Map<String, dynamic>> get vipLevels => _vipLevels;
  List<Map<String, dynamic>> get dressups => _dressups;
  List<Map<String, dynamic>> get pkChests => _pkChests;
  List<Map<String, dynamic>> get pkRewards => _pkRewards;
  List<Map<String, dynamic>> get entrances => _entrances;
  List<Map<String, dynamic>> get icons3d => _icons3d;
}
