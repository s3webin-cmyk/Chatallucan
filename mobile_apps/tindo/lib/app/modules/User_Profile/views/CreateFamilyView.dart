import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/family_controller.dart';
import 'package:fluttertoast/fluttertoast.dart';

class CreateFamilyView extends StatefulWidget {
  const CreateFamilyView({Key? key}) : super(key: key);

  @override
  State<CreateFamilyView> createState() => _CreateFamilyViewState();
}

class _CreateFamilyViewState extends State<CreateFamilyView> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  File? _imageFile;
  final ImagePicker _picker = ImagePicker();
  final FamilyController _controller = Get.find<FamilyController>();

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null && mounted) {
      setState(() {
        _imageFile = File(pickedFile.path);
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text("Found a Family", style: TextStyle(color: Colors.white, fontFamily: 'abold')),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25),
        child: Column(
          children: [
            const SizedBox(height: 30),
            // Image Picker
            GestureDetector(
              onTap: _pickImage,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white10, width: 4),
                      boxShadow: [BoxShadow(color: Colors.black45, blurRadius: 15, offset: const Offset(0, 8))],
                    ),
                    child: _imageFile != null
                        ? ClipOval(child: Image.file(_imageFile!, fit: BoxFit.cover))
                        : const Icon(Icons.photo_camera_rounded, color: Colors.white38, size: 40),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(color: ThemeColor.pink, shape: BoxShape.circle),
                      child: const Icon(Icons.add, color: Colors.white, size: 18),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 15),
            const Text("Upload Family Logo", style: TextStyle(color: Colors.white70, fontSize: 13)),

            const SizedBox(height: 40),
            _buildTextField("Family Name", "Enter a unique name", _nameController),
            const SizedBox(height: 25),
            _buildTextField("Family Bio", "Describe your family mission...", _bioController, maxLines: 3),
            
            const SizedBox(height: 50),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                 Icon(Icons.info_outline, color: Colors.white24, size: 16),
                 SizedBox(width: 8),
                 Flexible(
                   child: Text(
                     "Creation fee: 30 Diamonds will be deducted.",
                     style: TextStyle(color: Colors.white24, fontSize: 12),
                   ),
                 ),
              ],
            ),
            const SizedBox(height: 20),
            
            Obx(() => SizedBox(
               width: double.infinity,
               height: 55,
               child: ElevatedButton(
                 onPressed: _controller.isLoading.value ? null : _handleCreate,
                 style: ElevatedButton.styleFrom(
                   backgroundColor: ThemeColor.pink,
                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                   elevation: 0,
                 ),
                 child: _controller.isLoading.value
                     ? const CircularProgressIndicator(color: Colors.white)
                     : const Text("CREATE FAMILY", style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 16, letterSpacing: 1.2)),
               ),
            )),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(String label, String hint, TextEditingController controller, {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 15, fontFamily: 'abold')),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.white24),
            filled: true,
            fillColor: const Color(0xFF1E293B),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.all(20),
          ),
        ),
      ],
    );
  }

  Future<void> _handleCreate() async {
    if (_nameController.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: "Please enter a family name");
      return;
    }

    bool success = await _controller.createFamily(
      _nameController.text.trim(), 
      _bioController.text.trim(), 
      _imageFile
    );

    if (success) {
      Get.back();
    }
  }
}
