import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class CreateFamilyFormScreen extends StatefulWidget {
  const CreateFamilyFormScreen({Key? key}) : super(key: key);

  @override
  State<CreateFamilyFormScreen> createState() => _CreateFamilyFormScreenState();
}

class _CreateFamilyFormScreenState extends State<CreateFamilyFormScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _announcementController = TextEditingController();
  File? _coverImage;
  bool _isLoading = false;
  String _selectedCountry = "India";

  final List<String> _countries = [
    "India",
    "Saudi Arabia",
    "United Arab Emirates",
    "Pakistan",
    "Bangladesh",
    "United States",
    "Egypt",
    "Indonesia"
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _announcementController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
      if (pickedFile != null) {
        setState(() {
          _coverImage = File(pickedFile.path);
        });
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error selecting image");
    }
  }

  Future<void> _submitCreateFamily() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter a family name");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse("${Constant.BASE_URL}family/create");
      final request = http.MultipartRequest("POST", uri);
      request.headers["key"] = Constant.SECRET_KEY;
      request.fields["userId"] = userID;
      request.fields["name"] = name;
      request.fields["announcement"] = _announcementController.text.trim();
      request.fields["bio"] = _announcementController.text.trim();
      request.fields["country"] = _selectedCountry;

      if (_coverImage != null) {
        request.files.add(await http.MultipartFile.fromPath("image", _coverImage!.path));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: data["message"] ?? "Family & Audio Room created!");
          // Go back to Family Hub
          Get.until((route) => route.isFirst || route.settings.name == "/family");
          Get.back();
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to create family");
        }
      } else {
        Fluttertoast.showToast(msg: "Server error creating family");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Network error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canSubmit = _nameController.text.trim().isNotEmpty && !_isLoading;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade100,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.black87, size: 20),
          ),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Create Family",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Section 1: Family Cover (Image 5)
                    const Text(
                      "Family cover",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                    const SizedBox(height: 10),

                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F9FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300, width: 1.2),
                          image: _coverImage != null
                              ? DecorationImage(
                                  image: FileImage(_coverImage!),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child: _coverImage == null
                            ? const Center(
                                child: Icon(Icons.add, color: Color(0xFFBDBDBD), size: 36),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section 2: Family Name (Image 5)
                    const Text(
                      "Family name",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _nameController,
                              maxLength: 30,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: "Enter family name",
                                hintStyle: TextStyle(color: Colors.black26, fontSize: 14),
                                counterText: "",
                                border: InputBorder.none,
                              ),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                          Text(
                            "${_nameController.text.length}/30",
                            style: const TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section 3: Family Announcement (Image 5)
                    const Text(
                      "Family announcement",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          TextField(
                            controller: _announcementController,
                            maxLength: 100,
                            maxLines: 4,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              hintText: "Enter family announcement",
                              hintStyle: TextStyle(color: Colors.black26, fontSize: 14),
                              counterText: "",
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "${_announcementController.text.length}/100",
                            style: const TextStyle(
                              color: Color(0xFF9E9E9E),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Section 4: Country / Region Selector
                    const Text(
                      "Country / Region",
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9E9E9E),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F9FA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCountry,
                          isExpanded: true,
                          items: _countries.map((c) {
                            return DropdownMenuItem<String>(
                              value: c,
                              child: Text(c, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _selectedCountry = val);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Action: Confirm 💎30 (Image 5)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: GestureDetector(
                onTap: canSubmit ? _submitCreateFamily : null,
                child: Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    color: canSubmit ? const Color(0xFF7C4DFF) : const Color(0xFFCFD8DC),
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: canSubmit
                        ? [
                            BoxShadow(
                              color: const Color(0xFF7C4DFF).withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text(
                              "Confirm ",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text("💎", style: TextStyle(fontSize: 16)),
                            Text(
                              "30",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
