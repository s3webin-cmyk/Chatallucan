import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/Coins/views/MyWalletView.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:fluttertoast/fluttertoast.dart';

class RoomSkinBottomSheet extends StatefulWidget {
  final String mongoID;
  const RoomSkinBottomSheet({Key? key, required this.mongoID}) : super(key: key);

  @override
  State<RoomSkinBottomSheet> createState() => _RoomSkinBottomSheetState();
}

class _RoomSkinBottomSheetState extends State<RoomSkinBottomSheet> {
  String selectedSkin = "Nature";
  bool _isUploadingSkin = false;

  final List<Map<String, dynamic>> skins = [
    {"name": "Nature", "image": "Images/skin_nature.jpg", "locked": false, "isCustom": false},
    {"name": "Party", "image": "Images/skin_party.jpg", "locked": false, "isCustom": false},
    {"name": "Beach", "image": "Images/skin_beach.jpg", "locked": false, "isCustom": false},
    {"name": "Jungle", "image": "Images/skin_jungle.jpg", "locked": false, "isCustom": false},
    {"name": "DJ", "image": "Images/skin_dj.jpg", "locked": false, "isCustom": false},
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
              "isCustom": false,
            }));
    }
    _loadCustomSkins();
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
        request.headers.addAll({"key": Constant.SECRET_KEY});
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
        log("Server skin upload error: $e");
      }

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
          http.post(
            Uri.parse("${Constant.BASE_URL}liveUser/deleteSkin"),
            headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
            body: jsonEncode({"skinUrl": skinPath}),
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

  Future<void> _saveSkin() async {
    try {
      await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({"roomSkin": selectedSkin}),
      );
      Fluttertoast.showToast(msg: "Skin applied successfully!");
      Get.back();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to apply skin");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Color(0xFFF3E5F5),
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Choose room skin", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 15),
          SizedBox(
            height: 160,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: skins.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 15),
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
                                boxShadow: [
                                  BoxShadow(color: Colors.purple.withOpacity(0.1), blurRadius: 6, offset: const Offset(0, 3)),
                                ],
                              ),
                              child: _isUploadingSkin
                                  ? const Center(child: CircularProgressIndicator(color: Colors.purple))
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: Colors.purple.withOpacity(0.1),
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(Icons.add_photo_alternate_rounded, color: Colors.purple, size: 28),
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          "Upload",
                                          style: TextStyle(color: Colors.purple, fontWeight: FontWeight.bold, fontSize: 13),
                                        ),
                                        const Text(
                                          "Custom Skin",
                                          style: TextStyle(color: Colors.grey, fontSize: 10),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Upload",
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        )
                      ],
                    ),
                  );
                }

                var skin = skins[index - 1];
                bool isSelected = selectedSkin == skin["name"];
                return GestureDetector(
                  onTap: () {
                    if (skin["locked"] != true) {
                      setState(() => selectedSkin = skin["name"]);
                    } else {
                      Fluttertoast.showToast(msg: skin["unlockText"] ?? "Skin locked");
                    }
                  },
                  child: Container(
                    width: 110,
                    margin: const EdgeInsets.only(right: 15),
                    child: Column(
                      children: [
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(15),
                                  border: isSelected ? Border.all(color: Colors.purpleAccent, width: 3) : null,
                                  image: DecorationImage(
                                    image: _resolveSkinImage(skin),
                                    fit: BoxFit.cover,
                                    colorFilter: (skin["locked"] == true) ? ColorFilter.mode(Colors.black.withOpacity(0.5), BlendMode.darken) : null,
                                  ),
                                ),
                              ),
                              if (skin["isCustom"] == true)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: GestureDetector(
                                    onTap: () => _confirmDeleteSkin(skin),
                                    child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: BoxDecoration(
                                        color: Colors.redAccent.withOpacity(0.95),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withOpacity(0.35),
                                            blurRadius: 5,
                                            offset: const Offset(0, 2),
                                          )
                                        ],
                                      ),
                                      child: const Icon(Icons.delete_forever, size: 16, color: Colors.white),
                                    ),
                                  ),
                                ),
                              if (isSelected)
                                const Positioned(
                                  bottom: 8,
                                  right: 8,
                                  child: CircleAvatar(
                                    radius: 12,
                                    backgroundColor: Colors.purpleAccent,
                                    child: Icon(Icons.check, color: Colors.white, size: 16),
                                  ),
                                ),
                              if (skin["locked"] == true)
                                Positioned.fill(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.lock, color: Colors.amber, size: 24),
                                      const SizedBox(height: 4),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Text(
                                          skin["unlockText"],
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.visible,
                                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      )
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(skin["name"], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87))
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _saveSkin,
            child: Container(
              height: 50,
              decoration: BoxDecoration(color: const Color(0xFF7B3AF5), borderRadius: BorderRadius.circular(30)),
              child: const Center(child: Text("Apply Skin", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomThemeBottomSheet extends StatefulWidget {
  final String mongoID;
  const RoomThemeBottomSheet({Key? key, required this.mongoID}) : super(key: key);

  @override
  State<RoomThemeBottomSheet> createState() => _RoomThemeBottomSheetState();
}

class _RoomThemeBottomSheetState extends State<RoomThemeBottomSheet> {
  String selectedTheme = "Dark";

  final List<Map<String, dynamic>> themes = [
    {"name": "Dark", "color": Colors.black87},
    {"name": "Light", "color": Colors.white},
    {"name": "Purple", "color": Colors.purple},
    {"name": "Ocean", "color": Colors.blueAccent},
  ];

  Future<void> _saveTheme() async {
    try {
      await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({"roomTheme": selectedTheme}),
      );
      Fluttertoast.showToast(msg: "Theme applied successfully!");
      Get.back();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to apply theme");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Room Theme", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: themes.map((theme) {
              bool isSelected = selectedTheme == theme["name"];
              return GestureDetector(
                onTap: () => setState(() => selectedTheme = theme["name"]),
                child: Column(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: theme["color"],
                        shape: BoxShape.circle,
                        border: Border.all(color: isSelected ? Colors.purpleAccent : Colors.grey.shade300, width: isSelected ? 3 : 1),
                        boxShadow: isSelected ? [const BoxShadow(color: Colors.purpleAccent, blurRadius: 10)] : [],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(theme["name"], style: TextStyle(color: isSelected ? Colors.purpleAccent : Colors.black87, fontWeight: FontWeight.w600)),
                  ],
                ),
              );
            }).toList(),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _saveTheme,
            child: Container(
              height: 50,
              decoration: BoxDecoration(color: const Color(0xFF7B3AF5), borderRadius: BorderRadius.circular(30)),
              child: const Center(child: Text("Apply Theme", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
            ),
          ),
        ],
      ),
    );
  }
}

class RoomPremiumBottomSheet extends StatelessWidget {
  const RoomPremiumBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars, color: Colors.amber, size: 60),
          const SizedBox(height: 10),
          const Text("Room Premium", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 10),
          const Text(
            "Upgrade to Room Premium to unlock exclusive host tools, more VIP seats, and special animated chat frames for your room!",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 14),
          ),
          const SizedBox(height: 25),
          GestureDetector(
            onTap: () {
              Get.back();
              Get.to(() => const MyWalletView());
            },
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFD946EF)]),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Center(child: Text("Upgrade Now", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class EffectSettingsBottomSheet extends StatefulWidget {
  final String mongoID;
  const EffectSettingsBottomSheet({Key? key, required this.mongoID}) : super(key: key);

  @override
  State<EffectSettingsBottomSheet> createState() => _EffectSettingsBottomSheetState();
}

class _EffectSettingsBottomSheetState extends State<EffectSettingsBottomSheet> {
  bool entryAnim = true;
  bool giftAnim = true;
  bool micHalo = true;

  Future<void> _saveEffects() async {
    try {
      await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "effects": {
            "entryAnimation": entryAnim,
            "giftAnimation": giftAnim,
            "micHalo": micHalo,
          }
        }),
      );
      Fluttertoast.showToast(msg: "Effects updated!");
      Get.back();
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to update effects");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Effect Settings", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 20),
          SwitchListTile(
            title: const Text("Entry Animations", style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text("Show animations when users join", style: TextStyle(fontSize: 12)),
            value: entryAnim,
            activeColor: const Color(0xFF7B3AF5),
            onChanged: (val) => setState(() => entryAnim = val),
          ),
          SwitchListTile(
            title: const Text("Gift Animations", style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text("Play full screen gift effects", style: TextStyle(fontSize: 12)),
            value: giftAnim,
            activeColor: const Color(0xFF7B3AF5),
            onChanged: (val) => setState(() => giftAnim = val),
          ),
          SwitchListTile(
            title: const Text("Microphone Halo", style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text("Show glowing ring when speaking", style: TextStyle(fontSize: 12)),
            value: micHalo,
            activeColor: const Color(0xFF7B3AF5),
            onChanged: (val) => setState(() => micHalo = val),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _saveEffects,
            child: Container(
              height: 50,
              decoration: BoxDecoration(color: const Color(0xFF7B3AF5), borderRadius: BorderRadius.circular(30)),
              child: const Center(child: Text("Save Settings", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
