import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/UserPostController.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class EditPostScreen extends StatefulWidget {
  final String postId;
  final String initialDescription;

  const EditPostScreen({Key? key, required this.postId, required this.initialDescription}) : super(key: key);

  @override
  State<EditPostScreen> createState() => _EditPostScreenState();
}

class _EditPostScreenState extends State<EditPostScreen> {
  late TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialDescription);
  }

  Future<void> _updatePost() async {
    setState(() => _isSaving = true);
    
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/") 
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
          : Constant.BASE_URL;
      final response = await http.patch(
        Uri.parse("$baseUrlClean/post"), 
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "postId": widget.postId,
          "description": _controller.text,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Get.find<UserPostController>().getPost();
          Get.back();
          Get.snackbar("Success", "Post updated successfully!", backgroundColor: Colors.green, colorText: Colors.white);
        } else {
          Get.snackbar("Error", data["message"] ?? "Failed to update post", backgroundColor: Colors.red, colorText: Colors.white);
        }
      } else {
        Get.snackbar("Error", "Server error: ${response.statusCode}", backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Error", "Connection error: $e", backgroundColor: Colors.red, colorText: Colors.white);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("Edit Post", style: TextStyle(fontFamily: 'abold')),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (!_isSaving)
            TextButton(
              onPressed: _updatePost,
              child: const Text("Save", style: TextStyle(color: ThemeColor.pink, fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          if (_isSaving)
            const Padding(
              padding: EdgeInsets.all(15),
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: ThemeColor.pink)),
            )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Caption", style: TextStyle(color: Colors.white38, fontSize: 14)),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              maxLines: 6,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                fillColor: Colors.white.withOpacity(0.05),
                filled: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                hintText: "What's on your mind?",
                hintStyle: const TextStyle(color: Colors.white24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
