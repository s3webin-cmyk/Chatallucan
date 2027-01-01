import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

import '../../../data/APP_variables/AppVariable.dart';
import '../../../data/AppImages.dart';
import '../../../API_Services/app_url.dart';
import '../controllers/EditPofileController.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class EditeProfile extends StatefulWidget {
  const EditeProfile({Key? key}) : super(key: key);

  @override
  State<EditeProfile> createState() => _EditeProfileState();
}

class _EditeProfileState extends State<EditeProfile> {
  EditProfileController editProfileController = Get.put(EditProfileController());
  TextEditingController userNameController = TextEditingController(text: userName);
  TextEditingController idNameController = TextEditingController(text: (getstorage.read("UserIdName") ?? userUniqueId).toString());
  TextEditingController aboutController = TextEditingController(text: userBio);
  String gender = userGender;
  File? _profileVideoFile;

  /// Date Picker
  String birth = userDOB;
  int selectedGender = 0;
  final f = DateFormat('dd-MM-yyyy');

  void _openDatePicker(BuildContext context) {
    DateTime now = DateTime.now();
    DateTime maxLegalDate = DateTime(now.year - 13, now.month, now.day);
    DateTime minDate = DateTime(1920, 1, 1);
    DateTime tempDate = DateTime(now.year - 20, now.month, now.day);

    try {
      if (birth.contains("/")) {
        List<String> parts = birth.split("/");
        if (parts.length == 3) {
          int d = int.parse(parts[0]);
          int m = int.parse(parts[1]);
          int y = int.parse(parts[2]);
          DateTime parsed = DateTime(y, m, d);
          if (!parsed.isAfter(maxLegalDate) && !parsed.isBefore(minDate)) {
            tempDate = parsed;
          }
        }
      }
    } catch (_) {}

    Get.bottomSheet(
      Container(
        height: 340,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Select Date of Birth",
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey.shade200,
                    ),
                    child: const Icon(Icons.close, color: Colors.black54, size: 18),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: CupertinoTheme(
                data: const CupertinoThemeData(
                  textTheme: CupertinoTextThemeData(
                    dateTimePickerTextStyle: TextStyle(
                      color: Colors.black87,
                      fontSize: 18,
                    ),
                  ),
                ),
                child: CupertinoDatePicker(
                  mode: CupertinoDatePickerMode.date,
                  initialDateTime: tempDate,
                  minimumDate: minDate,
                  maximumDate: maxLegalDate,
                  onDateTimeChanged: (DateTime newDate) {
                    tempDate = newDate;
                  },
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  setState(() {
                    String d = tempDate.day.toString().padLeft(2, '0');
                    String m = tempDate.month.toString().padLeft(2, '0');
                    String y = tempDate.year.toString();
                    birth = "$d/$m/$y";
                  });
                  Get.back();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF2D55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 0,
                ),
                child: const Text(
                  "Confirm Date",
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  /// Image Picker
  File? proImage;

  String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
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

  Future cameraImage() async {
    try {
      final imagepike = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1080,
        maxHeight: 1080,
      );
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      if (mounted) {
        setState(() {
          proImage = imageTeam;
          userUpdateImage = proImage;
        });
      }
    } on PlatformException catch (e) {
      log("cameraImage error: $e");
    }
  }

  Future pickImage() async {
    try {
      // Omit imageQuality/maxWidth/maxHeight so Android gallery does NOT flatten animated GIFs to static JPEG
      final imagepike = await ImagePicker().pickImage(
        source: ImageSource.gallery,
      );
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      if (mounted) {
        setState(() {
          proImage = imageTeam;
          userUpdateImage = proImage;
        });
      }
    } on PlatformException catch (e) {
      log("pickImage error: $e");
    }
  }

  Future pickAnimatedGifProfile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['gif', 'webp', 'png', 'jpg', 'jpeg'],
      );
      if (result == null || result.files.isEmpty || result.files.first.path == null) return;
      final imageTeam = File(result.files.first.path!);
      if (mounted) {
        setState(() {
          proImage = imageTeam;
          userUpdateImage = proImage;
        });
        Fluttertoast.showToast(
          msg: "Profile DP selected! Tap ✓ to save.",
          backgroundColor: Colors.green,
          textColor: Colors.white,
        );
      }
    } catch (e) {
      log("pickAnimatedGifProfile error: $e");
    }
  }

  Future pickProfileVideo() async {
    if (userVipLevel.value < 10) {
      Fluttertoast.showToast(
        msg: "Profile video avatar unlocks at VIP 10 (VIP 10: 10x, VIP 11-15: 20-60x, VIP 16: Unlimited)!",
        backgroundColor: Colors.deepOrange,
        textColor: Colors.white,
      );
      return;
    }
    try {
      final picked = await ImagePicker().pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 20));
      if (picked == null) return;
      if (mounted) {
        setState(() => _profileVideoFile = File(picked.path));
        Fluttertoast.showToast(msg: "Profile video selected! Tap ✓ to save.", backgroundColor: Colors.green);
      }
    } catch (e) {
      log("pickProfileVideo error: $e");
    }
  }

  Future<void> _vip16DeleteOrRecover(String action) async {
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}user/deleteOrRecoverId"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({"userId": userID, "action": action}),
      );
      final data = jsonDecode(res.body);
      Fluttertoast.showToast(
        msg: data["message"] ?? "Action completed",
        backgroundColor: data["status"] == true ? Colors.green : Colors.redAccent,
      );
    } catch (e) {
      Fluttertoast.showToast(msg: "Error: $e");
    }
  }

  late ScrollController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ScrollController();
    userNameController.text = userName;
    aboutController.text = userBio;
    gender = (userGender.isNotEmpty && userGender != "Set") ? userGender : "Female";
    selectedGender = gender.toLowerCase() == "male" ? 2 : 1;
    birth = (userDOB.isNotEmpty && userDOB != "Set your Birthday") ? userDOB : "01/01/2000";
    if (birth.contains("/")) {
      try {
        List<String> parts = birth.split("/");
        if (parts.length == 3) {
          int d = int.parse(parts[0]);
          int m = int.parse(parts[1]);
          int y = int.parse(parts[2]);
          if (DateTime(y, m, d).isAfter(DateTime.now())) {
            birth = "01/01/2000";
          }
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black87, size: 22),
            onPressed: () => Get.back(),
          ),
          title: const Text(
            "Edit Profile",
            style: TextStyle(fontFamily: 'abold', fontSize: 20, color: Colors.black87),
          ),
          centerTitle: false,
          actions: [
            IconButton(
              onPressed: () {
                if (userNameController.text.trim().isEmpty) {
                  Fluttertoast.showToast(msg: "Please enter your name");
                  return;
                }
                editProfileController.updateUser(
                  userNameController.text.trim(),
                  aboutController.text.trim(),
                  gender,
                  birth,
                  idName: idNameController.text.trim(),
                  profileVideoFile: _profileVideoFile,
                );
              },
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Color(0xFFFF2D55),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, size: 18, color: Colors.white),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SingleChildScrollView(
          controller: _controller,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar
              Center(
                child: GestureDetector(
                  onTap: () {
                    Get.bottomSheet(barrierColor: Colors.black38, picture());
                  },
                  child: Stack(
                    children: [
                      Obx(() {
                        final liveProfileVal = userProfile.value;
                        final imageFile = userUpdateImage ?? proImage;
                        if (imageFile != null) {
                          return Container(
                            height: 100,
                            width: 100,
                            clipBehavior: Clip.hardEdge,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey.shade200, width: 2),
                            ),
                            child: Image.file(imageFile, fit: BoxFit.cover, gaplessPlayback: true),
                          );
                        }

                        final currentUrl = _resolveImageStatic(liveProfileVal);
                        return Container(
                          height: 100,
                          width: 100,
                          clipBehavior: Clip.hardEdge,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.grey.shade200, width: 2),
                          ),
                          child: currentUrl.isNotEmpty
                              ? AppAnimatedAwareNetworkImage(
                                  imageUrl: currentUrl,
                                  fit: BoxFit.cover,
                                  placeholder: AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                  errorWidget: AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                )
                              : AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                        );
                      }),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          height: 32,
                          width: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFFFF2D55),
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(Icons.camera_alt, color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Profile Name Field (Distinct from ID Name)
              const Text(
                "Profile Name",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              TextFormField(
                cursorColor: const Color(0xFFFF2D55),
                controller: userNameController,
                style: const TextStyle(
                  fontFamily: "abold",
                  color: Colors.black87,
                  fontSize: 18,
                ),
                maxLength: 30,
                decoration: InputDecoration(
                  hintText: userName,
                  hintStyle: TextStyle(
                    fontFamily: "amidum",
                    color: Colors.grey.shade400,
                    fontSize: 18,
                  ),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF2D55), width: 1.5)),
                ),
              ),
              const SizedBox(height: 16),

              // Separate ID Name Field
              const Text(
                "ID Name (Displayed on Room & Search Card)",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              TextFormField(
                cursorColor: const Color(0xFFFF2D55),
                controller: idNameController,
                style: const TextStyle(
                  fontFamily: "abold",
                  color: Colors.black87,
                  fontSize: 16,
                ),
                maxLength: 24,
                decoration: InputDecoration(
                  hintText: "Unique ID / Handle Name",
                  hintStyle: TextStyle(
                    fontFamily: "amidum",
                    color: Colors.grey.shade400,
                    fontSize: 15,
                  ),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF2D55), width: 1.5)),
                ),
              ),
              const SizedBox(height: 16),

              // About Me Field
              const Text(
                "About Me",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 4),
              TextFormField(
                cursorColor: const Color(0xFFFF2D55),
                controller: aboutController,
                minLines: 1,
                maxLines: 4,
                maxLength: 200,
                style: const TextStyle(
                  fontFamily: "amidum",
                  color: Colors.black87,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  hintText: userBio.isNotEmpty ? userBio : "Add a short bio...",
                  hintStyle: TextStyle(
                    fontFamily: "amidum",
                    color: Colors.grey.shade400,
                    fontSize: 16,
                  ),
                  enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.grey.shade300)),
                  focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFFF2D55), width: 1.5)),
                ),
              ),
              const SizedBox(height: 24),

              // Gender Field
              const Text(
                "Gender",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Get.bottomSheet(barrierColor: Colors.black38, gendersheet()),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        gender,
                        style: const TextStyle(
                          fontFamily: "abold",
                          color: Colors.black87,
                          fontSize: 17,
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.black38),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Date of Birth Field
              const Text(
                "Date of Birth",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => _openDatePicker(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: Colors.grey.shade300)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        birth,
                        style: const TextStyle(
                          fontFamily: "abold",
                          color: Colors.black87,
                          fontSize: 17,
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.black38),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Profile Video Avatar & VIP Media Limits
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Video Profile Avatar (VIP 10+)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                        Obx(() => Text(
                              userVipLevel.value >= 16
                                  ? "VIP 16: Unlimited"
                                  : (userVipLevel.value >= 10 ? "VIP ${userVipLevel.value} Unlocked" : "Locked (VIP 10)"),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: userVipLevel.value >= 10 ? Colors.green.shade700 : Colors.deepOrange,
                              ),
                            )),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: pickProfileVideo,
                      icon: const Icon(Icons.videocam_rounded, size: 18),
                      label: Text(_profileVideoFile != null ? "Video Ready ✓" : "Upload Video Avatar"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurple,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),

              Obx(() {
                if (userVipLevel.value < 16) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.shade300),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "VIP 16 ID Delete & Recover (Up to 3 Times)",
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _vip16DeleteOrRecover("delete"),
                                style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                                child: const Text("Delete ID"),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () => _vip16DeleteOrRecover("recover"),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                                child: const Text("Recover ID"),
                              ),
                            ),
                          ],
                        ),
                      ],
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

  Widget picture() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(topRight: Radius.circular(24), topLeft: Radius.circular(24)),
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
          const SizedBox(height: 18),
          const Text(
            "Change Profile Photo",
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 18),
          ListTile(
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: Colors.purple.shade50, shape: BoxShape.circle),
              child: const Icon(Icons.camera_alt_rounded, color: Colors.purple),
            ),
            title: const Text("Take a photo", style: TextStyle(fontWeight: FontWeight.w600, color: Colors.black87)),
            onTap: () {
              Get.back();
              cameraImage();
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
              Get.back();
              pickImage();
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
              Get.back();
              pickAnimatedGifProfile();
            },
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget gendersheet() {
    return StatefulBuilder(
      builder: (context, setState1) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topRight: Radius.circular(24),
              topLeft: Radius.circular(24),
            ),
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
              const SizedBox(height: 18),
              const Text(
                "Select Gender",
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                title: const Text("Female", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                trailing: selectedGender == 1 ? const Icon(Icons.check_circle_rounded, color: Color(0xFFFF2D55)) : const Icon(Icons.radio_button_unchecked, color: Colors.black26),
                onTap: () => setState1(() => selectedGender = 1),
              ),
              ListTile(
                title: const Text("Male", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87)),
                trailing: selectedGender == 2 ? const Icon(Icons.check_circle_rounded, color: Color(0xFFFF2D55)) : const Icon(Icons.radio_button_unchecked, color: Colors.black26),
                onTap: () => setState1(() => selectedGender = 2),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      if (selectedGender == 1) {
                        gender = 'Female';
                      } else if (selectedGender == 2) {
                        gender = 'Male';
                      }
                    });
                    Get.back();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF2D55),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    elevation: 0,
                  ),
                  child: const Text("Save Gender", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }
}
