import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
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
  late SharedPreferences prefs;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    prefs = await SharedPreferences.getInstance();
    setState(() {
      isPinned = prefs.getBool('pin_${widget.chatRoomId}') ?? false;
      isMuted = prefs.getBool('mute_${widget.chatRoomId}') ?? false;
    });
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
                          imageUrl: (() {
                            String url = widget.image.toString();
                            String fullUrl = url.startsWith('http') ? url : "${Constant.BASE_URL}$url";
                            return fullUrl.contains('?') ? "$fullUrl&t=${DateTime.now().hour}" : "$fullUrl?t=${DateTime.now().hour}";
                          }()),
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
                          const SizedBox(height: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.pink.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(Icons.female, size: 12, color: Colors.pink),
                                Text("22", style: TextStyle(fontSize: 10, color: Colors.pink, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Fluttertoast.showToast(msg: "Followed ${widget.name}");
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B48FF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: const [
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
                    _buildSettingItem("Alias", trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey), onTap: () {
                      Fluttertoast.showToast(msg: "Set Alias functionality");
                    }),
                    _buildDivider(),
                    _buildSettingItem("Pin chat", 
                      trailing: CupertinoSwitch(
                        value: isPinned, 
                        onChanged: (val) {
                          setState(() { isPinned = val; });
                          prefs.setBool('pin_${widget.chatRoomId}', val);
                          Fluttertoast.showToast(msg: val ? "Chat Pinned" : "Chat Unpinned");
                        },
                        activeColor: const Color(0xFF6B48FF),
                      )
                    ),
                    _buildDivider(),
                    _buildSettingItem("Mute notifications", 
                      trailing: CupertinoSwitch(
                        value: isMuted, 
                        onChanged: (val) {
                          setState(() { isMuted = val; });
                          prefs.setBool('mute_${widget.chatRoomId}', val);
                          Fluttertoast.showToast(msg: val ? "Notifications Muted" : "Notifications Unmuted");
                        },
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
                    _buildSettingItem("Clear chat history", onTap: () {
                      _showConfirmDialog("Clear History", "Are you sure you want to clear chat history?", () {
                        Fluttertoast.showToast(msg: "Chat history cleared");
                      });
                    }),
                    _buildDivider(),
                    _buildSettingItem("Report", onTap: () {
                      _showConfirmDialog("Report User", "Do you want to report this user?", () {
                        Fluttertoast.showToast(msg: "Report submitted");
                      });
                    }),
                    _buildDivider(),
                    _buildSettingItem("Block", onTap: () {
                      _showConfirmDialog("Block User", "Are you sure you want to block this user?", () {
                        Fluttertoast.showToast(msg: "User blocked");
                      });
                    }),
                  ],
                ),
              ),

              const SizedBox(height: 15),
              
              // Delete block
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
                ),
                child: _buildSettingItem(
                  "Delete", 
                  textColor: Colors.red,
                  onTap: () {
                    _showConfirmDialog("Delete Chat", "Are you sure you want to delete this chat completely?", () {
                      Fluttertoast.showToast(msg: "Chat deleted");
                      Get.back(); // Go back to inbox
                    });
                  }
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
      onTap: onTap ?? () {},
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
