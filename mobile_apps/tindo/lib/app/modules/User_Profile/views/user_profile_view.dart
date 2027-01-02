import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/routes/app_pages.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/UserPostController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/UserProfilePosts.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/My_Account.dart';
import 'package:chat_all_u_can/app/WebPages/contactSupportWeb.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FollowersScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/CloseFriendsScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Following_Screen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AdminDashboardScreen.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/AgencyDashboardScreen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:just_audio/just_audio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:get_storage/get_storage.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'VipCenterView.dart';
import 'Edit_Profile.dart';
import 'HonorLevelScreen.dart';
import '../../../custom/AvatarFrameWidget.dart';
import '../../../custom/Avatar3DDressupWidget.dart';
import '../../../custom/OfficialBadgeWidget.dart';
import '../../../custom/OfficialBadgesModalBottomSheet.dart';
import '../../../custom/VipLuxuryProfileFrame.dart';
import 'AvatarFramePickerSheet.dart';
import 'Backpack_View.dart';
import 'FramesStoreView.dart';
import 'DressupStoreBottomSheet.dart';
import 'Refill_coin.dart';
import 'FamilyView.dart';
import '../controllers/family_controller.dart';
import '../../home/views/Family/FamilyHubScreen.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class UserProfileView extends StatefulWidget {
  const UserProfileView({Key? key}) : super(key: key);

  @override
  State<UserProfileView> createState() => _UserProfileViewState();
}

class _UserProfileViewState extends State<UserProfileView> with SingleTickerProviderStateMixin {
  UserProfileController userProfileController = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);
  UserPostController userPostController = Get.put(UserPostController());
  late TabController _tabController;
  final AudioPlayer _bioAudioPlayer = AudioPlayer();
  final GetStorage _storage = GetStorage();
  bool _isPlayingBio = false;
  String? _voiceBioPath;
  int _voiceBioSec = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    userProfileController.profileget();
    _initVoiceBio();
  }

  void _initVoiceBio() {
    _voiceBioPath = _storage.read('user_voice_bio_$userID');
    _voiceBioSec = _storage.read('user_voice_bio_dur_$userID') ?? 0;
    _bioAudioPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlayingBio = state.playing && state.processingState != ProcessingState.completed;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _bioAudioPlayer.dispose();
    super.dispose();
  }

  Future<void> _handleVoiceBioTap() async {
    if (_voiceBioPath != null && _voiceBioPath!.isNotEmpty && File(_voiceBioPath!).existsSync()) {
      try {
        if (_isPlayingBio) {
          await _bioAudioPlayer.pause();
        } else {
          await _bioAudioPlayer.setFilePath(_voiceBioPath!);
          await _bioAudioPlayer.play();
        }
      } catch (e) {
        Fluttertoast.showToast(msg: "Error playing voice bio: $e");
      }
    } else {
      _showVoiceBioDialog();
    }
  }

  Future<void> _showVoiceBioDialog() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xFF1F1F2C),
            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 15),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const Text("Voice Bio", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text("Upload or record a dynamic voice greeting for your profile.",
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF536DFE),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    onPressed: () async {
                      Navigator.pop(context);
                      try {
                        FilePickerResult? result = await FilePicker.platform.pickFiles(
                          type: FileType.custom,
                          allowedExtensions: ['mp3', 'm4a', 'wav', 'aac'],
                        );
                        if (result != null && result.files.isNotEmpty && result.files.first.path != null) {
                          String path = result.files.first.path!;
                          final tempPlayer = AudioPlayer();
                          await tempPlayer.setFilePath(path);
                          int dur = tempPlayer.duration?.inSeconds ?? 5;
                          await tempPlayer.dispose();
                          _storage.write('user_voice_bio_$userID', path);
                          _storage.write('user_voice_bio_dur_$userID', dur);
                          setState(() {
                            _voiceBioPath = path;
                            _voiceBioSec = dur;
                          });
                          Fluttertoast.showToast(msg: "Voice bio updated successfully!");
                        }
                      } catch (e) {
                        Fluttertoast.showToast(msg: "Could not select audio: $e");
                      }
                    },
                    icon: const Icon(Icons.audio_file, color: Colors.white),
                    label: const Text("Pick Audio File", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                  if (_voiceBioPath != null && _voiceBioPath!.isNotEmpty)
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.redAccent),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () {
                        Navigator.pop(context);
                        _bioAudioPlayer.stop();
                        _storage.remove('user_voice_bio_$userID');
                        _storage.remove('user_voice_bio_dur_$userID');
                        setState(() {
                          _voiceBioPath = null;
                          _voiceBioSec = 0;
                          _isPlayingBio = false;
                        });
                        Fluttertoast.showToast(msg: "Voice bio deleted");
                      },
                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                      label: const Text("Delete", style: TextStyle(color: Colors.redAccent)),
                    ),
                ],
              ),
              const SizedBox(height: 15),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickAndUploadProfilePhoto(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: source == ImageSource.camera ? 85 : null,
        maxWidth: source == ImageSource.camera ? 1080 : null,
        maxHeight: source == ImageSource.camera ? 1080 : null,
      );
      if (picked == null) return;
      await userProfileController.updateProfilePhoto(File(picked.path));
    } catch (e) {
      Fluttertoast.showToast(msg: "Could not pick photo: $e");
    }
  }

  Future<void> _pickAndUploadAnimatedGif() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gif', 'webp', 'png', 'jpg', 'jpeg'],
      );
      if (result == null || result.files.isEmpty || result.files.first.path == null) return;
      await userProfileController.updateProfilePhoto(File(result.files.first.path!));
    } catch (e) {
      Fluttertoast.showToast(msg: "Could not pick file: $e");
    }
  }

  void _showChangeProfilePhotoSheet(dynamic profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(50),
                  color: Colors.grey.shade300,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Change Profile Photo",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.purple.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.camera_alt_rounded, color: Colors.purple),
                ),
                title: const Text("Take a photo", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndUploadProfilePhoto(ImageSource.camera);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.photo_library_rounded, color: Colors.blue),
                ),
                title: const Text("Choose from gallery", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndUploadProfilePhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.pink.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.gif_box_rounded, color: Colors.pinkAccent),
                ),
                title: const Text("Choose Animated GIF / Photo", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                subtitle: const Text("Preserves animated GIF DP loops", style: TextStyle(fontSize: 11, color: Colors.black54)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndUploadAnimatedGif();
                },
              ),
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.amber.shade50, shape: BoxShape.circle),
                  child: const Icon(Icons.auto_awesome, color: Colors.amber),
                ),
                title: const Text("Frames & Entrance Effects", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  AvatarFramePickerSheet.show(
                    context,
                    initialFrame: (profile != null ? (profile["currentFrame"] ?? "") : ""),
                    userImage: _resolveImageStatic(userProfile.value.isNotEmpty ? userProfile.value : (profile != null ? (profile["profileImage"] ?? "") : "")),
                    onFrameEquipped: (newFrame) {
                      setState(() {});
                    },
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  static String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty) return "";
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

  @override
  Widget _buildTopCurrencyPill(String emoji, String amount, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 3),
            Text(
              amount,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(width: 2),
            const Text(
              "+",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7C4DFF),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Obx(() {
              var profile = userProfileController.profileData?["userProfile"];
              return Row(
                children: [
                  // 1. Diamonds Pill (Image 2)
                  _buildTopCurrencyPill(
                    "💎",
                    "${userDiamond.value > 0 ? userDiamond.value : (profile != null ? (profile["diamond"] ?? 0) : 0)}",
                    () => Get.to(() => const RefillCoin()),
                  ),
                  const SizedBox(width: 4),
                  // 2. Coins Pill (₹)
                  _buildTopCurrencyPill(
                    "₹",
                    "${userCoins.value > 0 ? userCoins.value : (profile != null ? (profile["coin"] ?? 0) : 0)}",
                    () => Get.to(() => const RefillCoin()),
                  ),
                  const SizedBox(width: 4),
                  // 3. Stars / Honor Points Pill (Image 2)
                  _buildTopCurrencyPill(
                    "⭐",
                    "${profile != null ? (profile["honorPoints"] ?? 0) : 0}",
                    () => Get.to(() => const HonorLevelScreen()),
                  ),
                  const SizedBox(width: 4),
                  // 4. Crown / VIP Points Pill (Image 2)
                  _buildTopCurrencyPill(
                    "👑",
                    "${userVipLevel.value}",
                    () => Get.to(() => const VipCenterView()),
                  ),
                  const Spacer(),
                  // Edit Profile Button
                  GestureDetector(
                    onTap: () async {
                      await Get.to(() => const EditeProfile());
                      userProfileController.profileget();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_outlined, color: Color(0xFF7C4DFF), size: 16),
                          SizedBox(width: 4),
                          Text(
                            "Edit",
                            style: TextStyle(color: Colors.black87, fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Settings Icon (Image 2)
                  GestureDetector(
                    onTap: () => Get.to(() => const MyAccount()),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: const Icon(Icons.settings_outlined, color: Colors.black87, size: 19),
                    ),
                  ),
                ],
              );
            }),
          ),
        ),
      ),
      body: Obx(() {
        if (userProfileController.isLoding.value) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
        }
        
        var profile = userProfileController.profileData?["userProfile"];
        
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: Column(
              children: [
                const SizedBox(height: 10),

                // 1. Top Section: 3D Character Avatar & Full Back Card Dressup
                Avatar3DDressupWidget(
                  currentDressup: profile != null ? (profile["currentDressup"] ?? "casual_tank") : "casual_tank",
                  gender: profile != null ? (profile["gender"] ?? "male") : "male",
                  isOwner: true,
                  height: 260,
                  onDressupChanged: () {
                    userProfileController.profileget();
                  },
                ),

                const SizedBox(height: 12),

                // Dynamic Voice Intro Pill right above profile card (Image 2 & 3)
                Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    onTap: _handleVoiceBioTap,
                    onLongPress: _showVoiceBioDialog,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: (_voiceBioPath != null && _voiceBioPath!.isNotEmpty)
                              ? [const Color(0xFF6B48FF), const Color(0xFF536DFE)]
                              : [const Color(0xFF9E9E9E), const Color(0xFF757575)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF536DFE).withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _isPlayingBio ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          const Text("|||||||||||", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
                          const SizedBox(width: 6),
                          Text(
                            (_voiceBioPath != null && _voiceBioPath!.isNotEmpty)
                                ? "${_voiceBioSec > 0 ? _voiceBioSec : 20}s"
                                : "Add Bio",
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: _showVoiceBioDialog,
                            child: const Icon(Icons.edit_note, color: Colors.white70, size: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. Profile Block with VIP Frame, Official Badge & Love Zone (Matching Image 1, 2, 3)
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Stack(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Avatar Circle with VIP Frame layer & Official Ribbon — tap to change DP
                          GestureDetector(
                            onTap: () => _showChangeProfilePhotoSheet(profile),
                            child: Stack(
                              alignment: Alignment.topCenter,
                              clipBehavior: Clip.none,
                              children: [
                                AvatarFrameWidget(
                                  imageUrl: _resolveImageStatic(userProfile.value.isNotEmpty ? userProfile.value : (profile != null ? (profile["profileImage"] ?? "") : "")),
                                  size: 68,
                                  frameId: (profile != null && profile["currentFrame"] != null)
                                      ? profile["currentFrame"].toString()
                                      : getstorage.read("currentFrame")?.toString(),
                                  showLiveBadge: false,
                                ),
                                if (OfficialBadgeWidget.isOfficialUser(profile) || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin")))
                                  const Positioned(
                                    top: -6,
                                    child: OfficialAvatarRibbon(),
                                  ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF7C4DFF),
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 1.5),
                                    ),
                                    child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 15),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Name, Verified Checkmark & Quick Edit Profile Action
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (profile != null && profile["name"] != null && profile["name"].toString().isNotEmpty)
                                            ? profile["name"].toString()
                                            : userName,
                                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.black87),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    const Icon(Icons.verified, color: Color(0xFF29B6F6), size: 17),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: () async {
                                        await Get.to(() => const EditeProfile());
                                        userProfileController.profileget();
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF3E8FF),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(Icons.edit_rounded, color: Color(0xFF7C4DFF), size: 14),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 5),

                                // Gender & Age Pill (Dynamic male/female)
                                Builder(
                                  builder: (_) {
                                    final isFemale = (profile != null ? (profile["gender"] ?? userGender) : userGender).toString().toLowerCase().trim() == "female";
                                    return Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isFemale ? const Color(0xFFE91E63) : const Color(0xFF29B6F6),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                isFemale ? "♀" : "♂",
                                                style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                "${profile != null ? (profile["age"] ?? 26) : 26}",
                                                style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                const SizedBox(height: 6),

                                // User ID & ID Name (Separate from Profile Name) with Copy Icon
                                GestureDetector(
                                  onTap: () {
                                    final idText = profile != null ? (profile["uniqueId"] ?? "77237486").toString() : "77237486";
                                    Clipboard.setData(ClipboardData(text: idText));
                                    Fluttertoast.showToast(msg: "ID Copied!");
                                  },
                                  child: Row(
                                    children: [
                                      Text(
                                        "ID:${profile != null ? (profile["uniqueId"] ?? "77237486") : "77237486"}",
                                        style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 13, fontWeight: FontWeight.w500),
                                      ),
                                      if (profile != null &&
                                          profile["idName"] != null &&
                                          profile["idName"].toString().trim().isNotEmpty &&
                                          profile["idName"].toString().trim() != (profile["uniqueId"] ?? "").toString()) ...[
                                        const SizedBox(width: 6),
                                        Text(
                                          "(@${profile["idName"]})",
                                          style: const TextStyle(color: Color(0xFF7C4DFF), fontSize: 12, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                      const SizedBox(width: 4),
                                      const Icon(Icons.copy_rounded, size: 14, color: Color(0xFF9E9E9E)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // Real Dynamic Badges Row (Lv.X, Wealth Level, Charm Level - Image 3)
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    // 1. Dynamic User Level Badge (Image 3: Lv.20 blue)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFF448AFF), Color(0xFF2979FF)],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        "Lv.${profile != null ? (profile["level"] ?? (userLevel.value > 0 ? userLevel.value : 1)) : (userLevel.value > 0 ? userLevel.value : 1)}",
                                        style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                      ),
                                    ),

                                    // 2. Dynamic Wealth Diamond Level Badge (Image 3: 18 blue diamond)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFF29B6F6), Color(0xFF0288D1)],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.diamond_rounded, color: Colors.white, size: 11),
                                          const SizedBox(width: 3),
                                          Text(
                                            "${profile != null ? (profile["wealthLevel"] ?? (profile["level"] ?? 1)) : 1}",
                                            style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // 3. Dynamic Charm / Guardian Badge (Image 3: 14 gold shield)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.shield_rounded, color: Colors.white, size: 11),
                                          const SizedBox(width: 3),
                                          Text(
                                            "${profile != null ? (profile["charmLevel"] ?? (profile["guardianLevel"] ?? (profile["honorLevel"] ?? 1))) : 1}",
                                            style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // 4. Dynamic VIP Badge (multiples of 9000 points VIP)
                                    if (userVipLevel.value > 0 || (profile != null && (profile["vipLevel"] ?? 0) > 0))
                                      GestureDetector(
                                        onTap: () => Get.to(() => const VipCenterView()),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                                            ),
                                            borderRadius: BorderRadius.circular(8),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.amber.withOpacity(0.3),
                                                blurRadius: 4,
                                                offset: const Offset(0, 1),
                                              )
                                            ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.workspace_premium, color: Colors.black87, size: 11),
                                              const SizedBox(width: 2),
                                              Text(
                                                "VIP ${profile != null ? (profile["vipLevel"] ?? userVipLevel.value) : userVipLevel.value}",
                                                style: const TextStyle(fontSize: 10, color: Colors.black87, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),


                                // 4. Official Badge on Dedicated Row (Image 1: ★ Official)
                                if ((OfficialBadgeWidget.isOfficialUser(profile) || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))) &&
                                    !OfficialBadgeWidget.isHiddenVolunteerBadge(
                                      profile?["officialBadgeType"]?.toString(),
                                      profile?["officialBadgeTitle"]?.toString(),
                                    )) ...[
                                  const SizedBox(height: 6),
                                  OfficialBadgeWidget(
                                    userProfile: profile,
                                    isOwner: true,
                                    badgeType: profile != null ? profile["officialBadgeType"] : "official",
                                    title: (profile != null && profile["officialBadgeTitle"] != null && profile["officialBadgeTitle"].toString().isNotEmpty)
                                        ? profile["officialBadgeTitle"]
                                        : "Official",
                                    fontSize: 10,
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    onTap: () {
                                      OfficialBadgesModalBottomSheet.show(
                                        context,
                                        userProfile: profile,
                                        isOwner: true,
                                        onBadgeUpdated: () {
                                          userProfileController.profileget();
                                        },
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Love Zone Badge on Top Right (Image 1, 2, 3)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(4),
                              child: const Text("🏡", style: TextStyle(fontSize: 24)),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFE0B2),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                "Love Zone",
                                style: TextStyle(fontSize: 9, color: Color(0xFFE65100), fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                // 3. Stats Block with Real Dynamic Data (Image 1, 2, 3: Following, Followers, Visitors)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatColumn(
                        profile != null ? (profile["following"]?.toString() ?? "0") : "0",
                        "Following",
                        onTap: () => Get.to(() => const FollowingScreen()),
                      ),
                      Container(height: 25, width: 1, color: Colors.grey.withOpacity(0.2)),
                      _buildStatColumn(
                        profile != null ? (profile["followers"]?.toString() ?? "0") : "0",
                        "Followers",
                        onTap: () => Get.to(() => const FollowersScreen()),
                      ),
                      Container(height: 25, width: 1, color: Colors.grey.withOpacity(0.2)),
                      _buildStatColumn(
                        profile != null ? (profile["totalViews"]?.toString() ?? profile["totalView"]?.toString() ?? "40") : "40",
                        "Visitors",
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4. Chat All U Can Squad Box (Lv.30)
                GestureDetector(
                  onTap: () {
                    OfficialBadgesModalBottomSheet.show(
                      context,
                      userProfile: profile,
                      isOwner: true,
                      onBadgeUpdated: () {
                        userProfileController.profileget();
                      },
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF7B1FA2), Color(0xFFE91E63)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Center(
                            child: Icon(Icons.handshake_rounded, color: Colors.white, size: 26),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                (profile != null && profile["squadName"] != null && profile["squadName"].toString().isNotEmpty)
                                    ? profile["squadName"].toString()
                                    : "Chat All U Can Squad !",
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF7E57C2),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      "Lv.${profile != null ? (profile["squadLevel"] ?? 30) : 30}",
                                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.shield, color: Colors.grey, size: 14),
                                  const SizedBox(width: 3),
                                  const Icon(Icons.emoji_events, color: Colors.amber, size: 14),
                                  const SizedBox(width: 3),
                                  const Icon(Icons.military_tech, color: Color(0xFFD4AF37), size: 14),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black38),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // 4. Introduction Box (Matching Image 3)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Introduction",
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                          ),
                          GestureDetector(
                            onTap: () => Get.to(() => const EditeProfile()),
                            child: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black38),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        (profile != null && profile["bio"] != null && profile["bio"].toString().isNotEmpty)
                            ? profile["bio"].toString()
                            : "good",
                        style: const TextStyle(color: Colors.black87, fontSize: 14, height: 1.3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 15),

                // 4.5. Family Card (Matching Image 1 & 2)
                Obx(() {
                  final familyController = Get.isRegistered<FamilyController>()
                      ? Get.find<FamilyController>()
                      : Get.put(FamilyController());
                  final family = familyController.myFamily.value;

                  return GestureDetector(
                    onTap: () {
                      Get.to(() => const FamilyHubScreen());
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      child: Row(
                        children: [
                          // Family Icon/Avatar
                          Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCAF45)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFF833AB4).withOpacity(0.2), blurRadius: 6, offset: const Offset(0, 3)),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: family != null && family.image != null && family.image!.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: _resolveImageStatic(family.image),
                                      fit: BoxFit.cover,
                                      errorWidget: (_, __, ___) => AppMediaImage("Images/icon_family_3d.jpg", fit: BoxFit.cover),
                                    )
                                  : AppMediaImage("Images/icon_family_3d.jpg", fit: BoxFit.cover),
                            ),
                          ),
                          const SizedBox(width: 14),
                          // Family Name and Badges
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  family != null && family.name != null && family.name!.isNotEmpty
                                      ? "${family.name} !"
                                      : "Chat All U Can Squad !",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF6B48FF),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        "Lv.${family != null ? (family.level ?? 1) : 30}",
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Text("🛡️  🏆  🥇", style: TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black38),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 15),

                // 5. Close Friend Block (Matching Image 1, 2, 3)
                GestureDetector(
                  onTap: () {
                    Get.to(() => const CloseFriendsScreen());
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: const [
                            Text(
                              "Close friend (0/3)",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                            ),
                            Icon(Icons.arrow_forward_ios, size: 14, color: Colors.black38),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
                          ),
                          child: const Center(
                            child: Text(
                              "No soulmate/bestie yet, go invite your friends",
                              style: TextStyle(color: Colors.black45, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // 5. 8-Icon Services Grid
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildGridIcon(Icons.card_giftcard, "Get Rewards", Colors.orange, onTap: () => Get.toNamed(Routes.COINS)),
                          _buildGridIcon(Icons.task, "Task", Colors.purple, onTap: () {}),
                          _buildGridIcon(Icons.backpack, "Backpack", Colors.teal, onTap: () {
                            Get.to(() => BackpackView(
                              initialFrame: (profile != null ? (profile["currentFrame"] ?? "") : ""),
                              userImage: _resolveImageStatic(userProfile.value.isNotEmpty ? userProfile.value : (profile != null ? (profile["profileImage"] ?? "") : "")),
                              onFrameEquipped: (_) {
                                setState(() {});
                              },
                            ));
                          }),
                          _buildGridIcon(Icons.store, "Store", Colors.green, onTap: () => Get.to(() => const FramesStoreView())),
                        ],
                      ),
                      const SizedBox(height: 25),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildGridIcon(Icons.favorite, "Relationship", Colors.pink, onTap: () {}),
                          _buildGridIcon(Icons.account_balance_wallet, "Wallet", Colors.orangeAccent, onTap: () => Get.toNamed(Routes.COINS)),
                          _buildGridIcon(Icons.workspace_premium, "Noble", Colors.blueAccent, onTap: () {}),
                          _buildGridIcon(Icons.stars, "VIP", Colors.deepOrangeAccent, onTap: () => Get.to(() => const VipCenterView())),
                        ],
                      ),
                    ],
                  ),
                ),

                // Super Admin Dashboard Banner (Visible to Super Admin)
                Obx(() {
                  bool isAdmin = isAppAdmin.value || (getstorage.read("isAppAdmin") == true);
                  if (!isAdmin) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(top: 15),
                    child: GestureDetector(
                      onTap: () => Get.to(() => const AdminDashboardScreen()),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4A148C), Color(0xFF7B1FA2), Color(0xFF9C27B0)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7B1FA2).withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.admin_panel_settings, color: Colors.amberAccent, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    "Super Admin Dashboard",
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Assign agents, manage users & monitor live streams",
                                    style: TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Agency / Agent Dashboard Banner (Visible to Agents)
                Obx(() {
                  bool isAgent = isAppAgent.value || (getstorage.read("isAppAgent") == true);
                  if (!isAgent) return const SizedBox.shrink();
                  return Container(
                    margin: const EdgeInsets.only(top: 15),
                    child: GestureDetector(
                      onTap: () => Get.to(() => const AgencyDashboardScreen()),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF004D40), Color(0xFF00796B), Color(0xFF009688)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00796B).withOpacity(0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.support_agent, color: Colors.cyanAccent, size: 28),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    "Agency Transfer Panel",
                                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Transfer diamonds & owned rewards to users",
                                    style: TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
                          ],
                        ),
                      ),
                    ),
                  );
                }),

                // Referral & Earn Section (1000 Diamonds per referral)
                _buildReferralSection(profile),

                // Gift Earnings Card (Visible to User)
                Container(
                  margin: const EdgeInsets.only(top: 15),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1E1B2E), Color(0xFF2D2254)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF4081).withOpacity(0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Text("🎁", style: TextStyle(fontSize: 22)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Total Gift Earnings",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Calculated separately from wallet: ${profile != null ? (profile["totalGiftEarnings"] ?? profile["receivedGiftDiamonds"] ?? 0) : 0} Gifts Value",
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF4081).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFF4081).withOpacity(0.5)),
                        ),
                        child: Text(
                          "${profile != null ? (profile["totalGiftEarnings"] ?? profile["receivedGiftDiamonds"] ?? 0) : 0}",
                          style: const TextStyle(color: Color(0xFFFF80AB), fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 6. Bottom Tabs
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                  ),
                  child: Column(
                    children: [
                      TabBar(
                        controller: _tabController,
                        indicatorColor: const Color(0xFF6B48FF),
                        indicatorWeight: 3,
                        labelColor: Colors.black,
                        unselectedLabelColor: Colors.grey,
                        labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                        tabs: const [
                          Tab(text: "Moment"),
                          Tab(text: "Profile"),
                          Tab(text: "Honor"),
                          Tab(text: "Gift"),
                        ],
                      ),
                      SizedBox(
                        height: 300,
                        child: TabBarView(
                          controller: _tabController,
                          children: [
                            _buildMomentsTab(),
                            const Center(child: Text("Profile Info", style: TextStyle(color: Colors.grey))),
                            const Center(child: Text("Honor Badges", style: TextStyle(color: Colors.grey))),
                            const Center(child: Text("Gift History", style: TextStyle(color: Colors.grey))),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildLevelBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStatColumn(String value, String label, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildGridIcon(IconData icon, String label, Color color, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 75,
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black87)),
          ],
        ),
      ),
    );
  }

  Widget _buildMomentsTab() {
    return Obx(() {
      if (userPostController.isLoding.value) {
        return const Center(child: CircularProgressIndicator());
      }
      if (userPostController.postData == null || userPostController.postData.isEmpty) {
        return const Center(child: Text("No moments yet", style: TextStyle(color: Colors.grey)));
      }
      return GridView.builder(
        padding: const EdgeInsets.all(10),
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: userPostController.postData.length > 9 ? 9 : userPostController.postData.length,
        itemBuilder: (context, index) {
          var post = userPostController.postData[index];
          String? imageUrl = post["postImage"] ?? post["coverImage"] ?? post["profileImage"];
          return GestureDetector(
            onTap: () {
              Get.to(() => const UserProfilePostScreen());
            },
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: imageUrl != null && imageUrl.isNotEmpty 
                  ? CachedNetworkImage(
                      imageUrl: _resolveImageStatic(imageUrl), 
                      fit: BoxFit.cover,
                      errorWidget: (c,u,e) => const Center(child: Icon(Icons.image, color: Colors.grey)),
                    )
                  : const Center(child: Icon(Icons.videocam, color: Colors.grey)),
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildReferralSection(dynamic profile) {
    final myUniqueId = profile != null ? (profile["uniqueId"] ?? "77237486").toString() : "77237486";
    const referralAppUrl = "https://chatallucan.com";
    final shareMessage = "🔥 Join me on Chat All U Can to watch live streams, chat, make friends and earn rewards!\n\n🎁 Use my Referral Code: $myUniqueId to get 1,000 Diamonds bonus!\n\n👉 Download Chat All U Can now: $referralAppUrl";

    Future<void> _launchSocialUrl(String scheme, String webFallback) async {
      try {
        final uri = Uri.parse(scheme);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
      try {
        final webUri = Uri.parse(webFallback);
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (_) {
        Share.share(shareMessage, subject: "Join Chat All U Can - Earn 1,000 Diamonds");
      }
    }

    return Container(
      margin: const EdgeInsets.only(top: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF16152B), Color(0xFF261D4E), Color(0xFF1E1035)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF9C27B0).withOpacity(0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B1FA2).withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF00E5FF), Color(0xFF7C4DFF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF00E5FF).withOpacity(0.4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          "Refer & Earn",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD700), Color(0xFFFF6D00)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            "EARN 💎",
                            style: TextStyle(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      "Earn 1,000 Diamonds on each friend referral!",
                      style: TextStyle(
                        color: Color(0xFFD1C4E9),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              // Diamond bonus badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF00E5FF).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Text("💎", style: TextStyle(fontSize: 12)),
                    SizedBox(width: 4),
                    Text(
                      "+1,000",
                      style: TextStyle(
                        color: Color(0xFF00E5FF),
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Referral Code Box with Copy Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: Row(
              children: [
                const Icon(Icons.vpn_key_rounded, color: Color(0xFFFFD700), size: 16),
                const SizedBox(width: 8),
                const Text(
                  "Referral Code:",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    myUniqueId,
                    style: const TextStyle(
                      color: Color(0xFFFFD700),
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: shareMessage));
                    Fluttertoast.showToast(
                      msg: "📋 Referral link & code copied to clipboard!",
                      toastLength: Toast.LENGTH_SHORT,
                      backgroundColor: const Color(0xFF7C4DFF),
                      textColor: Colors.white,
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C4DFF), Color(0xFF00E5FF)],
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.copy_rounded, color: Colors.white, size: 13),
                        SizedBox(width: 4),
                        Text(
                          "Copy Link",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Direct Social Sharing Channels
          Row(
            children: [
              // WhatsApp
              Expanded(
                child: _buildSocialShareBtn(
                  title: "WhatsApp",
                  icon: Icons.chat_bubble_outline_rounded,
                  iconColor: Colors.white,
                  gradient: const [Color(0xFF25D366), Color(0xFF128C7E)],
                  onTap: () {
                    final encoded = Uri.encodeComponent(shareMessage);
                    _launchSocialUrl(
                      "whatsapp://send?text=$encoded",
                      "https://api.whatsapp.com/send?text=$encoded",
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Facebook
              Expanded(
                child: _buildSocialShareBtn(
                  title: "Facebook",
                  icon: Icons.facebook_rounded,
                  iconColor: Colors.white,
                  gradient: const [Color(0xFF1877F2), Color(0xFF0C5EC9)],
                  onTap: () {
                    final encodedUrl = Uri.encodeComponent(referralAppUrl);
                    _launchSocialUrl(
                      "fb://facewebmodal/f?href=$encodedUrl",
                      "https://www.facebook.com/sharer/sharer.php?u=$encodedUrl",
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Instagram
              Expanded(
                child: _buildSocialShareBtn(
                  title: "Instagram",
                  icon: Icons.camera_alt_outlined,
                  iconColor: Colors.white,
                  gradient: const [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: shareMessage));
                    Fluttertoast.showToast(
                      msg: "📋 Referral text copied! Opening Instagram...",
                      toastLength: Toast.LENGTH_SHORT,
                      backgroundColor: const Color(0xFFE1306C),
                      textColor: Colors.white,
                    );
                    _launchSocialUrl("instagram://app", "https://instagram.com");
                  },
                ),
              ),
              const SizedBox(width: 8),
              // Share All
              Expanded(
                child: _buildSocialShareBtn(
                  title: "More",
                  icon: Icons.share_rounded,
                  iconColor: Colors.white,
                  gradient: const [Color(0xFF8A2387), Color(0xFFE94057), Color(0xFFF27121)],
                  onTap: () {
                    Share.share(
                      shareMessage,
                      subject: "Join Chat All U Can and get 1,000 Diamonds!",
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSocialShareBtn({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(height: 3),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

