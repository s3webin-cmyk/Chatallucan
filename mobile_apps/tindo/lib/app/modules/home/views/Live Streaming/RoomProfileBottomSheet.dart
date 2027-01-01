import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/APP_variables/RoomLevelRules.dart';
import 'package:chat_all_u_can/app/custom/refer_earn_event_card.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/edite_profile_service.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'RoomAnnouncementScreen.dart';

class RoomProfileBottomSheet extends StatefulWidget {
  final String hostName;
  final String hostId;
  final String hostImage;
  final int followerCount;
  final String mongoID;
  final int currentMics;
  final String? currentMode;
  final Function(int) onMicCountChanged;
  final Function(String)? onThemeChanged;
  final Function(String mode)? onModeChanged;
  final Function(String perm)? onMicPermissionChanged;
  final Function(String perm)? onRoomEnterPermissionChanged;
  final Function(String roomFrame)? onRoomFrameChanged;
  final Function(String newName, String newImage)? onRoomProfileUpdated;
  final Function(String newAnnouncement)? onAnnouncementUpdated;
  final Function(bool isFollowing)? onFollowChanged;
  final List<dynamic>? viewers;

  const RoomProfileBottomSheet({
    Key? key,
    required this.hostName,
    required this.hostId,
    required this.hostImage,
    required this.followerCount,
    required this.mongoID,
    required this.currentMics,
    this.currentMode,
    required this.onMicCountChanged,
    this.onThemeChanged,
    this.onModeChanged,
    this.onMicPermissionChanged,
    this.onRoomEnterPermissionChanged,
    this.onRoomFrameChanged,
    this.onRoomProfileUpdated,
    this.onAnnouncementUpdated,
    this.onFollowChanged,
    this.viewers,
  }) : super(key: key);

  @override
  State<RoomProfileBottomSheet> createState() => _RoomProfileBottomSheetState();
}

class _RoomProfileBottomSheetState extends State<RoomProfileBottomSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int micCount = 4;
  String currentTheme = "Nature";
  final List<String> availableThemes = ["Nature", "Party", "Beach", "Jungle", "DJ"];

  late String _hostName;
  late String _hostImage;
  String _announcement = "Welcome everyone! Let's chat and have fun together!";
  int _level = 1;
  int _currentExp = 150;
  int _targetExp = 5250;
  String _mode = "chat";
  bool get isHost =>
      widget.hostId.toString().trim() == userID.toString().trim() ||
      widget.hostId.toString().isEmpty ||
      isAppAdmin.value ||
      parseSafeBool(getstorage.read("isAppAdmin"));

  String _roomEnterPermission = "Everyone";
  String _micPermission = "Everyone";
  List<dynamic> _followersList = [];
  List<dynamic> _filteredFollowersList = [];
  bool _isLoadingFollowers = false;
  String _memberFilterMode = "inRoom"; // inRoom | followers
  final TextEditingController _followerSearchController = TextEditingController();

  String _tag = "Chat";
  String _roomFrame = "";
  String _roomPresentation = "";
  bool _isLocked = false;
  bool _hasRoomPremium = false;
  int _maxAdmins = 10;
  int _nonHostAdminCount = 0;
  int _hostVipLevel = 0;
  int _maxAllowedMics = 10;
  int _roomThemeLimit = 0;
  List<String> _roomSkinsGallery = [];
  List<String> _roomAdminIds = [];
  int _realFollowerCount = 0;
  String? _displayNumericId;
  bool _isPermanentAdminRoom = false;
  bool _isFamilyRoom = false;
  String? _familyId;
  String _familyRoomAccess = "Family Only";
  bool _isFollowingHost = false;

  bool get isGlobalAppAdmin => isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
  bool get isPrimaryAppOwner {
    final em = (getstorage.read("UserEmail") ?? "").toString().toLowerCase().trim();
    return em == "droy1998dipak@gmail.com" || em == "devenmori@gmail.com";
  }
  bool get isOwnerOnly => widget.hostId.toString().trim() == userID.toString().trim() || isPrimaryAppOwner;
  bool get isRoomAdminActor => _roomAdminIds.contains(userID.toString().trim());
  bool get isHostOrAdmin => isHost || isRoomAdminActor || isGlobalAppAdmin;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    micCount = widget.currentMics.clamp(1, RoomLevelRules.maxSeatsCap);
    if (widget.currentMode != null && widget.currentMode!.trim().isNotEmpty) {
      _mode = widget.currentMode!.trim();
    }
    _hostName = widget.hostName.isNotEmpty ? widget.hostName : "Party Room";
    _hostImage = widget.hostImage.isNotEmpty ? Constant.resolveImage(widget.hostImage) : "";
    _fetchRoomProfile();
    _fetchFollowers();
  }

  Future<void> _fetchRoomProfile() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.mongoID}&viewerId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        var data = jsonDecode(res.body);
        if (data["status"] == true && data["profile"] != null) {
          var p = data["profile"];
          if (mounted) {
            setState(() {
              if (p["roomName"] != null && p["roomName"].toString().isNotEmpty) {
                _hostName = p["roomName"].toString();
              } else if (p["roomTitle"] != null && p["roomTitle"].toString().isNotEmpty) {
                _hostName = p["roomTitle"].toString();
              } else {
                _hostName = "Party Room";
              }
              if (p["roomImage"] != null && p["roomImage"].toString().isNotEmpty) {
                _hostImage = Constant.resolveImage(p["roomImage"].toString());
              } else {
                _hostImage = "";
              }
              if (p["announcement"] != null && p["announcement"].toString().isNotEmpty) {
                _announcement = p["announcement"].toString();
              }
              if (p["roomEnterPermission"] != null && p["roomEnterPermission"].toString().isNotEmpty) {
                _roomEnterPermission = p["roomEnterPermission"].toString();
              }
              if (p["micPermission"] != null && p["micPermission"].toString().isNotEmpty) {
                _micPermission = p["micPermission"].toString();
              }
              if (p["theme"] != null && p["theme"].toString().isNotEmpty) {
                currentTheme = p["theme"].toString();
              }
              if (p["mode"] != null && p["mode"].toString().isNotEmpty) {
                _mode = p["mode"].toString();
              }
              if (p["roomFrame"] != null) {
                _roomFrame = p["roomFrame"].toString();
              }
              if (p["maxAdmins"] != null) {
                _maxAdmins = (p["maxAdmins"] as num).toInt();
              }
              if (p["hostVipLevel"] != null) {
                _hostVipLevel = (p["hostVipLevel"] as num).toInt();
              }
              if (p["hasRoomPremium"] != null) {
                _hasRoomPremium = p["hasRoomPremium"] == true;
              }
              if (p["maxAllowedMics"] != null) {
                _maxAllowedMics = (p["maxAllowedMics"] as num).toInt().clamp(1, RoomLevelRules.maxSeatsCap);
              }
              if (p["roomThemePictureLimit"] != null) {
                _roomThemeLimit = (p["roomThemePictureLimit"] as num).toInt();
              }
              if (p["roomSkinsGallery"] is List) {
                _roomSkinsGallery = (p["roomSkinsGallery"] as List).map((e) => e.toString()).toList();
              }
              if (p["roomPresentation"] != null) {
                _roomPresentation = p["roomPresentation"].toString();
              }
              if (p["isLocked"] != null) {
                _isLocked = p["isLocked"] == true;
              }
              _isPermanentAdminRoom = p["isPermanentAdminRoom"] == true;
              _isFamilyRoom = p["isFamilyRoom"] == true;
              _familyId = p["familyId"]?.toString();
              if (p["familyRoomAccess"] != null && p["familyRoomAccess"].toString().isNotEmpty) {
                _familyRoomAccess = p["familyRoomAccess"].toString();
              } else if (_isFamilyRoom && p["roomEnterPermission"] != null) {
                _familyRoomAccess = p["roomEnterPermission"].toString();
              }
              if (p["admins"] is List) {
                final list = p["admins"] as List;
                _roomAdminIds = list.map((a) => a.toString()).toList();
                _nonHostAdminCount = list.where((a) => a.toString() != widget.hostId.toString()).length;
              }
              if (p["followerCount"] != null) {
                _realFollowerCount = (p["followerCount"] as num).toInt();
              }
              if (p["isFollowing"] != null) {
                _isFollowingHost = p["isFollowing"] == true;
              }
              if (p["roomTopic"] != null && p["roomTopic"].toString().isNotEmpty && p["roomTopic"].toString().toLowerCase() != "blind date") {
                _tag = p["roomTopic"].toString();
              }
              if (p["micCount"] != null) {
                final parsedMic = int.tryParse(p["micCount"].toString()) ?? micCount;
                micCount = parsedMic.clamp(1, RoomLevelRules.maxSeatsCap);
              }
              _level = ((p["roomLevel"] ?? p["level"] ?? 1) as num).toInt().clamp(1, 999);
              final pRoomNum = p["roomNumber"]?.toString().trim() ?? "";
              _displayNumericId = formatNumericId(
                widget.mongoID.isNotEmpty ? widget.mongoID : widget.hostId,
                preferredNumeric: pRoomNum,
              );
              _currentExp = ((p["roomExp"] ?? p["currentXp"] ?? 150) as num).toInt();
              _targetExp = ((p["roomTargetExp"] ?? p["targetXp"] ?? 5250) as num).toInt();
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching room profile: $e");
    }
  }

  Future<void> _fetchFollowers() async {
    if (!mounted) return;
    setState(() => _isLoadingFollowers = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}${Constant.followListUrl}?userId=${widget.hostId}&type=followers"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["userFollow"] is List) {
          if (mounted) {
            setState(() {
              _followersList = data["userFollow"];
              _realFollowerCount = _followersList.length;
              _filterFollowers(_followerSearchController.text);
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching followers: $e");
    } finally {
      if (mounted) setState(() => _isLoadingFollowers = false);
    }
  }

  void _filterFollowers(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filteredFollowersList = List.from(_followersList);
      });
    } else {
      final q = query.toLowerCase().trim();
      setState(() {
        _filteredFollowersList = _followersList.where((u) {
          final userObj = u["from"] is Map ? u["from"] : (u["to"] is Map ? u["to"] : u);
          final name = (u["name"] ?? userObj["name"] ?? "").toString().toLowerCase();
          final uId = (u["uniqueId"] ?? userObj["uniqueId"] ?? u["userId"] ?? userObj["_id"] ?? u["_id"] ?? "").toString().toLowerCase();
          return name.contains(q) || uId.contains(q);
        }).toList();
      });
    }
  }

  Future<void> _updateRoomSettingAPI(Map<String, dynamic> body) async {
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings"),
        headers: {
          "Content-Type": "application/json",
          "key": Constant.SECRET_KEY,
        },
        body: jsonEncode({
          "liveStreamingId": widget.mongoID,
          "userId": userID,
          ...body,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: "Settings updated", backgroundColor: Colors.green);
        } else if (data["message"] != null) {
          Fluttertoast.showToast(msg: data["message"].toString(), backgroundColor: Colors.deepOrange);
        }
      }
    } catch (e) {
      debugPrint("Error updating room setting: $e");
    }
  }

  Future<void> _updateProfilePicture() async {
    if (!isHostOrAdmin) {
      Fluttertoast.showToast(msg: "Only the room host or admin can update room DP");
      return;
    }
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Change Profile Picture", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 15),
              ListTile(
                leading: const Icon(Icons.photo_library, color: Color(0xFF7B3AF5)),
                title: const Text("Choose from Gallery", style: TextStyle(color: Colors.black87)),
                onTap: () async {
                  Get.back();
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
                  if (picked != null) {
                    await _uploadNewAvatar(File(picked.path));
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt, color: Color(0xFF7B3AF5)),
                title: const Text("Take a Photo", style: TextStyle(color: Colors.black87)),
                onTap: () async {
                  Get.back();
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.camera, imageQuality: 80);
                  if (picked != null) {
                    await _uploadNewAvatar(File(picked.path));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadNewAvatar(File file) async {
    try {
      Fluttertoast.showToast(msg: "Uploading room cover image...");
      var request = http.MultipartRequest(
        'POST',
        Uri.parse("${Constant.BASE_URL}liveUser/uploadSkin"),
      );
      request.headers.addAll({"key": Constant.SECRET_KEY});
      request.fields["userId"] = userID;
      request.files.add(await http.MultipartFile.fromPath('skinImage', file.path));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        var resData = jsonDecode(response.body);
        if (resData["status"] == true && resData["skinUrl"] != null) {
          String skinUrl = resData["skinUrl"].toString();
          final resolved = Constant.resolveImage(skinUrl);
          setState(() {
            _hostImage = "$resolved?t=${DateTime.now().millisecondsSinceEpoch}";
          });

          // Save roomImage independently
          await http.post(
            Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings"),
            headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
            body: jsonEncode({
              "liveStreamingId": widget.mongoID,
              "userId": userID,
              "roomImage": resolved,
            }),
          );

          widget.onRoomProfileUpdated?.call(_hostName, resolved);
          try {
            liveSocket.emit("roomProfileUpdate", {
              "liveRoom": widget.mongoID,
              "roomImage": resolved,
              "roomName": _hostName,
            });
          } catch (_) {}

          Fluttertoast.showToast(msg: "Room cover image updated successfully!", backgroundColor: Colors.green);
        } else {
          Fluttertoast.showToast(msg: "Failed to upload room image");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error uploading image: $e");
    }
  }

  void _editHostName() {
    if (!isHostOrAdmin) {
      Fluttertoast.showToast(msg: "Only the room host or admin can edit the room name");
      return;
    }
    final nameController = TextEditingController(text: _hostName);
    Get.defaultDialog(
      title: "Edit Room Name",
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
      backgroundColor: const Color(0xFF1E1B2E),
      content: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: TextField(
          controller: nameController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: "Enter room name",
            hintStyle: TextStyle(color: Colors.white54),
            border: OutlineInputBorder(),
          ),
        ),
      ),
      textConfirm: "Save",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      cancelTextColor: Colors.white70,
      buttonColor: const Color(0xFF7B3AF5),
      onConfirm: () async {
        String newName = nameController.text.trim();
        if (newName.isEmpty) {
          Fluttertoast.showToast(msg: "Room name cannot be empty");
          return;
        }
        Get.back();
        try {
          setState(() {
            _hostName = newName;
          });
          if (widget.hostId.toString().trim() == userID.toString().trim() && newName.toLowerCase() != "hey!come and lets chat") {
            getstorage.write("RoomName", newName);
          }
          widget.onRoomProfileUpdated?.call(newName, _hostImage);
          try {
            liveSocket.emit("roomProfileUpdate", {
              "liveRoom": widget.mongoID,
              "roomName": newName,
              "roomTitle": newName,
              "roomImage": _hostImage,
            });
          } catch (_) {}

          // Save roomName independently
          await http.post(
            Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings"),
            headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
            body: jsonEncode({
              "liveStreamingId": widget.mongoID,
              "userId": userID,
              "roomName": newName,
              "roomTitle": newName,
            }),
          );
          Fluttertoast.showToast(msg: "Room name updated successfully!", backgroundColor: Colors.green);
        } catch (e) {
          Fluttertoast.showToast(msg: "Failed to update room name: $e");
        }
      },
    );
  }

  void _editAnnouncement() {
    Get.to(() => RoomAnnouncementScreen(
      liveStreamingId: widget.mongoID,
      currentAnnouncement: _announcement,
      isHost: isHostOrAdmin,
      onAnnouncementUpdated: (newAnnounce) {
        setState(() => _announcement = newAnnounce);
        widget.onAnnouncementUpdated?.call(newAnnounce);
      },
    ));
  }

  void _showInviteAvailableUsers() {
    Get.bottomSheet(
      Container(
        height: MediaQuery.of(context).size.height * 0.7,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E2C),
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: _InviteAvailableUsersView(
          liveRoomId: widget.mongoID,
          hostName: _hostName,
        ),
      ),
      isScrollControlled: true,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Column(
          children: [
            // Header with Close and Share
          Padding(
            padding: const EdgeInsets.fromLTRB(15, 15, 15, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(icon: const Icon(Icons.close, color: Colors.black54), onPressed: () => Get.back()),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.share, color: Colors.black54),
                      tooltip: "Invite Users",
                      onPressed: _showInviteAvailableUsers,
                    ),
                    IconButton(icon: const Icon(Icons.more_vert, color: Colors.black54), onPressed: () {}),
                    IconButton(icon: const Icon(Icons.power_settings_new, color: Colors.black54), onPressed: () => Get.back()),
                  ],
                ),
              ],
            ),
          ),
          
          // Tab Bar
          TabBar(
            controller: _tabController,
            isScrollable: true,
            labelColor: Colors.black,
            unselectedLabelColor: Colors.black54,
            indicatorColor: const Color(0xFF7B3AF5),
            tabs: [
              const Tab(text: "Profile"),
              Tab(text: "Follower(${_followersList.isNotEmpty ? _followersList.length : (_realFollowerCount > 0 ? _realFollowerCount : widget.followerCount)})"),
              const Tab(text: "Events"),
            ],
          ),
          const Divider(height: 1, color: Colors.black12),
          
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildProfileTab(),
                _buildFollowersTab(),
                _buildEventsTab(),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _buildProfileTab() {
  return ListView(
    padding: EdgeInsets.fromLTRB(20, 16, 20, 30 + MediaQuery.of(context).padding.bottom),
    children: [
        // Host Info Header (Image 3)
        Row(
          children: [
            GestureDetector(
              onTap: isHostOrAdmin ? _updateProfilePicture : null,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: _hostImage.isNotEmpty
                        ? Image.network(
                            _hostImage,
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 76,
                              height: 76,
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)]),
                              ),
                              child: const Icon(Icons.meeting_room_rounded, size: 36, color: Colors.white),
                            ),
                          )
                        : Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)]),
                            ),
                            child: const Icon(Icons.meeting_room_rounded, size: 36, color: Colors.white),
                          ),
                  ),
                  if (isHostOrAdmin)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.sync, color: Colors.white, size: 13),
                      ),
                    ),
                  if (isHostOrAdmin)
                    Positioned(
                      bottom: 4,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt, color: Colors.white, size: 12),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _hostName,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isHostOrAdmin)
                        GestureDetector(
                          onTap: _editHostName,
                          child: const Padding(
                            padding: EdgeInsets.only(left: 6),
                            child: Icon(Icons.edit_note, color: Colors.black54, size: 22),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        "ID:${_displayNumericId ?? formatNumericId(widget.mongoID.isNotEmpty ? widget.mongoID : widget.hostId)}",
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                      const SizedBox(width: 5),
                      GestureDetector(
                        onTap: () {
                          final copyId = _displayNumericId ?? formatNumericId(widget.mongoID.isNotEmpty ? widget.mongoID : widget.hostId);
                          Clipboard.setData(ClipboardData(text: copyId));
                          Fluttertoast.showToast(msg: "ID copied to clipboard!");
                        },
                        child: const Icon(Icons.copy, color: Colors.black38, size: 14),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.shield, color: Color(0xFFD4AF37), size: 16),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        
        // Level Progress (Image 3)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("Level", style: TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w600)),
            GestureDetector(
              onTap: () {
                Fluttertoast.showToast(msg: "Reach $_targetExp EXP to unlock LV.${_level + 1}");
              },
              child: const Icon(Icons.help_outline, color: Colors.black38, size: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text("LV.$_level", style: const TextStyle(color: Color(0xFF7B3AF5), fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                height: 5,
                decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(3)),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    double progress = (_targetExp > 0 ? (_currentExp / _targetExp) : 0.85).clamp(0.0, 1.0);
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: constraints.maxWidth * progress,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFFE040FB)]),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            Text("LV.${_level + 1}", style: const TextStyle(color: Colors.black38, fontWeight: FontWeight.bold, fontStyle: FontStyle.italic)),
          ],
        ),
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            "${_currentExp > 0 ? _currentExp : 82530}/${_targetExp > 0 ? _targetExp : 99000}",
            style: const TextStyle(color: Colors.black45, fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ),
        
        const SizedBox(height: 10),
        const Divider(color: Colors.black12),
        
        // Options List
        if (isHostOrAdmin)
          _buildListTile(
            "Room DP / Cover Photo",
            trailingText: "Change DP",
            onTap: _updateProfilePicture,
          ),
        _buildListTile(
          "Room Frame",
          trailingText: _roomFrame.isEmpty ? "None" : _roomFrame.replaceAll("_", " "),
          onTap: () {
            if (isHostOrAdmin) {
              _showRoomFrameSelector();
            } else {
              Fluttertoast.showToast(msg: "Only the room host/admin can change room frame");
            }
          },
        ),
        _buildListTile("Tag", trailingText: _tag, onTap: () {
          if (isHostOrAdmin) _showTopicSelector();
        }),
        _buildListTile(
          "Announcement",
          subtitle: _announcement,
          trailingWidget: isHostOrAdmin ? const Icon(Icons.chevron_right, color: Colors.black26) : null,
          onTap: isHostOrAdmin ? _editAnnouncement : null,
        ),
        _buildListTile(
          "Room Presentation",
          subtitle: _roomPresentation.isNotEmpty ? _roomPresentation : "Add welcome presentation note...",
          trailingWidget: isHostOrAdmin ? const Icon(Icons.chevron_right, color: Colors.black26) : null,
          onTap: isHostOrAdmin ? _editRoomPresentation : null,
        ),
        if (isHostOrAdmin)
          _buildListTile(
            "Lock Room (Diamonds / VIP 6+)",
            trailingText: _isLocked ? "Locked 🔒" : (_hostVipLevel >= 10 ? "Free Lock" : (_hostVipLevel >= 6 ? "1-Wk Free" : "50 💎")),
            onTap: _toggleRoomLock,
          ),
        _buildListTile("Follower", trailingText: "${_followersList.isNotEmpty ? _followersList.length : (_realFollowerCount > 0 ? _realFollowerCount : widget.followerCount)}"),
        _buildListTile("Country", trailingText: "India"),
        if (_isFamilyRoom)
          _buildListTile(
            "Family Room Access",
            trailingText: _familyRoomAccess.toLowerCase() == "family only"
                ? "Family Only 🔒"
                : "Any Users 🌐",
            onTap: _showFamilyRoomAccessSelector,
          )
        else
          _buildListTile(
            "Room enter permission",
            trailingText: _roomEnterPermission,
            onTap: () {
              if (isHostOrAdmin) {
                _showRoomEnterPermissionSelector();
              } else {
                Fluttertoast.showToast(msg: "Only the room host/admin can change permissions");
              }
            },
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text("Number of Mic", style: TextStyle(color: Colors.black54)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Text("$micCount", style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          ),
          onTap: () {
            if (isHostOrAdmin) {
              _showMicCountSelector();
            } else {
              Fluttertoast.showToast(msg: "Only the room host/admin can change mic count");
            }
          },
        ),
        _buildListTile(
          "Mode",
          trailingWidget: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.purple.shade50,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.purple.shade100),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_modeIcon(_mode), color: const Color(0xFF7B3AF5), size: 14),
                    const SizedBox(width: 4),
                    Text(
                      RoomLevelRules.modeLabel(_mode),
                      style: const TextStyle(color: Color(0xFF7B3AF5), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          ),
          onTap: () {
            if (isHostOrAdmin) {
              _showModeSelector();
            } else {
              Fluttertoast.showToast(msg: "Only Host or Room Admins can start PK, Music, or Video Room");
            }
          },
        ),
        _buildListTile(
          "Mic permission",
          trailingText: _micPermission,
          onTap: () {
            if (isHostOrAdmin) {
              _showMicPermissionSelector();
            } else {
              Fluttertoast.showToast(msg: "Only Host or Room Admins can change mic permission");
            }
          },
        ),
        _buildListTile(
          "Blocked list",
          onTap: () {
            _showBlockedUsersSheet();
          },
        ),
        
        const SizedBox(height: 20),

        // Explicit Leave Room Action + Follow Action (viewers / non-host)
        if (widget.hostId.toString().trim() != userID.toString().trim()) ...[
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: () {
                Get.back(); // Close sheet
                Get.back(); // Leave live room
              },
              icon: const Icon(Icons.exit_to_app, color: Colors.redAccent),
              label: const Text("Leave Room", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.redAccent),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () async {
                final nextFollow = !_isFollowingHost;
                setState(() {
                  _isFollowingHost = nextFollow;
                  _realFollowerCount = nextFollow
                      ? _realFollowerCount + 1
                      : (_realFollowerCount > 0 ? _realFollowerCount - 1 : 0);
                });
                widget.onFollowChanged?.call(nextFollow);
                try {
                  await FollowRequestServices().followRequestServices(widget.hostId);
                  await _fetchFollowers();
                } catch (_) {}
                Fluttertoast.showToast(
                  msg: nextFollow ? "Following this room!" : "Unfollowed room",
                  backgroundColor: nextFollow ? Colors.green : Colors.black87,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _isFollowingHost ? Colors.grey.shade100 : const Color(0xFF7B3AF5),
                foregroundColor: _isFollowingHost ? Colors.black54 : Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              ),
              child: Text(
                _isFollowingHost ? "✓ Following Room (Tap to Unfollow)" : "+ Follow Room",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: _isFollowingHost ? Colors.black54 : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _editRoomPresentation() async {
    final ctrl = TextEditingController(text: _roomPresentation);
    Get.dialog(
      AlertDialog(
        title: const Text("Room Presentation"),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          maxLength: 200,
          decoration: const InputDecoration(hintText: "Write room presentation / rules shown in room..."),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B3AF5), foregroundColor: Colors.white),
            onPressed: () async {
              final val = ctrl.text.trim();
              setState(() => _roomPresentation = val);
              await _updateRoomSettingAPI({"roomPresentation": val});
              Get.back();
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleRoomLock() async {
    final nextLock = !_isLocked;
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "liveStreamingId": widget.mongoID,
          "userId": userID,
          "isLocked": nextLock,
          "lockDiamondFee": 50,
        }),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        setState(() => _isLocked = nextLock);
        Fluttertoast.showToast(msg: nextLock ? "Room Locked 🔒" : "Room Unlocked 🔓", backgroundColor: Colors.green);
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Could not lock room", backgroundColor: Colors.deepOrange);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Lock error: $e");
    }
  }

  void _showRoomFrameSelector() {
    final frames = [
      {"key": "", "label": "None (No Room Frame)"},
      {"key": "frame_royal_gold", "label": "Royal Gold Room Frame"},
      {"key": "frame_cyber_neon", "label": "Cyber Neon Room Frame"},
      {"key": "frame_galaxy_nebula", "label": "Galaxy Nebula Room Frame"},
      {"key": "frame_silver", "label": "Silver Starlight Frame"},
      {"key": "vip_badge_1", "label": "VIP Crimson Crest Frame"},
    ];
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Select Room Avatar Frame",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              const Text(
                "This frame decorates your Room DP only (separate from your personal ID frame)",
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              ...frames.map((f) {
                final key = f["key"]!;
                final label = f["label"]!;
                final isSelected = _roomFrame == key;
                return ListTile(
                  title: Text(
                    label,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? const Color(0xFF7B3AF5) : Colors.black87,
                    ),
                  ),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null,
                  onTap: () {
                    setState(() => _roomFrame = key);
                    _updateRoomSettingAPI({"roomFrame": key});
                    widget.onRoomFrameChanged?.call(key);
                    Get.back();
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showTopicSelector() {
    final topics = ["Chat", "Music", "Friend", "Gaming"];
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Select Room Tag / Topic", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
              const SizedBox(height: 15),
              ...topics.map((t) => ListTile(
                title: Text(t, style: TextStyle(fontWeight: _tag == t ? FontWeight.bold : FontWeight.normal, color: _tag == t ? const Color(0xFF7B3AF5) : Colors.black87)),
                trailing: _tag == t ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null,
                onTap: () {
                  setState(() => _tag = t);
                  _updateRoomSettingAPI({"roomTopic": t});
                  Get.back();
                },
              )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFollowersTab() {
    final List<dynamic> roomViewers = (widget.viewers ?? [])
        .where((v) => v is Map && (v["userId"] ?? v["_id"] ?? "").toString().trim().isNotEmpty)
        .toList();
    final String q = _followerSearchController.text.toLowerCase().trim();
    final List<dynamic> activeMemberSource = _memberFilterMode == "inRoom" ? roomViewers : _filteredFollowersList;
    final List<dynamic> displayList = q.isEmpty
        ? activeMemberSource
        : activeMemberSource.where((u) {
            final userObj = u is Map && u["from"] is Map ? u["from"] : (u is Map && u["to"] is Map ? u["to"] : u);
            final name = (u["name"] ?? userObj["name"] ?? "").toString().toLowerCase();
            final uId = (u["uniqueId"] ?? userObj["uniqueId"] ?? u["userId"] ?? userObj["_id"] ?? u["_id"] ?? "").toString().toLowerCase();
            return name.contains(q) || uId.contains(q);
          }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 6),
          child: Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: Text("In Room (${roomViewers.length})"),
                  selected: _memberFilterMode == "inRoom",
                  selectedColor: const Color(0xFF7B3AF5),
                  labelStyle: TextStyle(
                    color: _memberFilterMode == "inRoom" ? Colors.white : Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _memberFilterMode = "inRoom"),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: Text("Followers (${_followersList.length})"),
                  selected: _memberFilterMode == "followers",
                  selectedColor: const Color(0xFF7B3AF5),
                  labelStyle: TextStyle(
                    color: _memberFilterMode == "followers" ? Colors.white : Colors.black87,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                  onSelected: (_) => setState(() => _memberFilterMode = "followers"),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 2, 15, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    _memberFilterMode == "inRoom"
                        ? "Room Members (${roomViewers.length})"
                        : "Followers (${_followersList.length})",
                    style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w600, fontSize: 13.5),
                  ),
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: () {
                      Fluttertoast.showToast(
                        msg: _hostVipLevel > 0
                            ? "VIP $_hostVipLevel Host: up to $_maxAdmins Room Admins"
                            : "Normal Host: $_maxAdmins Admins max. Upgrade VIP for up to 25!",
                      );
                    },
                    child: const Icon(Icons.help_outline, color: Colors.black38, size: 16),
                  ),
                ],
              ),
              Text(
                _hostVipLevel > 0
                    ? "Admin: $_nonHostAdminCount/$_maxAdmins (VIP)"
                    : "Admin: $_nonHostAdminCount/$_maxAdmins",
                style: TextStyle(
                  color: _hostVipLevel > 0 ? const Color(0xFF7B3AF5) : Colors.black54,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
          child: Container(
            height: 42,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(21),
            ),
            child: TextField(
              controller: _followerSearchController,
              style: const TextStyle(color: Colors.black87, fontSize: 14),
              cursorColor: const Color(0xFF7B3AF5),
              onChanged: (v) {
                _filterFollowers(v);
                setState(() {});
              },
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Colors.black38, size: 20),
                suffixIcon: _followerSearchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.black38, size: 18),
                        onPressed: () {
                          _followerSearchController.clear();
                          _filterFollowers("");
                          setState(() {});
                        },
                      )
                    : null,
                hintText: "Search by username or ID",
                hintStyle: const TextStyle(color: Colors.black38, fontSize: 14),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: (_memberFilterMode == "followers" && _isLoadingFollowers)
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF7B3AF5)))
              : displayList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 48, color: Colors.grey.shade300),
                          const SizedBox(height: 8),
                          Text(
                            _followerSearchController.text.isNotEmpty
                                ? "No matching users"
                                : (_memberFilterMode == "inRoom" ? "No viewers in room yet" : "No followers yet"),
                            style: const TextStyle(color: Colors.black45, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                      itemCount: displayList.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final follower = displayList[index];
                        final userObj = follower["from"] is Map
                            ? follower["from"]
                            : (follower["to"] is Map ? follower["to"] : follower);
                        final followerId = (follower["userId"] ?? userObj["_id"] ?? follower["_id"] ?? "").toString();
                        final followerUniqueId = (follower["uniqueId"] ?? userObj["uniqueId"] ?? "").toString().trim();
                        final name = (follower["name"] ?? userObj["name"])?.toString() ?? "User";
                        final age = (follower["age"] ?? userObj["age"] ?? 22).toString();
                        final gender = (follower["gender"] ?? userObj["gender"] ?? "male").toString().toLowerCase();
                        final isMale = gender != "female";
                        final level = "Lv.${follower["level"] ?? userObj["level"] ?? 1}";
                        final imgUrl = (follower["profileImage"] ?? userObj["profileImage"] ?? "").toString();
                        final isAlreadyAdmin = _roomAdminIds.contains(followerId);

                        return _buildDynamicFollowerItem(
                          name,
                          age,
                          isMale,
                          level,
                          imgUrl,
                          uniqueId: followerUniqueId,
                          targetId: followerId,
                          isAlreadyAdmin: isAlreadyAdmin,
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildEventsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: const [
        ReferEarnEventCard(compact: true),
      ],
    );
  }

  Widget _buildListTile(String title, {String? subtitle, String? trailingText, Widget? trailingWidget, VoidCallback? onTap}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: const TextStyle(color: Colors.black54)),
      subtitle: subtitle != null ? Text(subtitle, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)) : null,
      trailing: trailingWidget ?? (trailingText != null 
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(trailingText, style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
              const Icon(Icons.chevron_right, color: Colors.black26),
            ],
          )
        : const Icon(Icons.chevron_right, color: Colors.black26)),
      onTap: onTap ?? () {},
    );
  }

  Future<void> _toggleFollowerAdmin(String targetId, bool isCurrentlyAdmin) async {
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/assignRoomAdmin"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "liveStreamingId": widget.mongoID,
          "hostId": userID,
          "targetUserId": targetId,
          "action": isCurrentlyAdmin ? "remove" : "add",
        }),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true && data["admins"] is List) {
        setState(() {
          _roomAdminIds = (data["admins"] as List).map((e) => e.toString()).toList();
          _nonHostAdminCount = _roomAdminIds.where((a) => a != widget.hostId.toString()).length;
        });
        try {
          if (Get.isRegistered<PartyController>()) {
            Get.find<PartyController>().fetchManagedAdmins();
          }
        } catch (_) {}
        Fluttertoast.showToast(msg: data["message"] ?? "Updated Room Admin!", backgroundColor: Colors.green);
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Could not update admin", backgroundColor: Colors.deepOrange);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Admin error: $e");
    }
  }

  Widget _buildDynamicFollowerItem(
    String name,
    String age,
    bool isMale,
    String level,
    String imgUrl, {
    String uniqueId = "",
    String targetId = "",
    bool isAlreadyAdmin = false,
  }) {
    return Row(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: Colors.grey.shade300,
          backgroundImage: imgUrl.isNotEmpty ? NetworkImage(Constant.resolveImage(imgUrl)) : null,
          child: imgUrl.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isMale ? Colors.blue.shade400 : Colors.pink.shade400,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(isMale ? Icons.male : Icons.female, color: Colors.white, size: 12),
                        const SizedBox(width: 2),
                        Text(age, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFFFFA726), Color(0xFFFF7043)]),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(level, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                  ),
                  if (uniqueId.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      "ID:$uniqueId",
                      style: const TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        if ((isOwnerOnly || isGlobalAppAdmin) && targetId.isNotEmpty && targetId != widget.hostId.toString())
          ElevatedButton(
            onPressed: () => _toggleFollowerAdmin(targetId, isAlreadyAdmin),
            style: ElevatedButton.styleFrom(
              backgroundColor: isAlreadyAdmin ? Colors.grey.shade200 : const Color(0xFF7B3AF5),
              foregroundColor: isAlreadyAdmin ? Colors.black87 : Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 32),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: Text(isAlreadyAdmin ? "Remove" : "+ Admin", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
      ],
    );
  }

  IconData _modeIcon(String mode) {
    switch (mode.trim().toLowerCase()) {
      case "music":
        return Icons.music_note_rounded;
      case "videoroom":
        return Icons.ondemand_video_rounded;
      case "truthdare":
        return Icons.casino_rounded;
      case "pk":
        return Icons.flash_on_rounded;
      default:
        return Icons.chat_bubble_outline;
    }
  }

  void _showModeSelector() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Select Room Mode",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                "Switch the live room experience for everyone in the room",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 15),
              ...RoomLevelRules.roomModes.map((m) {
                final key = m["key"]!;
                final label = m["label"]!;
                final desc = m["description"]!;
                final isSelected = _mode.toLowerCase() == key.toLowerCase();
                return ListTile(
                  leading: Icon(_modeIcon(key), color: isSelected ? const Color(0xFF7B3AF5) : Colors.black54),
                  title: Text(
                    label,
                    style: TextStyle(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                      color: isSelected ? const Color(0xFF7B3AF5) : Colors.black87,
                    ),
                  ),
                  subtitle: Text(desc, style: const TextStyle(fontSize: 12, color: Colors.black45)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null,
                  onTap: () async {
                    setState(() => _mode = key);
                    Get.back();
                    await _updateRoomSettingAPI({"mode": key});
                    if (widget.onModeChanged != null) {
                      Get.back();
                      widget.onModeChanged!(key);
                    } else {
                      try {
                        liveSocket.emit("changeRoomMode", {
                          "mode": key,
                          "liveRoom": widget.mongoID,
                        });
                      } catch (_) {}
                    }
                  },
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  void _showFamilyRoomAccessSelector() {
    final options = [
      {
        "key": "Family Only",
        "title": "Family Members Only 🔒",
        "sub": "Only members of this family can join this audio room",
      },
      {
        "key": "Any Users",
        "title": "Any Users 🌐",
        "sub": "Open to everyone — any user in the app can join",
      },
    ];
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Family Audio Room Access",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                "Family members can toggle who is allowed to join anytime.",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 14),
              ...options.map((opt) {
                final k = opt["key"]!;
                final isSelected = _familyRoomAccess.toLowerCase() == k.toLowerCase();
                return ListTile(
                  title: Text(opt["title"]!, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
                  subtitle: Text(opt["sub"]!, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null,
                  onTap: () async {
                    try {
                      final res = await http.post(
                        Uri.parse("${Constant.BASE_URL}family/toggleRoomAccess"),
                        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
                        body: jsonEncode({
                          "userId": userID,
                          "familyId": _familyId ?? "",
                          "liveStreamingId": widget.mongoID,
                          "accessMode": k,
                        }),
                      );
                      final data = jsonDecode(res.body);
                      if (data["status"] == true) {
                        setState(() {
                          _familyRoomAccess = (data["familyRoomAccess"] ?? k).toString();
                          _roomEnterPermission = _familyRoomAccess;
                        });
                        widget.onRoomEnterPermissionChanged?.call(_familyRoomAccess);
                        Fluttertoast.showToast(msg: data["message"] ?? "Updated!");
                        Get.back();
                      } else {
                        Fluttertoast.showToast(msg: data["message"] ?? "Only family members can toggle this", backgroundColor: Colors.redAccent);
                      }
                    } catch (_) {
                      Fluttertoast.showToast(msg: "Network error toggling room access");
                    }
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showRoomEnterPermissionSelector() {
    final options = RoomLevelRules.roomEnterPermissionLevels.keys.toList();
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _isPermanentAdminRoom
                    ? "Room Enter Permission (Admin Unlocked)"
                    : "Room Enter Permission (${_hostVipLevel > 0 ? 'VIP $_hostVipLevel' : 'Normal User'})",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              Text(
                isGlobalAppAdmin
                    ? "Admin full permissions: Switch any room entry restriction freely"
                    : (_hostVipLevel > 0
                        ? "VIP unlocked: Restrict room to Everyone, VIP Only, Non-VIP, or Girls Only"
                        : "Normal rooms allow Everyone. Upgrade to VIP to unlock VIP/Girls Only filters!"),
                style: const TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 15),
              ...options.map((opt) {
                final reqVip = RoomLevelRules.requiredLevelForEnterPermission(opt);
                final isUnlocked = isGlobalAppAdmin || _isPermanentAdminRoom || _hostVipLevel >= reqVip;
                final isSelected = _roomEnterPermission.toLowerCase() == opt.toLowerCase();
                return ListTile(
                  title: Row(
                    children: [
                      Text(
                        opt,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: !isUnlocked
                              ? Colors.black38
                              : (isSelected ? const Color(0xFF7B3AF5) : Colors.black87),
                        ),
                      ),
                      if (reqVip > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: isUnlocked ? Colors.green.shade50 : Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "VIP",
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isUnlocked ? Colors.green.shade700 : Colors.deepOrange,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: !isUnlocked
                      ? const Icon(Icons.lock_outline, color: Colors.orange, size: 20)
                      : (isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null),
                  onTap: () {
                    if (!isUnlocked) {
                      Fluttertoast.showToast(
                        msg: "$opt is a VIP room permission! Upgrade to VIP to unlock.",
                        backgroundColor: Colors.deepOrange,
                        textColor: Colors.white,
                      );
                      return;
                    }
                    setState(() => _roomEnterPermission = opt);
                    _updateRoomSettingAPI({"roomEnterPermission": opt});
                    widget.onRoomEnterPermissionChanged?.call(opt);
                    Get.back();
                  },
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  void _showMicPermissionSelector() {
    final options = RoomLevelRules.micPermissionLevels.keys.toList();
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Mic Permission (Room LV.$_level)",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              const Text(
                "Level up your room to unlock stricter mic controls",
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 15),
              ...options.map((opt) {
                final reqLv = RoomLevelRules.requiredLevelForMicPermission(opt);
                final isUnlocked = isGlobalAppAdmin || _isPermanentAdminRoom || isRoomAdminActor || _level >= reqLv;
                final isSelected = _micPermission.toLowerCase() == opt.toLowerCase();
                return ListTile(
                  title: Row(
                    children: [
                      Text(
                        opt,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: !isUnlocked
                              ? Colors.black38
                              : (isSelected ? const Color(0xFF7B3AF5) : Colors.black87),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isUnlocked ? Colors.green.shade50 : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          "LV.$reqLv",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isUnlocked ? Colors.green.shade700 : Colors.deepOrange,
                          ),
                        ),
                      ),
                    ],
                  ),
                  trailing: !isUnlocked
                      ? const Icon(Icons.lock_outline, color: Colors.orange, size: 20)
                      : (isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null),
                  onTap: () {
                    if (!isUnlocked) {
                      Fluttertoast.showToast(
                        msg: "$opt unlocks at Room LV.$reqLv! Level up your room to unlock.",
                        backgroundColor: Colors.deepOrange,
                        textColor: Colors.white,
                      );
                      return;
                    }
                    setState(() => _micPermission = opt);
                    _updateRoomSettingAPI({"micPermission": opt});
                    widget.onMicPermissionChanged?.call(opt);
                    Get.back();
                  },
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  void _showBlockedUsersSheet() {
    Get.bottomSheet(
      _BlockedUsersSheet(
        hostId: widget.hostId,
        liveStreamingId: widget.mongoID,
        isHostOwner: isOwnerOnly,
        viewers: widget.viewers,
      ),
      isScrollControlled: true,
    );
  }

  void _showRoomPremiumPlansSheet() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF141224),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Unlock 15 & 25 Mic Room Premium",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                "Normal rooms open 10 mics free. Subscribe to Room Premium to unlock 15 & 25 mic seats!",
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 16),
              ...RoomLevelRules.roomPremiumPlans.map((plan) {
                final String pKey = plan["key"].toString();
                final int dCost = (plan["diamonds"] as num).toInt();
                return Card(
                  color: const Color(0xFF211C3B),
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    title: Text(plan["label"].toString(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text(plan["sub"].toString(), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    trailing: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFD700), foregroundColor: Colors.black),
                      onPressed: () async {
                        try {
                          final res = await http.post(
                            Uri.parse("${Constant.BASE_URL}roomPremium/subscribe"),
                            headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
                            body: jsonEncode({
                              "userId": userID,
                              "liveStreamingId": widget.mongoID,
                              "planKey": pKey,
                            }),
                          );
                          final data = jsonDecode(res.body);
                          if (data["status"] == true) {
                            setState(() {
                              _hasRoomPremium = true;
                              _maxAllowedMics = RoomLevelRules.maxMicsForLevel(_level, vipLevel: _hostVipLevel, hasRoomPremium: true);
                            });
                            if (data["diamond"] != null) userDiamond.value = (data["diamond"] as num).toInt();
                            Fluttertoast.showToast(msg: data["message"] ?? "Room Premium activated!", backgroundColor: Colors.green);
                            Get.back();
                          } else {
                            Fluttertoast.showToast(msg: data["message"] ?? "Subscription failed", backgroundColor: Colors.redAccent);
                          }
                        } catch (e) {
                          Fluttertoast.showToast(msg: "Error: $e");
                        }
                      },
                      child: Text("$dCost 💎", style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showMicCountSelector() {
    if (!isHostOrAdmin) {
      Fluttertoast.showToast(msg: "Only the room host or admin can customize seat count");
      return;
    }
    final int maxUnlockedMics = (isGlobalAppAdmin || _isPermanentAdminRoom)
        ? RoomLevelRules.maxSeatsCap
        : RoomLevelRules.maxMicsForLevel(
            _level,
            vipLevel: _hostVipLevel,
            hasRoomPremium: _hasRoomPremium,
          );
    final List<int> seatOptions = [2, 4, 6, 8, 10, 15, 20, 25, 30];
    Get.bottomSheet(
      Container(
        height: 460,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Select Number of Seats (Unlocked: $maxUnlockedMics)",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 4),
              const Text(
                "Normal: 10 seats • 15 & 25 seats: Room Premium (50💎/day, 300💎/wk, 700💎/mo) or VIP!",
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: seatOptions.length,
                  itemBuilder: (context, index) {
                    final int mics = seatOptions[index];
                    final bool isUnlocked = mics <= maxUnlockedMics;
                    final bool isSelected = micCount == mics;
                    final String tierTag = mics <= 10
                        ? "Free"
                        : (mics <= 25 ? "Premium / VIP" : "VIP 10+");
                    return ListTile(
                      title: Row(
                        children: [
                          Text(
                            "$mics Seats",
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: !isUnlocked
                                  ? Colors.black38
                                  : (isSelected ? const Color(0xFF7B3AF5) : Colors.black87),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: isUnlocked ? Colors.green.shade50 : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              tierTag,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isUnlocked ? Colors.green.shade700 : Colors.deepOrange,
                              ),
                            ),
                          ),
                        ],
                      ),
                      trailing: !isUnlocked
                          ? const Icon(Icons.lock_outline, color: Colors.orange, size: 20)
                          : (isSelected ? const Icon(Icons.check_circle, color: Color(0xFF7B3AF5)) : null),
                      onTap: () {
                        if (!isUnlocked) {
                          Get.back();
                          _showRoomPremiumPlansSheet();
                          return;
                        }
                        setState(() => micCount = mics);
                        widget.onMicCountChanged(mics);
                        Get.back();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showThemeSelector() {
    if (!isHostOrAdmin) {
      Fluttertoast.showToast(msg: "Only the room host or admin can change room themes");
      return;
    }
    final int limit = (isGlobalAppAdmin || _isPermanentAdminRoom)
        ? -1
        : RoomLevelRules.roomThemeLimitForVip(_hostVipLevel, _level);
    final dynamicSkins = RemoteAssetService.instance.getSkins();
    final List<String> allSkinOptions = {
      ...availableThemes,
      ...dynamicSkins.map((s) => (s["name"] ?? "").toString()).where((n) => n.isNotEmpty),
    }.toList();
    final String quotaLabel = limit == 0
        ? "VIP Only for custom pictures"
        : (limit < 0 ? "Unlimited Theme Pictures (VIP 10+)" : "${_roomSkinsGallery.length}/$limit Custom Pictures (+10 per Room LV)");
    Get.bottomSheet(
      Container(
        height: 430,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Select Room Theme", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                  TextButton.icon(
                    onPressed: () async {
                      if (limit == 0) {
                        Fluttertoast.showToast(msg: "Custom room theme pictures are VIP-only! (VIP 1+: 10+, VIP 10+: Unlimited)");
                        return;
                      }
                      final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85);
                      if (picked == null) return;
                      final req = http.MultipartRequest('POST', Uri.parse("${Constant.BASE_URL}liveUser/uploadSkin"));
                      req.headers.addAll({"key": Constant.SECRET_KEY});
                      req.fields["userId"] = userID;
                      req.files.add(await http.MultipartFile.fromPath('skinImage', picked.path));
                      final stream = await req.send();
                      final r = await http.Response.fromStream(stream);
                      final d = jsonDecode(r.body);
                      if (d["status"] == true && d["skinUrl"] != null) {
                        final url = Constant.resolveImage(d["skinUrl"].toString());
                        setState(() {
                          _roomSkinsGallery.add(url);
                          currentTheme = url;
                        });
                        widget.onThemeChanged?.call(url);
                        Fluttertoast.showToast(msg: "Custom theme added!", backgroundColor: Colors.green);
                        Get.back();
                      } else {
                        Fluttertoast.showToast(msg: d["message"] ?? "Theme upload limit reached", backgroundColor: Colors.deepOrange);
                      }
                    },
                    icon: const Icon(Icons.add_photo_alternate, size: 18),
                    label: const Text("+ Add Picture"),
                  ),
                ],
              ),
              Text(quotaLabel, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  children: [
                    ...allSkinOptions.map((theme) => ListTile(
                          title: Text(theme, style: TextStyle(fontWeight: currentTheme == theme ? FontWeight.bold : FontWeight.normal, color: Colors.black87)),
                          trailing: currentTheme == theme ? const Icon(Icons.check, color: Color(0xFF7B3AF5)) : null,
                          onTap: () {
                            setState(() => currentTheme = theme);
                            widget.onThemeChanged?.call(theme);
                            Get.back();
                          },
                        )),
                    ..._roomSkinsGallery.asMap().entries.map((entry) {
                      final url = Constant.resolveImage(entry.value);
                      return ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(url, width: 38, height: 38, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image)),
                        ),
                        title: Text("Custom Theme #${entry.key + 1}", style: const TextStyle(color: Colors.black87)),
                        trailing: currentTheme == url ? const Icon(Icons.check, color: Color(0xFF7B3AF5)) : null,
                        onTap: () {
                          setState(() => currentTheme = url);
                          widget.onThemeChanged?.call(url);
                          Get.back();
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Blocked List matching Image 5 (Only Room Owner can restore kicked users)
class _BlockedUsersSheet extends StatefulWidget {
  final String hostId;
  final String liveStreamingId;
  final bool isHostOwner;
  final List<dynamic>? viewers;

  const _BlockedUsersSheet({
    Key? key,
    required this.hostId,
    required this.liveStreamingId,
    this.isHostOwner = false,
    this.viewers,
  }) : super(key: key);

  @override
  State<_BlockedUsersSheet> createState() => _BlockedUsersSheetState();
}

class _BlockedUsersSheetState extends State<_BlockedUsersSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _allBlockedUsers = [];
  List<dynamic> _filteredBlockedUsers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBlockedUsers();
  }

  Future<void> _fetchBlockedUsers() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}block?userId=${widget.hostId}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["block"] is List) {
          if (mounted) {
            setState(() {
              _allBlockedUsers = data["block"];
              _filterList(_searchController.text);
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching blocked users: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _filterList(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filteredBlockedUsers = List.from(_allBlockedUsers);
      });
    } else {
      final q = query.toLowerCase().trim();
      setState(() {
        _filteredBlockedUsers = _allBlockedUsers.where((u) {
          final name = (u["name"] ?? "").toString().toLowerCase();
          final uniqueId = (u["uniqueId"] ?? u["to"] ?? u["_id"] ?? "").toString().toLowerCase();
          return name.contains(q) || uniqueId.contains(q);
        }).toList();
      });
    }
  }

  Future<void> _unblockUser(String targetUserId, String name) async {
    if (!widget.isHostOwner) {
      Fluttertoast.showToast(msg: "Only the Room Owner can remove a kicked user!", backgroundColor: Colors.redAccent);
      return;
    }
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/removeKickedUser"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "liveStreamingId": widget.liveStreamingId,
          "actorId": userID,
          "targetUserId": targetUserId,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: "$name has been restored by Room Owner",
            backgroundColor: Colors.green,
          );
          try {
            socket.emit("unblockUserFromRoom", {
              "liveStreamingId": widget.liveStreamingId,
              "actorId": userID,
              "userId": targetUserId,
            });
          } catch (_) {}
          _fetchBlockedUsers();
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Only Room Owner can restore!", backgroundColor: Colors.deepOrange);
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to restore user: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            // Top Bar: < Blocked list (Image 5)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, color: Colors.black87, size: 30),
                    onPressed: () => Get.back(),
                  ),
                  const Expanded(
                    child: Text(
                      "Blocked list",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // balance back button
                ],
              ),
            ),
            
            // Search Input: Search by user ID (Image 5)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _filterList,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, color: Colors.black38, size: 20),
                    hintText: "Search by user ID",
                    hintStyle: TextStyle(color: Colors.black38, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            
            // Blocked Users List (Image 5)
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF7B3AF5)))
                  : _filteredBlockedUsers.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.block, size: 55, color: Colors.grey.shade300),
                              const SizedBox(height: 10),
                              const Text(
                                "No blocked users",
                                style: TextStyle(color: Colors.black45, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          itemCount: _filteredBlockedUsers.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final item = _filteredBlockedUsers[index];
                            final targetId = (item["to"] ?? item["_id"] ?? "").toString();
                            final name = (item["name"] ?? "User").toString();
                            final uniqueId = (item["uniqueId"] ?? targetId).toString();
                            final imgUrl = (item["profileImage"] ?? "").toString();
                            final age = (item["age"] ?? 22).toString();
                            final gender = (item["gender"] ?? "male").toString().toLowerCase();
                            final bool isMale = gender != "female";

                            return Row(
                              children: [
                                CircleAvatar(
                                  radius: 24,
                                  backgroundColor: Colors.grey.shade200,
                                  backgroundImage: imgUrl.isNotEmpty
                                      ? NetworkImage(Constant.resolveImage(imgUrl))
                                      : null,
                                  child: imgUrl.isEmpty ? const Icon(Icons.person, color: Colors.grey) : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              name,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 15,
                                                color: Colors.black87,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: isMale ? const Color(0xFF29B6F6) : const Color(0xFFEC407A),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(isMale ? Icons.male : Icons.female, color: Colors.white, size: 12),
                                                const SizedBox(width: 2),
                                                Text(
                                                  age,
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
                                      const SizedBox(height: 4),
                                      Text(
                                        "ID:$uniqueId",
                                        style: const TextStyle(color: Colors.black45, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                // Only Room Owner can remove a kicked/blocked user
                                if (widget.isHostOwner)
                                  ElevatedButton(
                                    onPressed: () => _unblockUser(targetId, name),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFF7B3AF5),
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    child: const Text(
                                      "Restore",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteAvailableUsersView extends StatefulWidget {
  final String liveRoomId;
  final String hostName;

  const _InviteAvailableUsersView({
    Key? key,
    required this.liveRoomId,
    required this.hostName,
  }) : super(key: key);

  @override
  State<_InviteAvailableUsersView> createState() => _InviteAvailableUsersViewState();
}

class _InviteAvailableUsersViewState extends State<_InviteAvailableUsersView> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _users = [];
  bool _isLoading = false;
  final Set<String> _invitedUserIds = {};

  @override
  void initState() {
    super.initState();
    _fetchUsers("");
  }

  Future<void> _fetchUsers(String query) async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final url = "${Constant.BASE_URL}user/globalSearch?query=${Uri.encodeComponent(query)}";
      final response = await http.get(
        Uri.parse(url),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && data["user"] is List) {
          if (mounted) {
            setState(() {
              _users = (data["user"] as List)
                  .where((u) => u["_id"]?.toString() != userID)
                  .toList();
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching users: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _inviteUser(Map<String, dynamic> user) {
    final targetId = user["_id"]?.toString() ?? "";
    if (targetId.isEmpty) return;

    // Send invitation via socket
    socket.emit("inviteRoom", {
      "senderId": userID,
      "senderName": userName.isNotEmpty ? userName : "Host",
      "senderImage": userProfile.value,
      "receiverId": targetId,
      "liveStreamingId": widget.liveRoomId,
      "roomName": widget.hostName,
    });

    setState(() {
      _invitedUserIds.add(targetId);
    });

    Fluttertoast.showToast(
      msg: "Invited ${user['name'] ?? 'user'} to room!",
      backgroundColor: Colors.green,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Handle bar
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        // Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Invite to Room",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white70),
              onPressed: () => Get.back(),
            ),
          ],
        ),
        const SizedBox(height: 8),
        // Search bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF2A2A3E),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              icon: const Icon(Icons.search, color: Colors.white54),
              hintText: "Search by name or unique ID...",
              hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
              border: InputBorder.none,
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        _fetchUsers("");
                      },
                    )
                  : null,
            ),
            onChanged: (val) {
              _fetchUsers(val);
            },
          ),
        ),
        const SizedBox(height: 12),
        // Users list
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF7B3AF5)))
              : _users.isEmpty
                  ? const Center(
                      child: Text(
                        "No users found",
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => const Divider(color: Colors.white12, height: 1),
                      itemBuilder: (context, index) {
                        final u = _users[index] as Map<String, dynamic>;
                        final uId = u["_id"]?.toString() ?? "";
                        final isInvited = _invitedUserIds.contains(uId);
                        final name = u["name"]?.toString() ?? "User";
                        final uniqueId = u["uniqueId"]?.toString() ?? "";
                        final profileImg = u["profileImage"]?.toString() ?? "";
                        final isVip = u["isVIP"] == true;

                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: Colors.purple.shade900,
                                backgroundImage: profileImg.isNotEmpty
                                    ? NetworkImage(Constant.resolveImage(profileImg))
                                    : null,
                                child: profileImg.isEmpty
                                    ? const Icon(Icons.person, color: Colors.white)
                                    : null,
                              ),
                              if (isVip)
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.amber,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.star, size: 10, color: Colors.black),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (isVip) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Colors.amber, Colors.orange],
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    "VIP",
                                    style: TextStyle(
                                      color: Colors.black,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            "ID: $uniqueId",
                            style: const TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                          trailing: ElevatedButton(
                            onPressed: isInvited ? null : () => _inviteUser(u),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: isInvited
                                  ? Colors.grey.shade800
                                  : const Color(0xFF7B3AF5),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: Colors.grey.shade800,
                              disabledForegroundColor: Colors.white38,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                            ),
                            child: Text(
                              isInvited ? "Invited" : "Invite",
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }
}
