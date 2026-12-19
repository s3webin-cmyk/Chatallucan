import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class RoomAnnouncementScreen extends StatefulWidget {
  final String liveStreamingId;
  final String currentAnnouncement;
  final bool isHost;
  final Function(String newAnnouncement)? onAnnouncementUpdated;

  const RoomAnnouncementScreen({
    Key? key,
    required this.liveStreamingId,
    required this.currentAnnouncement,
    this.isHost = true,
    this.onAnnouncementUpdated,
  }) : super(key: key);

  @override
  State<RoomAnnouncementScreen> createState() => _RoomAnnouncementScreenState();
}

class _RoomAnnouncementScreenState extends State<RoomAnnouncementScreen> {
  late TextEditingController _controller;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.currentAnnouncement);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveAnnouncement() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      Fluttertoast.showToast(msg: "Announcement cannot be empty");
      return;
    }

    setState(() => _isSaving = true);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.liveStreamingId}"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "announcement": text,
          "userId": userID,
        }),
      );

      try {
        liveSocket.emit("roomProfileUpdate", {
          "liveRoom": widget.liveStreamingId,
          "announcement": text,
        });
        liveSocket.emit("comment", {
          "liveStreamingId": widget.liveStreamingId,
          "message": "[Announcement] $text",
          "user": "System",
          "image": userProfile.value,
        });
      } catch (_) {}

      widget.onAnnouncementUpdated?.call(text);
      Fluttertoast.showToast(msg: "Announcement published!", backgroundColor: Colors.green);
      Get.back(result: text);
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to publish announcement: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF161524),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1B2E),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Announcement",
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (widget.isHost)
            Padding(
              padding: const EdgeInsets.only(right: 14, top: 10, bottom: 10),
              child: GestureDetector(
                onTap: _isSaving ? null : _saveAnnouncement,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7B3AF5).withOpacity(0.4),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isSaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text(
                            "Done",
                            style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _controller,
                    readOnly: !widget.isHost,
                    maxLines: 12,
                    maxLength: 1000,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      height: 1.4,
                    ),
                    decoration: const InputDecoration(
                      hintText: "Enter room announcement or welcome message here...",
                      hintStyle: TextStyle(color: Colors.grey),
                      border: InputBorder.none,
                      counterStyle: TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (widget.isHost)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  "Tip: This announcement will be pinned above room chat for all viewers and broadcasted to chat upon saving.",
                  style: TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
