import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/Message_Show.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/SecondUserProfileController.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile_post.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/LevelBadge.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/SVIP_Pendant_Widget.dart';
import 'package:chat_all_u_can/app/modules/home/views/VerificationTick.dart';
import '../../Coins/views/CurrencyTransferDialog.dart';
import 'VipCenterView.dart';
import 'Backpack_View.dart';
import '../../../custom/AvatarFrameWidget.dart';
import '../../../custom/Avatar3DDressupWidget.dart';
import '../../../custom/OfficialBadgeWidget.dart';
import '../../../custom/OfficialBadgesModalBottomSheet.dart';
import '../../../custom/VipLuxuryProfileFrame.dart';
import '../../../custom/follow_room_helper.dart';

class SecondUserProfileView extends StatefulWidget {
  final String userID;
  const SecondUserProfileView({
    Key? key,
    required this.userID,
  }) : super(key: key);

  @override
  State<SecondUserProfileView> createState() => _SecondUserProfileViewState();
}

class _SecondUserProfileViewState extends State<SecondUserProfileView> with SingleTickerProviderStateMixin {
  final SecondUserProfileController userProfileController = Get.put(SecondUserProfileController());
  final MyAppController myAppController = Get.put(MyAppController());
  final BranchIOController branchIOController = Get.put(BranchIOController());
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    userProfileController.profileget(widget.userID);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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

  void _openChatWithUser(Map<String, dynamic> profile) {
    if (userProfileController.chatTopicModel?.chatTopic?.id == null) {
      Fluttertoast.showToast(msg: "Initializing chat...");
      userProfileController.chatTopic(userID2: profile["_id"].toString()).then((_) {
        if (userProfileController.chatTopicModel?.chatTopic?.id != null) {
          Get.to(() => MessageShow(
            images: _resolveImageStatic(profile["profileImage"]?.toString()),
            name: profile["name"]?.toString() ?? "User",
            userId2: profile["_id"].toString(),
            chatRoomId: userProfileController.chatTopicModel!.chatTopic!.id.toString(),
            senderId: userID,
          ));
        }
      });
      return;
    }
    String room = userProfileController.chatTopicModel!.chatTopic!.id.toString();
    Get.to(() => MessageShow(
      images: _resolveImageStatic(profile["profileImage"]?.toString()),
      name: profile["name"]?.toString() ?? "User",
      userId2: profile["_id"].toString(),
      chatRoomId: room,
      senderId: userID,
    ));
  }

  void _showGiftDialog(BuildContext context, Map<String, dynamic> profile) {
    String selectedName = "Rose";
    int selectedCost = 10;
    bool isSending = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text("Send Gift to ${profile["name"] ?? "User"}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Row(
                        children: [
                          const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                          const SizedBox(width: 4),
                          Text("${userCoins.value} Coins", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.orange)),
                        ],
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 15,
                    runSpacing: 15,
                    children: [
                      for (final g in [
                        ("Rose", "🌹", 10),
                        ("Heart", "💖", 50),
                        ("Crown", "👑", 200),
                        ("Rocket", "🚀", 500),
                        ("Castle", "🏰", 1000),
                        ("Diamond", "💎", 2000),
                      ])
                        GestureDetector(
                          onTap: () => setModalState(() {
                            selectedName = g.$1;
                            selectedCost = g.$3;
                          }),
                          child: _buildQuickGiftOption(g.$1, g.$2, g.$3, isSelected: selectedName == g.$1),
                        ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSending
                          ? null
                          : () async {
                              if (userCoins.value < selectedCost) {
                                Fluttertoast.showToast(msg: "Insufficient coins");
                                return;
                              }
                              setModalState(() => isSending = true);
                              try {
                                final res = await http.post(
                                  Uri.parse("${Constant.BASE_URL}user/sendDirectGift"),
                                  headers: AuthHeaders.headers(json: true),
                                  body: jsonEncode({
                                    "senderId": userID,
                                    "receiverId": (profile["_id"] ?? widget.userID).toString(),
                                    "giftName": selectedName,
                                    "coin": selectedCost,
                                    "diamondCost": selectedCost,
                                  }),
                                );
                                final data = jsonDecode(res.body);
                                if (res.statusCode == 200 && data["status"] == true) {
                                  if (data["senderCoin"] != null) {
                                    userCoins.value = int.tryParse(data["senderCoin"].toString()) ?? (userCoins.value - selectedCost);
                                  } else {
                                    userCoins.value = (userCoins.value - selectedCost).clamp(0, 1 << 30);
                                  }
                                  Get.back();
                                  Fluttertoast.showToast(msg: "Gift sent to ${profile["name"] ?? "User"}!");
                                } else {
                                  Fluttertoast.showToast(msg: data["message"]?.toString() ?? "Failed to send gift");
                                }
                              } catch (_) {
                                Fluttertoast.showToast(msg: "Failed to send gift");
                              } finally {
                                if (context.mounted) {
                                  setModalState(() => isSending = false);
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6B48FF),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        isSending ? "Sending..." : "Send Gift ($selectedCost 🪙)",
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickGiftOption(String name, String emoji, int cost, {bool isSelected = false}) {
    return Container(
      width: 90,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFFEDE7F6) : const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected ? const Color(0xFF6B48FF) : Colors.grey.withOpacity(0.2),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 4),
          Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 2),
          Text("$cost 🪙", style: const TextStyle(color: Colors.orange, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, String targetUserId) {
    Widget reportTile(String reason) {
      return ListTile(
        title: Text(reason),
        onTap: () {
          userProfileController.report.value = reason;
          Get.back();
          userProfileController.sendReport(postID: targetUserId, postimage: "");
        },
      );
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          title: const Text("Report User", style: TextStyle(fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              reportTile("Inappropriate Content"),
              reportTile("Spam or Harassment"),
              reportTile("Underage or Impersonation"),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
          ],
        );
      },
    );
  }

  void _showActionMenu(BuildContext context, Map<String, dynamic> profile) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.share, color: Colors.blue),
                title: const Text("Share Profile Link", style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  branchIOController.imageURL.value = profile["profileImage"]?.toString() ?? "";
                  branchIOController.initDeepLinkDataProfile(
                    shareType: 1,
                    profileUserID: profile["_id"].toString(),
                  );
                  branchIOController.generateLink();
                },
              ),
              ListTile(
                leading: const Icon(Icons.qr_code, color: Colors.purple),
                title: const Text("Profile QR Code", style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  _showQrDialog(context, profile);
                },
              ),
              ListTile(
                leading: const Icon(Icons.block, color: Colors.orange),
                title: const Text("Block User", style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  userProfileController.blockRequest(blockUser: profile["_id"].toString());
                },
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: Colors.red),
                title: const Text("Report User", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red)),
                onTap: () {
                  Get.back();
                  _showReportDialog(context, profile["_id"].toString());
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showQrDialog(BuildContext context, Map<String, dynamic> profile) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Center(child: Text("${profile["name"]}'s QR Code", style: const TextStyle(fontWeight: FontWeight.bold))),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 200,
                width: 200,
                child: QrImageView(
                  data: "${Constant.BASE_URL}profile/${profile["_id"]}",
                  version: QrVersions.auto,
                  size: 200.0,
                ),
              ),
              const SizedBox(height: 15),
              const Text("Scan with Chat All U Can app to open profile", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text("Close")),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (branchIOVisit.value == true) {
          Get.offAll(const MyApp());
        } else {
          Get.back();
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F8FA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black, size: 22),
            onPressed: () {
              if (branchIOVisit.value == true) {
                Get.offAll(const MyApp());
              } else {
                Get.back();
              }
            },
          ),
          title: const Text("Profile", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: "Follow to Live Room",
              icon: const Icon(Icons.sensors_rounded, color: Color(0xFF7C4DFF), size: 24),
              onPressed: () {
                final p = userProfileController.postData?["userProfile"];
                FollowRoomHelper.joinFollowedUserRoom(
                  context,
                  targetUserId: widget.userID,
                  targetUserName: p?["name"]?.toString() ?? "User",
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.more_vert_rounded, color: Colors.black, size: 26),
              onPressed: () {
                var profile = userProfileController.postData?["userProfile"];
                if (profile != null) {
                  _showActionMenu(context, profile);
                }
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Obx(() {
          if (userProfileController.isLoding.value) {
            return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
          }

          var profile = userProfileController.postData?["userProfile"];
          if (profile == null) {
            return const Center(child: Text("User not found", style: TextStyle(color: Colors.grey)));
          }

          return VipLuxuryProfileFrame(
            isVip: profile["isVip"] == true || (profile["vipLevel"] != null && profile["vipLevel"] > 0),
            vipLevel: profile["vipLevel"] ?? 1,
            child: Stack(
              children: [
                SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(
                    left: 15,
                    right: 15,
                    bottom: MediaQuery.of(context).padding.bottom + 105,
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),

                      // 1. Top Section: 3D Character Avatar & Live Dressup Full Back Card
                      Avatar3DDressupWidget(
                        currentDressup: (profile["currentDressup"] ?? "casual_tank").toString(),
                        gender: (profile["gender"] ?? "female").toString(),
                        isOwner: widget.userID == userID,
                        height: 260,
                        targetUserId: widget.userID,
                        onDressupChanged: () {
                          userProfileController.profileget(widget.userID);
                        },
                      ),

                      const SizedBox(height: 10),

                      // Top Row: Voice Intro & Intimacy Score (Image 2)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Voice Intro Audio Player (Image 2)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF6B48FF), Color(0xFF536DFE)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF536DFE).withOpacity(0.3),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.play_circle_fill, color: Colors.white, size: 16),
                                SizedBox(width: 5),
                                Text("||||||||||", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                SizedBox(width: 5),
                                Text("20s", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),

                          // Intimacy Pill (Image 2: Intimacy 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.pink.shade200),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.pink.withOpacity(0.08),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.favorite_border, color: Colors.pink, size: 14),
                                const SizedBox(width: 4),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("Intimacy", style: TextStyle(color: Colors.pink, fontSize: 8, fontWeight: FontWeight.bold)),
                                    Text(
                                      "${profile["intimacyScore"] ?? 0}",
                                      style: const TextStyle(color: Colors.pink, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // 2. Profile Block (Matching Image 2: SYNTHIA)
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Stack(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  alignment: Alignment.topCenter,
                                  clipBehavior: Clip.none,
                                  children: [
                                    AvatarFrameWidget(
                                      imageUrl: _resolveImageStatic(profile["profileImage"]?.toString()),
                                      size: 72,
                                      frameId: (profile["currentFrame"] != null && profile["currentFrame"].toString().isNotEmpty)
                                          ? profile["currentFrame"].toString()
                                          : null,
                                      showLiveBadge: true,
                                    ),
                                    if (OfficialBadgeWidget.isOfficialUser(profile))
                                      const Positioned(
                                        top: -6,
                                        child: OfficialAvatarRibbon(),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Name & Verified Check
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              profile["name"]?.toString() ?? "User",
                                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: Colors.black),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 5),
                                          const Icon(Icons.verified, color: Color(0xFF29B6F6), size: 17),
                                        ],
                                      ),
                                      const SizedBox(height: 5),

                                      // Gender & Age Pill
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: (profile["gender"] == "female" ? const Color(0xFFE91E63) : const Color(0xFF29B6F6)),
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Text(
                                                  profile["gender"] == "female" ? "♀" : "♂",
                                                  style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  "${profile["age"] ?? 21}",
                                                  style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),

                                      // ID with copy
                                      GestureDetector(
                                        onTap: () {
                                          Clipboard.setData(ClipboardData(text: (profile["uniqueId"] ?? "").toString()));
                                          Fluttertoast.showToast(msg: "ID Copied!");
                                        },
                                        child: Row(
                                          children: [
                                            Text(
                                              "ID:${profile["uniqueId"] ?? "715837102"}",
                                              style: const TextStyle(color: Color(0xFF9E9E9E), fontSize: 13, fontWeight: FontWeight.w500),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.copy_rounded, size: 13, color: Color(0xFF9E9E9E)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 8),

                                      // Badges Row (VIP 1, PASS, Level, Wealth, Charm, 99% Match, Official Badge - Matching Image 2)
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          // VIP 1 Plaque Badge (Image 2)
                                          if (profile["isVip"] == true || (profile["vipLevel"] != null && profile["vipLevel"] > 0))
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [Color(0xFF00B4DB), Color(0xFF0083B0)],
                                                ),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: Colors.amberAccent, width: 0.8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.stars, color: Colors.amber, size: 10),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    "VIP ${profile["vipLevel"] ?? 1}",
                                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                                  ),
                                                ],
                                              ),
                                            ),

                                          // PASS Badge (Image 2)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [Color(0xFFFFD700), Color(0xFFFF8F00)],
                                              ),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              "PASS",
                                              style: TextStyle(color: Colors.black87, fontSize: 8, fontWeight: FontWeight.w900),
                                            ),
                                          ),

                                          // Real Level (Image 2 & 3: Lv.22)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF5C6BC0),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              "Lv.${profile["level"] ?? 1}",
                                              style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                            ),
                                          ),

                                          // Real Wealth Diamond (Image 2 & 3: 16)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF29B6F6),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.diamond, color: Colors.white, size: 10),
                                                const SizedBox(width: 2),
                                                Text(
                                                  "${profile["wealthLevel"] ?? (profile["level"] ?? 1)}",
                                                  style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Real Charm Shield (Image 2 & 3: 20)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFFFB300),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.shield, color: Colors.white, size: 10),
                                                const SizedBox(width: 2),
                                                Text(
                                                  "${profile["charmLevel"] ?? (profile["guardianLevel"] ?? 1)}",
                                                  style: const TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // VIP Badge (VIP 1 - 16)
                                          if ((profile["vipLevel"] ?? 0) > 0)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                              decoration: BoxDecoration(
                                                gradient: const LinearGradient(
                                                  colors: [Color(0xFFFFD54F), Color(0xFFFF8F00)],
                                                ),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.workspace_premium, color: Colors.black87, size: 10),
                                                  const SizedBox(width: 2),
                                                  Text(
                                                    "VIP ${profile["vipLevel"]}",
                                                    style: const TextStyle(fontSize: 9, color: Colors.black87, fontWeight: FontWeight.bold),
                                                  ),
                                                ],
                                              ),
                                            ),

                                          // 99% Match pill (Image 2)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFE1BEE7),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: const Text(
                                              "99% Match",
                                              style: TextStyle(fontSize: 9, color: Color(0xFF7B1FA2), fontWeight: FontWeight.bold),
                                            ),
                                          ),


                                        ],
                                      ),

                                      // Official Banner Badge on Dedicated Row (Image 1: ★ Official)
                                      if (OfficialBadgeWidget.isOfficialUser(profile)) ...[
                                        const SizedBox(height: 6),
                                        OfficialBadgeWidget(
                                          userProfile: profile,
                                          isOwner: widget.userID == userID,
                                          badgeType: profile["officialBadgeType"],
                                          title: (profile["officialBadgeTitle"] != null && profile["officialBadgeTitle"].toString().isNotEmpty)
                                              ? profile["officialBadgeTitle"]
                                              : "Official",
                                          fontSize: 10,
                                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 3. Stats Block with Real Dynamic Data (Image 2: 1074 Following, 5652 Followers, 16K Visitors)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatColumn(profile["following"]?.toString() ?? "0", "Following"),
                            Container(height: 25, width: 1, color: Colors.grey.withOpacity(0.2)),
                            _buildStatColumn(profile["followers"]?.toString() ?? "0", "Followers"),
                            Container(height: 25, width: 1, color: Colors.grey.withOpacity(0.2)),
                            _buildStatColumn(profile["totalViews"]?.toString() ?? profile["totalView"]?.toString() ?? "0", "Visitors"),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 4. Agency / Squad Block (Chat All U Can Squad ! Lv.30)
                      GestureDetector(
                        onTap: () {
                          OfficialBadgesModalBottomSheet.show(
                            context,
                            userProfile: profile,
                            isOwner: widget.userID == userID,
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
                                      profile["squadName"] ?? profile["agencyName"] ?? "Chat All U Can Squad !",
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
                                            "Lv.${profile["squadLevel"] ?? 30}",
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
                      const SizedBox(height: 12),

                      // 5. Close Friend Block (Matching Image 2: Close friend 3/3)
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text(
                                  "Close friend (3/3)",
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                                ),
                                Icon(Icons.help_outline, size: 16, color: Colors.black45),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [Colors.pink.shade50, Colors.pink.shade100]),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(color: Colors.pinkAccent, borderRadius: BorderRadius.circular(4)),
                                          child: const Text("Lv.12", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(height: 4),
                                        const Icon(Icons.volunteer_activism, color: Colors.pinkAccent, size: 20),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [Colors.cyan.shade50, Colors.cyan.shade100]),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(color: Colors.cyan, borderRadius: BorderRadius.circular(4)),
                                          child: const Text("Lv.11", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(height: 4),
                                        const Icon(Icons.favorite, color: Colors.cyan, size: 20),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(colors: [Colors.amber.shade50, Colors.amber.shade100]),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Column(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(4)),
                                          child: const Text("Lv.9", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                        ),
                                        const SizedBox(height: 4),
                                        const Icon(Icons.star, color: Colors.orange, size: 20),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // 6. 8-Icon Services Grid
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildGridIcon(Icons.card_giftcard, "Gifts", Colors.orange, onTap: () => _showGiftDialog(context, profile)),
                                _buildGridIcon(Icons.task, "Moments", Colors.purple, onTap: () {
                                  _tabController.animateTo(0);
                                }),
                                _buildGridIcon(Icons.military_tech, "Honor", Colors.blue, onTap: () {
                                  _tabController.animateTo(2);
                                }),
                                _buildGridIcon(Icons.backpack, "Backpack", Colors.green, onTap: () {
                                  Get.to(() => BackpackView(
                                    initialFrame: getstorage.read("currentFrame")?.toString() ?? "",
                                    userImage: userProfile.value,
                                  ));
                                }),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildGridIcon(Icons.favorite, "Bond", Colors.pink, onTap: () {}),
                                _buildGridIcon(Icons.qr_code, "QR Code", Colors.orangeAccent, onTap: () => _showQrDialog(context, profile)),
                                _buildGridIcon(Icons.workspace_premium, "Noble", Colors.blueAccent, onTap: () {}),
                                _buildGridIcon(Icons.stars, "VIP", Colors.deepOrangeAccent, onTap: () => Get.to(() => const VipCenterView())),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                    // 6. Bottom Tabs (Moment, Profile, Honor, Gift)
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
                            height: 320,
                            child: TabBarView(
                              controller: _tabController,
                              children: [
                                _buildMomentsTab(profile),
                                _buildProfileInfoTab(profile),
                                _buildHonorTab(profile),
                                _buildGiftsReceivedTab(profile),
                              ],
                            ),
                          )
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),

              // 7. Floating Bottom Action Bar for interacting with this user
              Positioned(
                left: 12,
                right: 12,
                bottom: MediaQuery.of(context).padding.bottom > 0
                    ? MediaQuery.of(context).padding.bottom + 8
                    : 14,
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 15, offset: const Offset(0, 5)),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Follow Button
                      Expanded(
                        flex: 3,
                        child: Obx(() {
                          bool isFollowing = userProfileController.isfollow.value;
                          return GestureDetector(
                            onTap: () {
                              userProfileController.followRequest();
                            },
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                gradient: isFollowing
                                    ? const LinearGradient(colors: [Color(0xFF9E9E9E), Color(0xFF757575)])
                                    : const LinearGradient(colors: [Color(0xFF6B48FF), Color(0xFF8E2DE2)]),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: (isFollowing ? Colors.grey : const Color(0xFF6B48FF)).withOpacity(0.3),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  )
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isFollowing ? Icons.check : Icons.person_add,
                                    color: Colors.white,
                                    size: 14,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        isFollowing ? "Following" : "Follow",
                                        maxLines: 1,
                                        softWrap: false,
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(width: 6),

                      // Direct Message Button
                      Expanded(
                        flex: 3,
                        child: GestureDetector(
                          onTap: () => _openChatWithUser(profile),
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFF00C6FF), Color(0xFF0072FF)]),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(color: const Color(0xFF0072FF).withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.chat_bubble_outline, color: Colors.white, size: 14),
                                SizedBox(width: 4),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      "Message",
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Send Coins Button
                      GestureDetector(
                        onTap: () {
                          CurrencyTransferDialog.show(
                            context: context,
                            targetUserId: widget.userID,
                            targetUserName: profile["name"] ?? "User",
                            initialCurrency: 'coin',
                          );
                        },
                        child: Container(
                          height: 38,
                          width: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFFF8008), Color(0xFFFFC837)]),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: const Icon(Icons.monetization_on, color: Colors.white, size: 18),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Send Diamonds Button
                      GestureDetector(
                        onTap: () {
                          CurrencyTransferDialog.show(
                            context: context,
                            targetUserId: widget.userID,
                            targetUserName: profile["name"] ?? "User",
                            initialCurrency: 'diamond',
                          );
                        },
                        child: Container(
                          height: 38,
                          width: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF00E5FF), Color(0xFF0072FF)]),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: const Color(0xFF0072FF).withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: const Icon(Icons.diamond, color: Colors.white, size: 18),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Join User's Active Live Room ("Follow Into Room")
                      GestureDetector(
                        onTap: () => FollowRoomHelper.joinFollowedUserRoom(
                          context,
                          targetUserId: widget.userID,
                          targetUserName: profile["name"]?.toString() ?? "User",
                        ),
                        child: Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)]),
                            borderRadius: BorderRadius.circular(19),
                            boxShadow: [
                              BoxShadow(color: const Color(0xFF7B3AF5).withOpacity(0.35), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.sensors_rounded, color: Colors.white, size: 15),
                              SizedBox(width: 4),
                              Text("Room", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Send Gift Button
                      GestureDetector(
                        onTap: () => _showGiftDialog(context, profile),
                        child: Container(
                          height: 38,
                          width: 38,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: const Color(0xFFFF416C).withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2)),
                            ],
                          ),
                          child: const Icon(Icons.card_giftcard, color: Colors.white, size: 18),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        }),
      ),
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

  Widget _buildStatColumn(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
      ],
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

  Widget _buildMomentsTab(Map<String, dynamic> profile) {
    List posts = profile["userPost"] ?? [];
    if (posts.isEmpty) {
      return const Center(child: Text("No moments shared yet", style: TextStyle(color: Colors.grey)));
    }
    return GridView.builder(
      padding: const EdgeInsets.all(10),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: posts.length > 9 ? 9 : posts.length,
      itemBuilder: (context, index) {
        var post = posts[index];
        String? imageUrl = post["postImage"] ?? post["coverImage"] ?? post["profileImage"];
        return GestureDetector(
          onTap: () {
            Get.to(() => SecondUserPost(secounduserID: widget.userID));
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
                      errorWidget: (c, u, e) => const Center(child: Icon(Icons.image, color: Colors.grey)),
                    )
                  : const Center(child: Icon(Icons.videocam, color: Colors.grey)),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileInfoTab(Map<String, dynamic> profile) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow("Country", profile["country"]?.toString() ?? "Global"),
          const Divider(),
          _buildInfoRow("Gender", profile["gender"]?.toString() ?? "Secret"),
          const Divider(),
          _buildInfoRow("Age", "${profile["age"] ?? 22} years old"),
          const Divider(),
          _buildInfoRow("Bio", profile["bio"]?.toString() ?? "I am a Chat All U Can user!"),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildHonorTab(Map<String, dynamic> profile) {
    int vipLevel = int.tryParse((profile["vipLevel"] ?? 0).toString()) ?? 0;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  const Icon(Icons.workspace_premium, color: Colors.amber, size: 40),
                  const SizedBox(height: 5),
                  Text(vipLevel > 0 ? "VIP $vipLevel" : "No VIP", style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Text("VIP Status", style: TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
              Column(
                children: [
                  const Icon(Icons.military_tech, color: Colors.purple, size: 40),
                  const SizedBox(height: 5),
                  Text("LV.${profile["level"] ?? 1}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Text("User Level", style: TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
              Column(
                children: [
                  const Icon(Icons.stars, color: Colors.cyan, size: 40),
                  const SizedBox(height: 5),
                  Text("Rank #${profile["wealthLevel"] ?? 1}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  const Text("Wealth Rank", style: TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGiftsReceivedTab(Map<String, dynamic> profile) {
    return const Center(
      child: Text("Gifts received will be shown here", style: TextStyle(color: Colors.grey)),
    );
  }
}
