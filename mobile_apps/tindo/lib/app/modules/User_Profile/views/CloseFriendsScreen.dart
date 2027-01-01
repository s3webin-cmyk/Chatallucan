import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'CloseFriendModals.dart';
import 'HonorLevelScreen.dart';

class CloseFriendsScreen extends StatefulWidget {
  final String? profileUserId;
  final bool isOwner;

  const CloseFriendsScreen({
    Key? key,
    this.profileUserId,
    this.isOwner = true,
  }) : super(key: key);

  @override
  State<CloseFriendsScreen> createState() => _CloseFriendsScreenState();
}

class _CloseFriendsScreenState extends State<CloseFriendsScreen> {
  bool _isLoading = true;
  int _unlockedSeats = 3;
  int _honorLevel = 1;
  int _honorPoints = 0;
  List<dynamic> _closeFriends = [];
  final int _totalSlots = 12;

  @override
  void initState() {
    super.initState();
    _fetchCloseFriendsData();
  }

  Future<void> _fetchCloseFriendsData() async {
    setState(() => _isLoading = true);
    final targetId = widget.profileUserId ?? userID;
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/closeFriendsDashboard?userId=$targetId"),
        headers: AuthHeaders.headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          _unlockedSeats = data["unlockedSeats"] ?? 3;
          _honorLevel = data["honorLevel"] ?? 1;
          _honorPoints = data["honorMonthValue"] ?? data["honorPoints"] ?? 0;
          _closeFriends = data["occupiedFriends"] ?? data["closeFriends"] ?? [];
        }
      }
    } catch (e) {
      debugPrint("Error fetching close friends dashboard: $e");
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _showRelationshipRanking() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _RelationshipRankingBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3E5F5), // Light purple background (Image 1)
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Close Friend",
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Top Banner: "Go to propose >" (Image 1)
                          GestureDetector(
                            onTap: () {
                              HowToHaveCloseFriendDialog.show(context);
                            },
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFEDE7F6), Color(0xFFE1BEE7)],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: const Color(0xFFD1C4E9), width: 1),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.purple.withOpacity(0.08),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.9),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Text("💑", style: TextStyle(fontSize: 22)),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      "Go to propose",
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF6A1B9A),
                                      ),
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF6A1B9A)),
                                ],
                              ),
                            ),
                          ),

                          // 3-Column Slot Grid (Image 1)
                          GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            shrinkWrap: true,
                            itemCount: _totalSlots,
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 12,
                            ),
                            itemBuilder: (context, index) {
                              if (index < _closeFriends.length) {
                                // Occupied Slot
                                final friend = _closeFriends[index];
                                return _buildOccupiedSlot(friend);
                              } else if (index < _unlockedSeats) {
                                // Available Unlocked Slot
                                return _buildAvailableSlot();
                              } else {
                                // Locked Slot
                                return _buildLockedSlot();
                              }
                            },
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Button: Relationship Ranking (Image 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: GestureDetector(
                      onTap: _showRelationshipRanking,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFAB47BC), Color(0xFF7B1FA2)],
                          ),
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD54F), size: 22),
                            SizedBox(width: 8),
                            Text(
                              "Relationship Ranking",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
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

  // Available Slot (3D praying hands + Purple Invite Button) - Image 1
  Widget _buildAvailableSlot() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFE8EAF6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC5CAE9), width: 1.2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          // 3D Praying Hands Icon / Graphic
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.9),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withOpacity(0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: const Text("🙏", style: TextStyle(fontSize: 28)),
          ),
          const Spacer(),
          // Purple Invite Button (Image 1)
          GestureDetector(
            onTap: () => HowToHaveCloseFriendDialog.show(context),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF9575CD), Color(0xFF673AB7)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text(
                  "Invite",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Occupied Slot (Avatar + Name + Intimacy / Relation)
  Widget _buildOccupiedSlot(dynamic friend) {
    final name = friend["name"] ?? friend["username"] ?? "Friend";
    final image = (friend["profileImage"] ?? friend["image"] ?? "").toString();
    final relationshipType = (friend["relationType"] ?? friend["relationshipType"] ?? "Bestie").toString();
    final intimacy = friend["intimacyPoints"] ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEDE7F6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBA68C8), width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: Colors.purple.shade100,
                backgroundImage: image.isNotEmpty ? NetworkImage(image) : null,
                child: image.isEmpty
                    ? const Icon(Icons.person, color: Colors.purple, size: 28)
                    : null,
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFEC407A), Color(0xFFD81B60)],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  relationshipType,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ),
          const Spacer(),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 6),
            decoration: BoxDecoration(
              color: Colors.pink.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.favorite, color: Colors.redAccent, size: 12),
                const SizedBox(width: 3),
                Text(
                  "$intimacy",
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Locked Slot ("More Seats" + 3D Heart Padlock + Orange Unlock Button) - Image 1
  Widget _buildLockedSlot() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEDE7F6).withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD1C4E9), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(height: 6),
          const Text(
            "More Seats",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.black54,
            ),
          ),
          const Spacer(),
          // 3D Heart Padlock Icon (Image 1)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.8),
            ),
            child: const Text("💖🔒", style: TextStyle(fontSize: 22)),
          ),
          const Spacer(),
          // Orange Unlock Button (Image 1)
          GestureDetector(
            onTap: () => HowToUnlockMoreSeatsDialog.show(context),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              height: 32,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFB74D), Color(0xFFFF9800)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Center(
                child: Text(
                  "Unlock",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Bottom Sheet for Relationship Ranking
class _RelationshipRankingBottomSheet extends StatefulWidget {
  @override
  State<_RelationshipRankingBottomSheet> createState() => _RelationshipRankingBottomSheetState();
}

class _RelationshipRankingBottomSheetState extends State<_RelationshipRankingBottomSheet> {
  bool _isLoading = true;
  List<dynamic> _rankings = [];

  @override
  void initState() {
    super.initState();
    _fetchRankings();
  }

  Future<void> _fetchRankings() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}user/relationshipRanking"),
        headers: AuthHeaders.headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          _rankings = data["rankings"] ?? [];
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Relationship Ranking",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.black54),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
                : _rankings.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Text("🏆", style: TextStyle(fontSize: 48)),
                            SizedBox(height: 12),
                            Text(
                              "No relationship rankings yet.\nSend gifts to increase intimacy!",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.black54, fontSize: 14),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _rankings.length,
                        itemBuilder: (context, index) {
                          final item = _rankings[index];
                          final rank = index + 1;
                          final u1 = item["user1"] ?? {};
                          final u2 = item["user2"] ?? {};
                          final score = item["intimacyScore"] ?? 0;
                          final type = item["relationType"] ?? item["relationshipType"] ?? "Besties";
                          final u1Img = (u1["profileImage"] ?? u1["image"] ?? "").toString();
                          final u2Img = (u2["profileImage"] ?? u2["image"] ?? "").toString();

                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: rank <= 3 ? const Color(0xFFFFF8E1) : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: rank <= 3 ? const Color(0xFFFFD54F) : Colors.grey.shade200,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Rank Badge
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: rank == 1
                                        ? const Color(0xFFFFD700)
                                        : rank == 2
                                            ? const Color(0xFFC0C0C0)
                                            : rank == 3
                                                ? const Color(0xFFCD7F32)
                                                : Colors.grey.shade300,
                                  ),
                                  child: Center(
                                    child: Text(
                                      "$rank",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),

                                // Pair Avatars
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: Colors.purple.shade100,
                                      backgroundImage: u1Img.isNotEmpty
                                          ? NetworkImage(u1Img)
                                          : null,
                                      child: u1Img.isEmpty
                                          ? const Icon(Icons.person, size: 18, color: Colors.purple)
                                          : null,
                                    ),
                                    Positioned(
                                      left: 22,
                                      child: CircleAvatar(
                                        radius: 18,
                                        backgroundColor: Colors.pink.shade100,
                                        backgroundImage: u2Img.isNotEmpty
                                          ? NetworkImage(u2Img)
                                          : null,
                                        child: u2Img.isEmpty
                                            ? const Icon(Icons.person, size: 18, color: Colors.pink)
                                            : null,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 32),

                                // Names & Relation
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "${u1["name"] ?? "User 1"} & ${u2["name"] ?? "User 2"}",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        type,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.purple.shade700,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Intimacy Points
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.pink.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.favorite, color: Colors.redAccent, size: 14),
                                      const SizedBox(width: 4),
                                      Text(
                                        "$score",
                                        style: const TextStyle(
                                          color: Colors.redAccent,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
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
}
