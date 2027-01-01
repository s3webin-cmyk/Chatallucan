import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Golive_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Broadcast_Screen_controller.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';

class RoomConfigBottomSheet extends StatefulWidget {
  final String userID;
  final bool isAudioMode;
  final bool isVideoMode;
  final BroadcastScreenController? broadcastScreenController;
  final bool isFromCreateRoom;

  const RoomConfigBottomSheet({
    Key? key,
    required this.userID,
    required this.isAudioMode,
    this.isVideoMode = false,
    this.broadcastScreenController,
    this.isFromCreateRoom = false,
  }) : super(key: key);

  @override
  State<RoomConfigBottomSheet> createState() => _RoomConfigBottomSheetState();
}

class _RoomConfigBottomSheetState extends State<RoomConfigBottomSheet> {
  bool _isCreating = false;
  bool _isUploadingSkin = false;
  String selectedTopic = "Friend";
  String selectedSkin = "Nature";
  late TextEditingController titleController;
  final GoLiveController goLiveController = Get.put(GoLiveController());

  final List<Map<String, dynamic>> topics = [
    {"name": "Friend", "icon": Icons.people, "color": Colors.purpleAccent},
    {"name": "Music", "icon": Icons.music_note, "color": Colors.blueAccent},
    {"name": "Chat", "icon": Icons.chat_bubble, "color": Colors.grey},
  ];

  final List<Map<String, dynamic>> skins = [
    {"name": "Nature", "image": "Images/skin_nature.jpg", "locked": false, "unlockText": "", "isCustom": false},
    {"name": "Party", "image": "Images/skin_party.jpg", "locked": false, "unlockText": "", "isCustom": false},
    {"name": "Beach", "image": "Images/skin_beach.jpg", "locked": false, "unlockText": "", "isCustom": false},
    {"name": "Jungle", "image": "Images/skin_jungle.jpg", "locked": false, "unlockText": "", "isCustom": false},
    {"name": "DJ", "image": "Images/skin_dj.jpg", "locked": false, "unlockText": "", "isCustom": false},
  ];

  @override
  void initState() {
    super.initState();
    final remoteSkins = RemoteAssetService.instance.getSkins();
    if (remoteSkins.isNotEmpty) {
      skins
        ..clear()
        ..addAll(remoteSkins.map((s) => {
              "name": s["name"] ?? "Nature",
              "image": s["image"] ?? "Images/skin_nature.jpg",
              "locked": false,
              "unlockText": "",
              "isCustom": false,
            }));
    }
    final savedName = (getstorage.read("RoomName") ?? "").toString().trim();
    titleController = TextEditingController(
      text: savedName.isNotEmpty ? savedName : "hey!come and lets chat",
    );
    _loadSavedRoomTitleIfNeeded(savedName);
    _loadCustomSkins();
  }

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  @override
  void dispose() {
    titleController.dispose();
    super.dispose();
  }

  void _loadSavedRoomTitleIfNeeded(String localSavedName) async {
    if (localSavedName.isNotEmpty &&
        localSavedName.toLowerCase() != "hey!come and lets chat") {
      return;
    }
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}${Constant.userProfileUrl}?userId=${widget.userID}"),
        headers: _authHeaders(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final remoteName = (data["userProfile"]?["roomName"] ?? "").toString().trim();
        if (remoteName.isNotEmpty &&
            remoteName.toLowerCase() != "hey!come and lets chat" &&
            mounted) {
          getstorage.write("RoomName", remoteName);
          if (titleController.text.trim().isEmpty ||
              titleController.text.trim().toLowerCase() == "hey!come and lets chat") {
            setState(() {
              titleController.text = remoteName;
            });
          }
        }
      }
    } catch (_) {}
  }

  void _loadCustomSkins() {
    try {
      List<dynamic>? saved = getstorage.read<List<dynamic>>("saved_custom_skins");
      if (saved != null && saved.isNotEmpty) {
        int count = 1;
        for (var item in saved) {
          String s = item.toString();
          if (s.isNotEmpty && !skins.any((element) => element["name"] == s)) {
            skins.add({
              "name": s,
              "displayName": "Custom $count",
              "image": s,
              "locked": false,
              "unlockText": "",
              "isCustom": true,
            });
            count++;
          }
        }
      }
    } catch (e) {
      log("Error loading custom skins: $e");
    }
  }

  Future<void> _pickAndUploadSkin() async {
    if (_isUploadingSkin) return;
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
      if (pickedFile == null) return;

      setState(() => _isUploadingSkin = true);
      String skinPathOrUrl = pickedFile.path;

      try {
        var uri = Uri.parse("${Constant.BASE_URL}liveUser/uploadSkin");
        var request = http.MultipartRequest("POST", uri);
        request.headers.addAll(_authHeaders());
        final effectiveUserId = widget.userID.trim().isNotEmpty ? widget.userID.trim() : userID.trim();
        if (effectiveUserId.isNotEmpty) {
          request.fields["userId"] = effectiveUserId;
        }
        request.files.add(await http.MultipartFile.fromPath("skinImage", pickedFile.path));
        var streamedResponse = await request.send().timeout(const Duration(seconds: 15));
        var response = await http.Response.fromStream(streamedResponse);
        if (response.statusCode == 200) {
          var data = jsonDecode(response.body);
          if (data["status"] == true && data["skinUrl"] != null) {
            skinPathOrUrl = data["skinUrl"].toString();
          }
        }
      } catch (e) {
        log("Server skin upload error (using local path as fallback): $e");
      }

      // Save into GetStorage for future use
      List<dynamic> saved = getstorage.read<List<dynamic>>("saved_custom_skins") ?? [];
      List<String> list = saved.map((e) => e.toString()).toList();
      if (!list.contains(skinPathOrUrl)) {
        list.add(skinPathOrUrl);
        getstorage.write("saved_custom_skins", list);
      }

      setState(() {
        int customCount = skins.where((s) => s["isCustom"] == true).length + 1;
        skins.add({
          "name": skinPathOrUrl,
          "displayName": "Custom $customCount",
          "image": skinPathOrUrl,
          "locked": false,
          "unlockText": "",
          "isCustom": true,
        });
        selectedSkin = skinPathOrUrl;
        _isUploadingSkin = false;
      });

      Fluttertoast.showToast(msg: "Custom room skin uploaded and saved!");
    } catch (e) {
      setState(() => _isUploadingSkin = false);
      Fluttertoast.showToast(msg: "Failed to upload image: $e");
    }
  }

  void _confirmDeleteSkin(Map<String, dynamic> skin) {
    Get.defaultDialog(
      title: "Delete Skin",
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
      middleText: "Are you sure you want to delete this custom room skin?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () async {
        Get.back();
        await _deleteCustomSkin(skin);
      },
    );
  }

  Future<void> _deleteCustomSkin(Map<String, dynamic> skin) async {
    try {
      String skinPath = skin["name"].toString();
      List<dynamic> saved = getstorage.read<List<dynamic>>("saved_custom_skins") ?? [];
      List<String> list = saved.map((e) => e.toString()).toList();
      list.removeWhere((item) => item == skinPath);
      getstorage.write("saved_custom_skins", list);

      if (skinPath.contains("storage/") || skinPath.startsWith("http")) {
        try {
          final effectiveUserId = widget.userID.trim().isNotEmpty ? widget.userID.trim() : userID.trim();
          http.post(
            Uri.parse("${Constant.BASE_URL}liveUser/deleteSkin"),
            headers: _authHeaders(json: true),
            body: jsonEncode({
              "skinUrl": skinPath,
              if (effectiveUserId.isNotEmpty) "userId": effectiveUserId,
            }),
          );
        } catch (_) {}
      }

      setState(() {
        skins.removeWhere((s) => s["name"] == skinPath);
        if (selectedSkin == skinPath) {
          selectedSkin = "Nature";
        }
      });
      Fluttertoast.showToast(msg: "Custom room skin deleted successfully!");
    } catch (e) {
      Fluttertoast.showToast(msg: "Error deleting skin: $e");
    }
  }

  ImageProvider _resolveSkinImage(Map<String, dynamic> skin) {
    if (skin["isCustom"] == true) {
      String img = skin["image"].toString();
      if (img.startsWith("http://") || img.startsWith("https://")) {
        return CachedNetworkImageProvider(Constant.resolveImage(img));
      } else if (img.startsWith("/") || img.startsWith("file://")) {
        return FileImage(File(img.replaceFirst("file://", "")));
      } else {
        return CachedNetworkImageProvider(Constant.resolveImage(img));
      }
    }
    return RemoteAssetService.instance.resolveImageProvider(skin["image"] as String);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.9,
        padding: EdgeInsets.only(top: 20, left: 20, right: 20, bottom: MediaQuery.of(context).padding.bottom + 20),
        decoration: const BoxDecoration(
          color: Color(0xFFF3E5F5), // Light purple background
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Choose chat topic",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const Icon(Icons.mic, color: Colors.purple, size: 28),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: topics.map((topic) {
              bool isSelected = selectedTopic == topic["name"];
              return GestureDetector(
                onTap: () => setState(() => selectedTopic = topic["name"]),
                child: Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? topic["color"] : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      if (isSelected) BoxShadow(color: topic["color"].withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(topic["icon"], color: isSelected ? Colors.white : topic["color"], size: 18),
                      const SizedBox(width: 6),
                      Text(
                        topic["name"],
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 25),
          const Text(
            "Choose room skin",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 15),
          SizedBox(
            height: 125,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: skins.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Container(
                    width: 100,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _pickAndUploadSkin,
                            borderRadius: BorderRadius.circular(15),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(15),
                                border: Border.all(color: Colors.purple.withOpacity(0.5), width: 2),
                              ),
                              child: _isUploadingSkin
                                  ? const Center(child: CircularProgressIndicator(color: Colors.purple))
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.add_photo_alternate_rounded, color: Colors.purple, size: 28),
                                        SizedBox(height: 6),
                                        Text("Upload", style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold, fontSize: 12)),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text("Custom", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  );
                }
                var skin = skins[index - 1];
                bool isSelected = selectedSkin == skin["name"];
                return GestureDetector(
                  onTap: () {
                    if (skin["locked"] == true) {
                      Fluttertoast.showToast(msg: (skin["unlockText"] ?? "Skin is locked") as String);
                      return;
                    }
                    setState(() => selectedSkin = skin["name"] as String);
                  },
                  child: Container(
                    width: 95,
                    margin: const EdgeInsets.only(right: 12),
                    child: Column(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: isSelected ? Colors.purpleAccent : Colors.transparent,
                                    width: 3,
                                  ),
                                  image: DecorationImage(
                                    image: _resolveSkinImage(skin),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                const Positioned(
                                  bottom: 6,
                                  right: 6,
                                  child: CircleAvatar(
                                    radius: 10,
                                    backgroundColor: Colors.purpleAccent,
                                    child: Icon(Icons.check, color: Colors.white, size: 14),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          skin["displayName"] ?? skin["name"],
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: titleController,
                    style: const TextStyle(color: Colors.black87, fontSize: 14, fontWeight: FontWeight.w500),
                    cursorColor: Colors.purple,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: "Enter room announcement or title...",
                      hintStyle: TextStyle(color: Colors.black38),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.purpleAccent.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Text("Random", style: TextStyle(color: Colors.white, fontSize: 12)),
                )
              ],
            ),
          ),
                const SizedBox(height: 20),

                const SizedBox(height: 30),
                GestureDetector(
                  onTap: () async {
                    if (_isCreating) return;

                    setState(() => _isCreating = true);

                    final chosenTitle = titleController.text.trim();
                    if (chosenTitle.isNotEmpty &&
                        chosenTitle.toLowerCase() != "hey!come and lets chat") {
                      getstorage.write("RoomName", chosenTitle);
                    }
                    getstorage.write("RoomTopic", selectedTopic);

                    // Close the bottom sheet FIRST so it's fully removed from the
                    // navigation stack before Get.to() pushes the room screen.
                    Navigator.of(context).pop();

                    WidgetsBinding.instance.addPostFrameCallback((_) async {
                      await goLiveController.userGoLive(
                        userId: widget.userID,
                        isMultiLive: widget.isAudioMode ? false : true,
                        isAudioLive: widget.isAudioMode,
                        isVideoRoom: widget.isVideoMode,
                        coverImage: widget.broadcastScreenController?.proImage,
                        skin: selectedSkin,
                        roomTitle: chosenTitle,
                        adminId: widget.userID,
                        adminName: userName.isNotEmpty ? userName : "Host",
                        adminImage: userProfile.value,
                      );
                    });
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF7B3AF5).withOpacity(0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: _isCreating
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              "Create my room",
                              style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}