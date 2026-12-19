import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/create_chattopic_services.dart';

class RoomShareBottomSheet extends StatefulWidget {
  final String liveStreamingId;
  final String roomName;
  final String hostName;
  final String hostImage;

  const RoomShareBottomSheet({
    Key? key,
    required this.liveStreamingId,
    required this.roomName,
    required this.hostName,
    required this.hostImage,
  }) : super(key: key);

  static void show(BuildContext context, {
    required String liveStreamingId,
    required String roomName,
    required String hostName,
    required String hostImage,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => RoomShareBottomSheet(
        liveStreamingId: liveStreamingId,
        roomName: roomName,
        hostName: hostName,
        hostImage: hostImage,
      ),
    );
  }

  @override
  State<RoomShareBottomSheet> createState() => _RoomShareBottomSheetState();
}

class _RoomShareBottomSheetState extends State<RoomShareBottomSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, List<dynamic>> _tabUsers = {
    "recently": [],
    "friends": [],
    "followers": [],
  };
  final Map<String, bool> _tabLoading = {
    "recently": true,
    "friends": true,
    "followers": true,
  };
  final Set<String> _sharedUserIds = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        final type = _getTypeForIndex(_tabController.index);
        if (_tabUsers[type]!.isEmpty) {
          _fetchUsers(type);
        }
      }
    });

    _fetchUsers("recently");
    _fetchUsers("friends");
    _fetchUsers("followers");
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _getTypeForIndex(int index) {
    if (index == 0) return "recently";
    if (index == 1) return "friends";
    return "followers";
  }

  Future<void> _fetchUsers(String type) async {
    setState(() => _tabLoading[type] = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}follow/getInviteUsers?userId=$userID&type=$type"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["users"] != null) {
          _tabUsers[type] = data["users"];
        }
      }
    } catch (e) {
      debugPrint("Error fetching invite users for $type: $e");
    }
    if (mounted) {
      setState(() => _tabLoading[type] = false);
    }
  }

  void _shareExternally(String platform) {
    final shareText = "🎉 Join ${widget.roomName.isNotEmpty ? widget.roomName : widget.hostName}'s live room on Chat All U Can!\n👉 https://api.chatallucan.com/live/${widget.liveStreamingId}";
    Share.share(shareText, subject: "Join my Live Room on Chat All U Can");
  }

  Future<void> _shareWithInAppUser(dynamic user) async {
    final targetId = user["_id"]?.toString() ?? "";
    final targetName = user["name"]?.toString() ?? "User";
    if (targetId.isEmpty) return;

    setState(() {
      _sharedUserIds.add(targetId);
    });

    final shareText = "🎉 Join ${widget.roomName.isNotEmpty ? widget.roomName : widget.hostName}'s live room!\n👉 https://api.chatallucan.com/live/${widget.liveStreamingId}";

    // 1. Send live socket notification
    try {
      liveSocket.emit("sendRoomInvite", {
        "targetUserId": targetId,
        "senderName": userName,
        "senderImage": userProfile.value,
        "roomName": widget.roomName.isNotEmpty ? widget.roomName : "${widget.hostName}'s Room",
        "liveStreamingId": widget.liveStreamingId,
      });
    } catch (_) {}

    // 2. Create in-app 1-on-1 chat topic & send chat message
    try {
      var chatTopicData = await CreateChatTopicServices().createChatTopic(userId2: targetId);
      if (chatTopicData != null && chatTopicData.status == true && chatTopicData.chatTopic != null) {
        String topicId = chatTopicData.chatTopic!.id.toString();
        socket.emit("chat", {
          "topicId": topicId,
          "senderId": userID,
          "message": shareText,
          "messageType": 0,
          "receiverId": targetId,
        });
      }
    } catch (e) {
      debugPrint("Error creating in-app chat invite: $e");
    }

    Fluttertoast.showToast(
      msg: "Room link sent to $targetName in chat",
      backgroundColor: const Color(0xFF673AB7),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Get.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          // Drag handle
          const SizedBox(height: 10),
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 12),
          // Title
          const Text(
            "Invite your friends",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),

          // External Social Icons (Image 1: Moment, Facebook, Instagram, WhatsApp)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSocialIcon(
                  label: "Moment",
                  icon: Icons.public,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)],
                  ),
                  onTap: () => _shareExternally("Moment"),
                ),
                _buildSocialIcon(
                  label: "Facebook",
                  icon: Icons.facebook,
                  bgColor: const Color(0xFF1877F2),
                  onTap: () => _shareExternally("Facebook"),
                ),
                _buildSocialIcon(
                  label: "Instagram",
                  icon: Icons.camera_alt,
                  gradient: const LinearGradient(
                    colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  onTap: () => _shareExternally("Instagram"),
                ),
                _buildSocialIcon(
                  label: "WhatsApp",
                  icon: Icons.chat,
                  bgColor: const Color(0xFF25D366),
                  onTap: () => _shareExternally("WhatsApp"),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Tabs (Image 1: Recently, Friends, Followers)
          Container(
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            child: TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: Colors.black,
              unselectedLabelColor: Colors.grey[600],
              labelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.normal),
              indicatorColor: const Color(0xFF7C4DFF),
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: const [
                Tab(text: "Recently"),
                Tab(text: "Friends"),
                Tab(text: "Followers"),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          // User lists per tab
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildUserListView("recently"),
                _buildUserListView("friends"),
                _buildUserListView("followers"),
              ],
            ),
          ),

          // Cancel button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF3F3F5),
                  foregroundColor: Colors.black87,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                onPressed: () => Get.back(),
                child: const Text(
                  "Cancel",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSocialIcon({
    required String label,
    required IconData icon,
    Color? bgColor,
    Gradient? gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bgColor,
              gradient: gradient,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Center(
              child: Icon(icon, color: Colors.white, size: 30),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserListView(String type) {
    final isLoading = _tabLoading[type] == true;
    final list = _tabUsers[type] ?? [];

    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)));
    }

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.people_outline, size: 48, color: Colors.grey),
            const SizedBox(height: 8),
            Text(
              type == "friends"
                  ? "No friends found"
                  : (type == "followers" ? "No followers yet" : "No recent users"),
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final user = list[index];
        final userId = user["_id"]?.toString() ?? "";
        final name = user["name"]?.toString() ?? "User";
        final image = (user["profileImage"] ?? user["image"] ?? "").toString();
        final isFemale = (user["gender"]?.toString().toLowerCase() == "female");
        final age = user["age"]?.toString() ?? "24";
        final isShared = _sharedUserIds.contains(userId);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.purple.shade50,
                backgroundImage: image.isNotEmpty ? NetworkImage(image) : null,
                child: image.isEmpty ? const Icon(Icons.person, color: Colors.purple) : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isFemale ? const Color(0xFFFF4081) : const Color(0xFF2979FF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isFemale ? Icons.female : Icons.male,
                            color: Colors.white,
                            size: 11,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            age,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Purple Share Button (Image 1)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isShared ? Colors.grey[400] : const Color(0xFF7C4DFF),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                onPressed: isShared ? null : () => _shareWithInAppUser(user),
                child: Text(
                  isShared ? "Sent" : "Share",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
