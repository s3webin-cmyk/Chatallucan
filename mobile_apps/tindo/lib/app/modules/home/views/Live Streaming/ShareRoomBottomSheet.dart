import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import '../../../../API_Services/app_url.dart';
import '../../../../API_Services/create_chattopic_services.dart';
import '../../../../data/APP_variables/AppVariable.dart';

class ShareRoomBottomSheet extends StatefulWidget {
  final List<dynamic> friendsList;
  final Function(String)? onShare;
  final String? roomId;
  final String? roomName;
  final String? hostName;
  final String? hostImage;

  const ShareRoomBottomSheet({
    super.key,
    this.friendsList = const [],
    this.onShare,
    this.roomId,
    this.roomName,
    this.hostName,
    this.hostImage,
  });

  @override
  State<ShareRoomBottomSheet> createState() => _ShareRoomBottomSheetState();
}

class _ShareRoomBottomSheetState extends State<ShareRoomBottomSheet> {
  List<dynamic> _internalUsers = [];
  bool _isLoadingUsers = false;
  String _searchQuery = "";

  String get _roomUrl =>
      "https://api.chatallucan.com/live/${widget.roomId ?? 'live'}";

  String get _shareMessage =>
      "🎉 Join ${widget.hostName ?? 'my'} Live Party Room on Chat All U Can: ${widget.roomName ?? 'Come and hang out with us!'} 🔥\nTap to join: $_roomUrl";

  @override
  void initState() {
    super.initState();
    _internalUsers = List.from(widget.friendsList);
    if (_internalUsers.isEmpty) {
      _fetchSuggestedUsers();
    }
  }

  Future<void> _fetchSuggestedUsers() async {
    setState(() => _isLoadingUsers = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/all"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['status'] == true && data['user'] is List) {
          setState(() {
            _internalUsers = (data['user'] as List)
                .where((u) => u['_id']?.toString() != userID)
                .take(20)
                .toList();
          });
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingUsers = false);
  }

  Future<void> _launchExternalUrl(String nativeScheme, String webFallback) async {
    final nativeUri = Uri.parse(nativeScheme);
    try {
      if (await canLaunchUrl(nativeUri)) {
        await launchUrl(nativeUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    final webUri = Uri.parse(webFallback);
    try {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (_) {
      Share.share(_shareMessage, subject: "Join Chat All U Can Live Room");
    }
  }

  void _shareToWhatsApp() {
    final encoded = Uri.encodeComponent(_shareMessage);
    _launchExternalUrl(
      "whatsapp://send?text=$encoded",
      "https://api.whatsapp.com/send?text=$encoded",
    );
  }

  void _shareToMessenger() {
    final encodedUrl = Uri.encodeComponent(_roomUrl);
    _launchExternalUrl(
      "fb-messenger://share?link=$encodedUrl",
      "https://www.facebook.com/sharer/sharer.php?u=$encodedUrl",
    );
  }

  void _shareToTelegram() {
    final encodedUrl = Uri.encodeComponent(_roomUrl);
    final encodedText = Uri.encodeComponent(_shareMessage);
    _launchExternalUrl(
      "tg://msg?text=$encodedText",
      "https://t.me/share/url?url=$encodedUrl&text=$encodedText",
    );
  }

  void _shareToInstagram() {
    Share.share(_shareMessage, subject: "Join Chat All U Can Live Room");
  }

  void _copyRoomLink() {
    Clipboard.setData(ClipboardData(text: _roomUrl));
    Fluttertoast.showToast(
      msg: "📋 Room link copied to clipboard!",
      toastLength: Toast.LENGTH_LONG,
      backgroundColor: const Color(0xFF7B3AF5),
      textColor: Colors.white,
    );
  }

  void _shareNativeSystem() {
    Share.share(_shareMessage, subject: "Join ${widget.hostName ?? 'my'} Chat All U Can Room");
  }

  @override
  Widget build(BuildContext context) {
    final filteredUsers = _internalUsers.where((u) {
      final name = (u['name'] ?? '').toString().toLowerCase();
      return name.contains(_searchQuery.toLowerCase());
    }).toList();

    return Container(
      height: 520,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: Color(0xFF1E162B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF7B3AF5),
            blurRadius: 20,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF8844EE), Color(0xFFBB66FF)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.share, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Share Room",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    Text(
                      widget.roomName ?? "Invite friends & viewers to join!",
                      style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.6)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white60),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // External Social Share Channels
          const Text(
            "SHARE EXTERNALLY",
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildSocialIcon(
                  label: "WhatsApp",
                  color: const Color(0xFF25D366),
                  icon: Icons.chat_bubble_rounded,
                  onTap: _shareToWhatsApp,
                ),
                const SizedBox(width: 12),
                _buildSocialIcon(
                  label: "Messenger",
                  color: const Color(0xFF0084FF),
                  icon: Icons.messenger_rounded,
                  onTap: _shareToMessenger,
                ),
                const SizedBox(width: 12),
                _buildSocialIcon(
                  label: "Telegram",
                  color: const Color(0xFF0088CC),
                  icon: Icons.send_rounded,
                  onTap: _shareToTelegram,
                ),
                const SizedBox(width: 12),
                _buildSocialIcon(
                  label: "Instagram",
                  color: const Color(0xFFE1306C),
                  icon: Icons.camera_alt_rounded,
                  onTap: _shareToInstagram,
                ),
                const SizedBox(width: 12),
                _buildSocialIcon(
                  label: "Copy Link",
                  color: const Color(0xFF9C27B0),
                  icon: Icons.link_rounded,
                  onTap: _copyRoomLink,
                ),
                const SizedBox(width: 12),
                _buildSocialIcon(
                  label: "More",
                  color: const Color(0xFF424242),
                  icon: Icons.more_horiz_rounded,
                  onTap: _shareNativeSystem,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // In-App Users Share Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "SHARE IN-APP",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              if (_isLoadingUsers)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.purpleAccent),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Search Field
          Container(
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                hintText: "Search users to invite...",
                hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
                prefixIcon: Icon(Icons.search, color: Colors.white38, size: 18),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          const SizedBox(height: 10),

          // User List
          Expanded(
            child: filteredUsers.isEmpty
                ? Center(
                    child: Text(
                      _isLoadingUsers ? "Loading users..." : "No users found",
                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  )
                : ListView.separated(
                    itemCount: filteredUsers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final u = filteredUsers[index];
                      final name = u['name'] ?? "User";
                      final img = u['image'] ?? u['profileImage'] ?? "";
                      final uId = u['_id']?.toString() ?? u['userId']?.toString() ?? "";

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundImage: img.toString().isNotEmpty ? NetworkImage(img.toString()) : null,
                              backgroundColor: Colors.purpleAccent,
                              child: img.toString().isEmpty
                                  ? const Icon(Icons.person, color: Colors.white, size: 18)
                                  : null,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (u['uniqueId'] != null)
                                    Text(
                                      "ID: ${u['uniqueId']}",
                                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 10),
                                    ),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () async {
                                if (widget.onShare != null && uId.isNotEmpty) {
                                  widget.onShare!(uId);
                                }
                                if (uId.isNotEmpty && widget.roomId != null && widget.roomId!.isNotEmpty) {
                                  try {
                                    liveSocket.emit("sendRoomInvite", {
                                      "targetUserId": uId,
                                      "senderName": userName,
                                      "senderImage": userProfile.value,
                                      "roomName": widget.roomName ?? "${widget.hostName ?? userName}'s Room",
                                      "liveStreamingId": widget.roomId,
                                    });
                                  } catch (_) {}
                                  try {
                                    var chatTopicData = await CreateChatTopicServices().createChatTopic(userId2: uId);
                                    if (chatTopicData != null && chatTopicData.status == true && chatTopicData.chatTopic != null) {
                                      String topicId = chatTopicData.chatTopic!.id.toString();
                                      socket.emit("chat", {
                                        "topicId": topicId,
                                        "senderId": userID,
                                        "message": _shareMessage,
                                        "messageType": 0,
                                        "receiverId": uId,
                                      });
                                    }
                                  } catch (_) {}
                                }
                                Fluttertoast.showToast(
                                  msg: "Sent room invite to $name! ✉️",
                                  backgroundColor: const Color(0xFF7B3AF5),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7B3AF5),
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              child: const Text(
                                "Invite",
                                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialIcon({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 26),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
