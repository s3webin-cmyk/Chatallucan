import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class ChatSettingsScreen extends StatefulWidget {
  final String name;
  final String image;
  final String chatRoomId;
  final String receiverId;

  const ChatSettingsScreen({
    Key? key,
    required this.name,
    required this.image,
    required this.chatRoomId,
    required this.receiverId,
  }) : super(key: key);

  @override
  State<ChatSettingsScreen> createState() => _ChatSettingsScreenState();
}

class _ChatSettingsScreenState extends State<ChatSettingsScreen> {
  bool isPinned = false;
  bool isMuted = false;
  bool _isSubmitting = false;
  SharedPreferences? prefs;

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final instance = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      prefs = instance;
      isPinned = instance.getBool('pin_${widget.chatRoomId}') ?? false;
      isMuted = instance.getBool('mute_${widget.chatRoomId}') ?? false;
    });
  }

  Future<void> _setPin(bool val) async {
    setState(() => isPinned = val);
    final instance = prefs ?? await SharedPreferences.getInstance();
    prefs = instance;
    await instance.setBool('pin_${widget.chatRoomId}', val);
    Fluttertoast.showToast(msg: val ? "Chat Pinned" : "Chat Unpinned");
  }

  Future<void> _setMute(bool val) async {
    setState(() => isMuted = val);
    final instance = prefs ?? await SharedPreferences.getInstance();
    prefs = instance;
    await instance.setBool('mute_${widget.chatRoomId}', val);
    Fluttertoast.showToast(msg: val ? "Notifications Muted" : "Notifications Unmuted");
  }

  Future<void> _followUser() async {
    if (_isSubmitting || widget.receiverId.isEmpty) return;
    setState(() => _isSubmitting = true);
    try {
      final uri = Uri.parse("${Constant.BASE_URL}${Constant.followRequestUrl}").replace(
        queryParameters: {
          "userFromId": userID,
          "userToId": widget.receiverId,
        },
      );
      final res = await http.post(
        uri,
        headers: _authHeaders(json: true),
      );
      final data = jsonDecode(res.body);
      Fluttertoast.showToast(msg: data["message"]?.toString() ?? (data["status"] == true ? "Updated follow status" : "Failed to follow"));
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to follow user");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _reportUser() async {
    if (_isSubmitting || widget.receiverId.isEmpty) return;
    setState(() => _isSubmitting = true);
    try {
      final uri = Uri.parse("${Constant.BASE_URL}${Constant.postReport}").replace(
        queryParameters: {
          "reportType": "1",
          "userId": userID,
          "profileId": widget.receiverId,
        },
      );
      final res = await http.post(
        uri,
        headers: _authHeaders(json: true),
        body: jsonEncode({
          "report": "Reported from chat settings",
          "image": widget.image.isNotEmpty ? widget.image : "report",
        }),
      );
      final data = jsonDecode(res.body);
      Fluttertoast.showToast(msg: data["message"]?.toString() ?? (data["status"] == true ? "Report submitted" : "Failed to report"));
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to submit report");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _blockUser() async {
    if (_isSubmitting || widget.receiverId.isEmpty) return;
    setState(() => _isSubmitting = true);
    try {
      final uri = Uri.parse("${Constant.BASE_URL}${Constant.blockRequest}").replace(
        queryParameters: {"from": userID, "to": widget.receiverId},
      );
      final res = await http.post(
        uri,
        headers: _authHeaders(json: true),
        body: jsonEncode({"from": userID, "to": widget.receiverId}),
      );
      final data = jsonDecode(res.body);
      Fluttertoast.showToast(msg: data["message"]?.toString() ?? (data["status"] == true ? "Block status updated" : "Failed to block user"));
    } catch (e) {
      Fluttertoast.showToast(msg: "Unable to block user");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showConfirmDialog(String title, String content, VoidCallback onConfirm) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Get.back();
              onConfirm();
            },
            child: const Text("Confirm", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 24),
          onPressed: () => Get.back(),
        ),
        title: const Text("Chat Settings", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Column(
            children: [
              // User info card
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 55,
                      width: 55,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF6B48FF), width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: CachedNetworkImage(
                          placeholder: (context, url) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                          fit: BoxFit.cover,
                          imageUrl: Constant.resolveImage(widget.image),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _isSubmitting ? null : _followUser,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                        decoration: BoxDecoration(
                          color: _isSubmitting ? Colors.grey : const Color(0xFF6B48FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.add, color: Colors.white, size: 16),
                            SizedBox(width: 4),
                            Text("Follow", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // Settings block 1
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: Column(
                  children: [
                    _buildSettingItem(
                      "Alias",
                      textColor: Colors.grey,
                      trailing: const Text("Coming soon", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      onTap: null,
                    ),
                    _buildDivider(),
                    _buildSettingItem("Pin chat",
                      trailing: CupertinoSwitch(
                        value: isPinned,
                        onChanged: _setPin,
                        activeColor: const Color(0xFF6B48FF),
                      )
                    ),
                    _buildDivider(),
                    _buildSettingItem("Mute notifications",
                      trailing: CupertinoSwitch(
                        value: isMuted,
                        onChanged: _setMute,
                        activeColor: const Color(0xFF6B48FF),
                      )
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // Actions block
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: Column(
                  children: [
                    _buildSettingItem(
                      "Clear chat history",
                      textColor: Colors.grey,
                      trailing: const Text("Unavailable", style: TextStyle(fontSize: 12, color: Colors.grey)),
                      onTap: null,
                    ),
                    _buildDivider(),
                    _buildSettingItem("Report", onTap: () {
                      _showConfirmDialog("Report User", "Do you want to report this user?", _reportUser);
                    }),
                    _buildDivider(),
                    _buildSettingItem("Block", onTap: () {
                      _showConfirmDialog("Block User", "Are you sure you want to block this user?", _blockUser);
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 15),

              // Delete block (server endpoint disabled; clean disabled state)
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: _buildSettingItem(
                  "Delete",
                  textColor: Colors.grey,
                  trailing: const Text("Unavailable", style: TextStyle(fontSize: 12, color: Colors.grey)),
                  onTap: null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSettingItem(String title, {Widget? trailing, Color textColor = Colors.black, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 16, color: textColor, fontWeight: FontWeight.w500)),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Divider(height: 1, thickness: 1, color: Colors.grey.withOpacity(0.1), indent: 15, endIndent: 15);
  }
}
