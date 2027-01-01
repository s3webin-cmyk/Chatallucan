import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/PartyController.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/home/views/search_user_final.dart';
import 'package:chat_all_u_can/app/modules/home/views/RankingView.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/FamilyView.dart';
import 'package:chat_all_u_can/app/modules/home/views/Family/FamilyHubScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/GameView.dart';
import 'package:chat_all_u_can/app/modules/home/views/CreateRoomBottomSheet.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/Live_UserScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/VideoRoomScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LiveRoomSwipeViewer.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/custom/refer_earn_event_card.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/RoomConfigBottomSheet.dart';

class PartyView extends StatefulWidget {
  const PartyView({Key? key}) : super(key: key);

  @override
  State<PartyView> createState() => _PartyViewState();
}

class _PartyViewState extends State<PartyView> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final PartyController partyController = Get.put(PartyController());

  @override
  void initState() {
    super.initState();
    // Default to Explore (index 0)
    _tabController = TabController(length: 5, vsync: this, initialIndex: 0);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty) return "";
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    indicatorColor: const Color(0xFF6B48FF),
                    indicatorSize: TabBarIndicatorSize.label,
                    indicatorWeight: 3,
                    labelColor: Colors.black,
                    labelStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    unselectedLabelColor: Colors.black54,
                    unselectedLabelStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    tabs: const [
                      Tab(text: "Explore"),
                      Tab(text: "Official"),
                      Tab(text: "Related"),
                      Tab(text: "Event"),
                      Tab(text: "Discover"),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Get.to(() => const SearchUserFinal());
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.search, color: Colors.black, size: 22),
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () {
                    Get.bottomSheet(CreateRoomBottomSheet(userID: userID));
                  },
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_home_outlined, color: Colors.black, size: 22),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildExploreTabView(),
          _buildOfficialTabView(),
          _buildRelatedTabView(),
          _buildEventTabView(),
          _buildDiscoverTabView(),
        ],
      ),
    );
  }

  Widget _buildOfficialTabView() {
    return Obx(() {
      if (partyController.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
      }

      final List<dynamic> officialRooms = partyController.liveUsers
          .where((r) => r['isPermanentAdminRoom'] == true || r['isOfficialRoom'] == true)
          .toList()
        ..sort((a, b) {
          final int ai = int.tryParse((a['permanentRoomIndex'] ?? 999).toString()) ?? 999;
          final int bi = int.tryParse((b['permanentRoomIndex'] ?? 999).toString()) ?? 999;
          return ai.compareTo(bi);
        });

      return RefreshIndicator(
        color: const Color(0xFF6B48FF),
        onRefresh: () => partyController.fetchPartyData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF8F00), Color(0xFFFF6F00)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Official 24/7 Live Rooms (${officialRooms.length}) • Open to all users",
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (officialRooms.isEmpty)
                  _buildEmptyState(
                    Icons.verified_rounded,
                    "No Official Rooms Available",
                    "Pull down to refresh official 24/7 audio rooms.",
                  )
                else
                  ...officialRooms.map((user) => _buildRoomItem(user as Map)).toList(),
                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      );
    });
  }

  // ==========================================
  // 1. RELATED TAB (Images 4 & 5)
  // Sub-tabs: Recently | Following | Managed
  // ==========================================
  Widget _buildRelatedTabView() {
    return Obx(() {
      if (partyController.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
      }

      return RefreshIndicator(
        color: const Color(0xFF6B48FF),
        onRefresh: () async {
          await partyController.fetchPartyData();
          await partyController.fetchManagedAdmins();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Event Banner (Image 4 & 5)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                height: 90,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF512DA8), Color(0xFF311B92), Color(0xFF1A237E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFF512DA8).withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 12,
                      top: 10,
                      bottom: 10,
                      child: AppMediaImage("Images/icon_chest_3d.jpg", fit: BoxFit.contain),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade700,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text("Open treasure", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 8),
                              const Text("Live Party Rooms", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text("Connect with friends & explore your network", style: TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 2. Sub-tab Bar: Recently | Following | Managed (Image 4 & 5)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildRelatedSubTabItem(0, "Recently"),
                    _buildSubTabDivider(),
                    _buildRelatedSubTabItem(1, "Following"),
                    _buildSubTabDivider(),
                    _buildRelatedSubTabItem(2, "Managed"),
                  ],
                ),
              ),
              const Divider(color: Color(0xFFEEEEEE), height: 1),
              const SizedBox(height: 12),

              // 3. Sub-tab Content
              _buildRelatedSubTabContent(),
              const SizedBox(height: 50),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSubTabDivider() {
    return Container(
      height: 14,
      width: 1,
      color: Colors.grey.shade300,
    );
  }

  Widget _buildRelatedSubTabItem(int index, String label) {
    bool isSelected = partyController.relatedSubTab.value == index;
    return GestureDetector(
      onTap: () => partyController.setRelatedSubTab(index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.black54,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 3,
              width: 24,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF6B48FF) : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRelatedSubTabContent() {
    int currentTab = partyController.relatedSubTab.value;
    if (currentTab == 0) {
      // 0. Recently visited rooms
      if (partyController.recentRooms.isEmpty) {
        return _buildEmptyState(
          Icons.history_rounded,
          "No Recently Visited Rooms",
          "Rooms you join will appear here for easy access.",
        );
      }
      return Column(
        children: partyController.recentRooms.map((room) => _buildRoomItem(room as Map)).toList(),
      );
    } else if (currentTab == 1) {
      // 1. Following hosts' rooms
      if (partyController.followingRooms.isEmpty) {
        return _buildEmptyState(
          Icons.person_add_alt_1_rounded,
          "No Following Live Rooms",
          "Follow hosts to see their live rooms right here!",
        );
      }
      return Column(
        children: partyController.followingRooms.map((room) => _buildRoomItem(room as Map)).toList(),
      );
    } else {
      // 2. Managed - Shows BOTH rooms where the user is assigned as Admin/Owner (with Manage action)
      //    AND users assigned as admins in rooms owned by the current user
      if (partyController.isManagedLoading.value) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: CircularProgressIndicator(color: Color(0xFF6B48FF)),
          ),
        );
      }

      if (partyController.managedRooms.isEmpty && partyController.managedAdmins.isEmpty) {
        return _buildEmptyState(
          Icons.shield_outlined,
          "No Managed Rooms or Admins Yet",
          "Any room where you are assigned as Room Admin (or rooms you own) and their admins will appear here for quick management.",
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (partyController.managedRooms.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.admin_panel_settings_rounded, color: Color(0xFF6B48FF), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    "Rooms You Manage (${partyController.managedRooms.length})",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E1B2E)),
                  ),
                ],
              ),
            ),
            ...partyController.managedRooms.map((room) => _buildManagedRoomCard(room as Map)),
            const SizedBox(height: 16),
          ],
          if (partyController.managedAdmins.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                children: [
                  const Icon(Icons.shield_rounded, color: Color(0xFF7C4DFF), size: 18),
                  const SizedBox(width: 6),
                  Text(
                    "Your Room Admins (${partyController.managedAdmins.length})",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E1B2E)),
                  ),
                ],
              ),
            ),
            ...partyController.managedAdmins.map((admin) => _buildManagedAdminItem(admin as Map)),
          ],
        ],
      );
    }
  }

  Widget _buildManagedRoomCard(Map room) {
    final String title = (room['roomName'] ?? room['roomTitle'] ?? room['name'] ?? "Party Room").toString();
    final String roomNum = (room['roomNumber'] ?? "").toString();
    final String myRole = (room['myRole'] ?? "Room Admin").toString();
    final bool isOfficial = room['isOfficialRoom'] == true || room['isPermanentAdminRoom'] == true;
    final int viewerCount = int.tryParse((room['activeViewersCount'] ?? 0).toString()) ?? 0;
    final int seatCount = int.tryParse((room['occupiedSeatsCount'] ?? 0).toString()) ?? 0;
    final String imgUrl = _resolveImageStatic((room['roomImage'] ?? room['profileImage'] ?? "").toString());

    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF6B48FF).withOpacity(0.22), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 56,
                height: 56,
                child: imgUrl.isNotEmpty
                    ? AppAnimatedAwareNetworkImage(
                        imageUrl: imgUrl,
                        fit: BoxFit.cover,
                        errorWidget: AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
                      )
                    : AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E1B2E)),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: myRole == "Owner" ? const Color(0xFF512DA8) : const Color(0xFF00897B),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          myRole,
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (isOfficial)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "OFFICIAL 24/7",
                            style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      if (roomNum.isNotEmpty)
                        Text(
                          "ID:$roomNum",
                          style: const TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "$viewerCount watching • $seatCount on mic",
                    style: const TextStyle(color: Colors.black54, fontSize: 11),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: () => _joinRoom(room),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6B48FF),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                minimumSize: const Size(0, 34),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              child: const Text("Manage", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  // Managed Admin Item matching Image 4 & 5
  Widget _buildManagedAdminItem(Map admin) {
    String name = admin['name'] ?? admin['username'] ?? "Room Admin";
    String uniqueId = admin['uniqueId'] ?? admin['userId'] ?? admin['_id']?.toString() ?? "6a3a589";
    String imageUrl = _resolveImageStatic(admin['image'] ?? admin['profileImage']);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Admin Profile Avatar (Rounded square as in Image 4)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 58,
              height: 58,
              child: imageUrl.isNotEmpty
                  ? AppAnimatedAwareNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
                    )
                  : Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
            ),
          ),
          const SizedBox(width: 14),

          // User Name & ID (Image 4 & 5)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E1B2E),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF6B48FF).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "ID: $uniqueId",
                        style: const TextStyle(
                          color: Color(0xFF6B48FF),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Right Status / Admin Shield Icon (Image 4 & 5)
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF7C4DFF).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.shield, color: Color(0xFF7C4DFF), size: 20),
          ),
        ],
      ),
    );
  }

  // Chips: Recommend | New | Game | Music
  // ==========================================
  Widget _buildExploreTabView() {
    return Obx(() {
      if (partyController.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
      }

      // Filter rooms based on selectedCategory (exclude 24/7 official rooms, which live in the Official tab)
      String selectedCat = partyController.selectedCategory.value;
      if (selectedCat == "Official Room") {
        selectedCat = "Recommend";
      }
      List<dynamic> filteredRooms = partyController.liveUsers
          .where((r) => r['isPermanentAdminRoom'] != true && r['isOfficialRoom'] != true)
          .toList();

      if (selectedCat == "New") {
        filteredRooms.sort((a, b) {
          var aDate = a['createdAt'] ?? "";
          var bDate = b['createdAt'] ?? "";
          return bDate.toString().compareTo(aDate.toString());
        });
      } else if (selectedCat == "Game") {
        filteredRooms = filteredRooms.where((r) {
          String t = (r['roomTitle'] ?? r['name'] ?? "").toString().toLowerCase();
          String m = (r['mode'] ?? "").toString().toLowerCase();
          return t.contains("game") || t.contains("pk") || t.contains("dare") || m == "pk" || m == "truthdare" || r['game'] != null;
        }).toList();
      } else if (selectedCat == "Music") {
        filteredRooms = filteredRooms.where((r) {
          String t = (r['roomTitle'] ?? r['roomTopic'] ?? r['name'] ?? "").toString().toLowerCase();
          String m = (r['mode'] ?? "").toString().toLowerCase();
          return m == "music" || t.contains("music") || t.contains("song") || t.contains("dj");
        }).toList();
      }

      return RefreshIndicator(
        color: const Color(0xFF6B48FF),
        onRefresh: () => partyController.fetchPartyData(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(15.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Two Stacked Banners: Start Audio Room & Start Video Chat
                Column(
                  children: [
                    // Banner 1: Start Audio Room
                    GestureDetector(
                      onTap: () {
                        Get.bottomSheet(
                          RoomConfigBottomSheet(userID: userID, isAudioMode: true, isFromCreateRoom: false),
                          isScrollControlled: true,
                        );
                      },
                      child: Container(
                        height: 76,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7C4DFF), Color(0xFF651FFF), Color(0xFF311B92)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7C4DFF).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Center(
                                child: Icon(Icons.mic_rounded, color: Colors.white, size: 28),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    "Start Audio Room",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Live voice party & fun with friends",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                "Start >",
                                style: TextStyle(
                                  color: Color(0xFF651FFF),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Banner 2: Start Video Chat
                    GestureDetector(
                      onTap: () {
                        Get.bottomSheet(
                          RoomConfigBottomSheet(userID: userID, isAudioMode: false, isVideoMode: false, isFromCreateRoom: false),
                          isScrollControlled: true,
                        );
                      },
                      child: Container(
                        height: 76,
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF00B0FF), Color(0xFF0091EA), Color(0xFF0D47A1)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF00B0FF).withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Center(
                                child: Icon(Icons.video_camera_front_rounded, color: Colors.white, size: 28),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: const [
                                  Text(
                                    "Start Video Chat",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    "Face-to-face video stream & games",
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Text(
                                "Start >",
                                style: TextStyle(
                                  color: Color(0xFF0091EA),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2. Three 3D Cards (Ranking, Game, Family)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopCard3D(
                      "Ranking",
                      "Images/icon_ranking_3d.jpg",
                      [const Color(0xFFFFF9EE), const Color(0xFFFFECC8)],
                      () => Get.to(() => const RankingView()),
                    ),
                    _buildTopCard3D(
                      "Game",
                      "Images/icon_game_3d.jpg",
                      [const Color(0xFFF7F3FF), const Color(0xFFE9DCFF)],
                      () => Get.to(() => const GameView()),
                    ),
                    _buildTopCard3D(
                      "Family",
                      "Images/icon_family_3d.jpg",
                      [const Color(0xFFEEF7FF), const Color(0xFFD6ECFF)],
                      () => Get.to(() => const FamilyHubScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // 3. Category Filter Chips (Recommend, New, Game, Music)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildChip("Recommend"),
                      const SizedBox(width: 10),
                      _buildChip("New"),
                      const SizedBox(width: 10),
                      _buildChip("Game"),
                      const SizedBox(width: 10),
                      _buildChip("Music"),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 4. Active Room List
                if (filteredRooms.isEmpty)
                  _buildEmptyState(
                    Icons.live_tv_rounded,
                    "No Live Rooms in $selectedCat",
                    "Be the first to start a live room in this category!",
                  )
                else ...[
                  // Rooms before recommend users (up to 2 rooms)
                  ...filteredRooms.take(2).map((user) => _buildRoomItem(user as Map)).toList(),

                  // Recommend user in the room section (if on Recommend tab)
                  if (selectedCat == "Recommend" && partyController.recommendUsers.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        "Recommend user in the room",
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Color(0xFF1E1B2E)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 96,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: partyController.recommendUsers.length,
                        itemBuilder: (context, index) {
                          var u = partyController.recommendUsers[index];
                          return _buildRecommendUser(
                            u['name'] ?? "User",
                            u['image'] ?? "",
                            u['isLive'] == true,
                            frameId: u['currentFrame'] ?? u['frame'] ?? (u['userId'] != null && u['userId'].toString() == userID ? getstorage.read("currentFrame") : null),
                            onTap: () {
                              var activeRoom = partyController.liveUsers.firstWhereOrNull((r) =>
                                  r['userId'] == u['userId'] ||
                                  r['_id'] == u['liveStreamingId'] ||
                                  r['liveStreamingId'] == u['liveStreamingId']);
                              if (activeRoom != null) {
                                _joinRoom(activeRoom);
                              } else {
                                _joinRoom(u);
                              }
                            },
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Remaining filtered rooms
                  ...filteredRooms.skip(2).map((user) => _buildRoomItem(user as Map)).toList(),
                ],

                const SizedBox(height: 50),
              ],
            ),
          ),
        ),
      );
    });
  }

  // ==========================================
  // 3. EVENT TAB & 4. DISCOVER TAB
  // ==========================================
  Widget _buildEventTabView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const ReferEarnEventCard(),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.purple.shade100),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF6B48FF).withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.checkroom_rounded, color: Color(0xFF6B48FF), size: 28),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Dress Up Event Rewards", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(
                      "Unlock free Dress Up outfits via Events, Level-ups, and Followers in your Profile Wardrobe!",
                      style: TextStyle(color: Colors.black54, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDiscoverTabView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF00B0FF).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.explore_rounded, color: Color(0xFF00B0FF), size: 48),
          ),
          const SizedBox(height: 16),
          const Text("Discover Amazing Creators", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text("Explore trending talents and special themes.", style: TextStyle(color: Colors.black54, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildEmptyState(IconData icon, String title, String subtitle) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF6B48FF).withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: const Color(0xFF6B48FF), size: 36),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  void _joinRoom(Map user) async {
    final verified18 = await AgeVerificationDialog.ensureVerified();
    if (!verified18) return;

    // Record visited room for "Recently" subtab
    try {
      partyController.recordVisitedRoom(Map<String, dynamic>.from(user));
    } catch (_) {}

    final String extractedHostId = (user['userId'] is Map
            ? user['userId']['_id']
            : (user['userId'] ?? user['liveHostId'] ?? user['liveUserId'] ?? user['_id'] ?? "host_id"))
        .toString();

    bool isMeHost = extractedHostId == userID ||
                    (user['liveHostId'] != null && user['liveHostId'].toString() == userID) ||
                    (user['liveUserId'] != null && user['liveUserId'].toString() == userID);

    if (!isMeHost) {
      final entryRoomId = (user['_id'] ?? user['liveStreamingId'] ?? "").toString();
      final allowed = await RoomPermissionHelper.verifyRoomEntry(
        liveStreamingId: entryRoomId,
        hostId: extractedHostId,
        hostName: (user['roomName'] ?? user['roomTitle'] ?? user['name'])?.toString(),
      );
      if (!allowed) return;
    }

    // If audience viewer joins, open reels-style swipe viewer across active live rooms!
    bool matchesRoom(dynamic r, Map target) {
      if (r == null) return false;
      if (r['_id'] != null && target['_id'] != null && r['_id'].toString() == target['_id'].toString()) {
        return true;
      }
      if (r['liveStreamingId'] != null && target['liveStreamingId'] != null && r['liveStreamingId'].toString() == target['liveStreamingId'].toString()) {
        return true;
      }
      if (r['channel'] != null && target['channel'] != null && r['channel'].toString() == target['channel'].toString()) {
        return true;
      }
      // Fallback by userId ONLY if neither room has distinct room IDs
      final bool hasDistinctIds = (r['_id'] != null && target['_id'] != null) ||
          (r['liveStreamingId'] != null && target['liveStreamingId'] != null) ||
          (r['channel'] != null && target['channel'] != null);
      if (!hasDistinctIds && r['userId'] != null && target['userId'] != null && r['userId'].toString() == target['userId'].toString()) {
        return true;
      }
      return false;
    }

    final bool isAudio = user['isAudioLive'] == true ||
        user['liveType'] == 'audio' ||
        user['type'] == 2 ||
        user['isPermanentAdminRoom'] == true;
    final bool isVideoRoom = user['isVideoRoom'] == true || user['liveType'] == 'videoRoom';

    // Only allow swipe navigation across VIDEO live streams; audio streaming rooms open directly with NO swiping
    if (!isMeHost && !isAudio && partyController.liveUsers.isNotEmpty) {
      bool isVideoCandidate(dynamic r) {
        if (r is! Map) return false;
        if (r['isPermanentAdminRoom'] == true) return false;
        if (r['isAudioLive'] == true || r['liveType'] == 'audio' || r['type'] == 2) {
          return false;
        }
        return true;
      }

      List<dynamic> allRooms = partyController.liveUsers.where(isVideoCandidate).toList();
      if (!allRooms.any((r) => matchesRoom(r, user))) {
        allRooms.insert(0, user);
      }
      int initialIdx = allRooms.indexWhere((r) => matchesRoom(r, user));
      if (initialIdx < 0) initialIdx = 0;

      await Get.to(() => LiveRoomSwipeViewer(
        rooms: allRooms,
        initialIndex: initialIdx,
      ));
      partyController.fetchPartyData();
      return;
    }

    final hostNameLower = (user['name'] ?? user['hostName'] ?? "").toString().trim().toLowerCase();
    final rawRn = (user['roomName'] ?? "").toString().trim();
    final rawRt = (user['roomTitle'] ?? "").toString().trim();
    final String? effectiveTitle = (rawRn.isNotEmpty && rawRn.toLowerCase() != hostNameLower)
        ? rawRn
        : ((rawRt.isNotEmpty && rawRt.toLowerCase() != hostNameLower) ? rawRt : null);
    final String? effectiveRoomNumber = user['roomNumber']?.toString();

    if (isAudio) {
      await Get.to(() => AudioLiveScreen(
        token: user['token'] ?? "",
        liveRoomId: user['liveStreamingId'] ?? user['_id'] ?? "room_${user['name']}",
        channelName: user['channel'] ?? "room_${user['name']}",
        liveHostId: extractedHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: user['_id'] ?? "room_mongo_id",
        liveHostName: user['name'] ?? user['hostName'],
        liveHostImage: user['image'] ?? user['profileImage'] ?? user['avatar'],
        backgroundSkin: user['roomSkin'] ?? user['backgroundSkin'],
        adminId: user['adminId'],
        adminName: user['adminName'],
        adminImage: user['adminImage'],
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
        isPermanentAdminRoom: user['isPermanentAdminRoom'] == true,
        isFamilyRoom: user['isFamilyRoom'] == true,
        familyId: user['familyId']?.toString(),
        familyRoomAccess: (user['familyRoomAccess'] ?? user['roomEnterPermission'])?.toString(),
      ));
      partyController.fetchPartyData();
    } else if (isVideoRoom) {
      await Get.to(() => VideoRoomScreen(
        token: user['token'] ?? "",
        liveRoomId: user['liveStreamingId'] ?? user['_id'] ?? "room_${user['name']}",
        channelName: user['channel'] ?? "room_${user['name']}",
        liveHostId: extractedHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: user['_id'] ?? "room_mongo_id",
        liveHostName: user['name'] ?? user['hostName'],
        liveHostImage: user['image'] ?? user['profileImage'] ?? user['avatar'],
        adminId: user['adminId'],
        adminName: user['adminName'],
        adminImage: user['adminImage'],
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
      ));
      partyController.fetchPartyData();
    } else {
      await Get.to(() => LiveUserScreen(
        token: user['token'] ?? "",
        liveRoomId: user['liveStreamingId'] ?? user['_id'] ?? "room_${user['name']}",
        channelName: user['channel'] ?? "room_${user['name']}",
        liveHostId: extractedHostId,
        clientRole: isMeHost ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience,
        mongoID: user['_id'] ?? "room_mongo_id",
        isMultiLive: user['isMultiLive'] == true || user['type'] == 1,
        liveHostName: user['name'] ?? user['hostName'] ?? user['userName'],
        liveHostImage: user['profileImage'] ?? user['image'],
        roomTitle: effectiveTitle,
        roomNumber: effectiveRoomNumber,
      ));
      partyController.fetchPartyData();
    }
  }

  Widget _buildTopCard3D(String title, String assetImage, List<Color> gradientColors, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: (Get.width - 50) / 3,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradientColors[1].withOpacity(0.25),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AppMediaImage(assetImage, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title, 
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChip(String label) {
    return GestureDetector(
      onTap: () {
        partyController.setCategory(label);
      },
      child: Obx(() {
        bool isSelected = partyController.selectedCategory.value == label;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF6B48FF) : Colors.grey.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 13,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRoomItem(Map user) {
    String title = "Party Room";
    final hostNameLower = (user['name'] ?? "").toString().trim().toLowerCase();
    if (user['roomName'] != null && user['roomName'].toString().trim().isNotEmpty && user['roomName'].toString().trim().toLowerCase() != hostNameLower) {
      title = user['roomName'].toString().trim();
    } else if (user['roomTitle'] != null && user['roomTitle'].toString().trim().isNotEmpty && user['roomTitle'].toString().trim().toLowerCase() != hostNameLower) {
      title = user['roomTitle'].toString().trim();
    } else if (user['roomName'] != null && user['roomName'].toString().trim().isNotEmpty) {
      title = user['roomName'].toString().trim();
    }

    int viewCount = 1;
    if (user['view'] != null) {
      viewCount = int.tryParse(user['view'].toString()) ?? 1;
    } else if (user['totalViews'] != null) {
      viewCount = int.tryParse(user['totalViews'].toString()) ?? 1;
    } else if (user['totalUser'] is List) {
      viewCount = user['totalUser'].length;
    }
    if (viewCount <= 0) viewCount = 1;

    String imageUrl = (user['roomImage'] != null && user['roomImage'].toString().trim().isNotEmpty)
        ? _resolveImageStatic(user['roomImage'])
        : "";
    bool isAudio = (user['isAudioLive'] == true || user['liveType'] == 'audio' || user['type'] == 2);
    bool isVideoRoom = (user['isVideoRoom'] == true || user['liveType'] == 'videoRoom');
    bool isGame = title.toLowerCase().contains("rush") || title.toLowerCase().contains("game") || user['game'] != null;

    return GestureDetector(
      onTap: () => _joinRoom(user),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Thumbnail with Room Image
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 62,
                height: 62,
                child: imageUrl.isNotEmpty
                    ? AppAnimatedAwareNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: isGame
                            ? AppMediaImage("Images/icon_gift_emerald_box.jpg", fit: BoxFit.cover)
                            : AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
                      )
                    : (isGame
                        ? AppMediaImage("Images/icon_gift_emerald_box.jpg", fit: BoxFit.cover)
                        : AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover)),
              ),
            ),
            const SizedBox(width: 12),

            // Middle: Title & Badges
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E1B2E),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFFA000), Color(0xFFFF6F00)]),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.star, color: Colors.white, size: 10),
                            const SizedBox(width: 2),
                            Text(
                              isGame ? "Lv.5" : "Lv.${user['level'] ?? 1}",
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)]),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isAudio ? "Audio" : (isVideoRoom ? "Video" : (isGame ? "Game" : "Live")),
                          style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (user['isPermanentAdminRoom'] == true) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade700,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "24/7 LIVE",
                            style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ] else if (user['isFamilyRoom'] == true) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: ((user['familyRoomAccess'] ?? user['roomEnterPermission'] ?? 'Family Only').toString().toLowerCase() == 'family only')
                                ? const Color(0xFF4527A0)
                                : const Color(0xFF00897B),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ((user['familyRoomAccess'] ?? user['roomEnterPermission'] ?? 'Family Only').toString().toLowerCase() == 'family only')
                                ? "FAMILY • 🔒 Members"
                                : "FAMILY • 🌐 Any Users",
                            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Right: Audience Count & Animated Equalizer (Image 1)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people_alt_rounded, size: 15, color: Color(0xFF7C4DFF)),
                    const SizedBox(width: 4),
                    Text(
                      "$viewCount",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF7C4DFF),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                isAudio
                    ? const LiveWaveEqualizer()
                    : (isGame
                        ? const Icon(Icons.music_note, size: 18, color: Color(0xFF29B6F6))
                        : const Icon(Icons.videocam_rounded, size: 18, color: Color(0xFFFF4081))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendUser(String name, String imageUrl, bool isLive, {dynamic frameId, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            AvatarFrameWidget(
              imageUrl: _resolveImageStatic(imageUrl),
              size: 48,
              frameId: frameId,
              showLiveBadge: isLive,
              placeholder: Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 68,
              child: Text(
                name, 
                style: const TextStyle(fontSize: 12, color: Colors.black87, fontWeight: FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LiveWaveEqualizer extends StatefulWidget {
  const LiveWaveEqualizer({Key? key}) : super(key: key);

  @override
  State<LiveWaveEqualizer> createState() => _LiveWaveEqualizerState();
}

class _LiveWaveEqualizerState extends State<LiveWaveEqualizer>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final v = _animController.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              width: 2.5,
              height: 6 + (v * 10),
              decoration: BoxDecoration(
                color: const Color(0xFF00B0FF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 2.5,
              height: 16 - (v * 10),
              decoration: BoxDecoration(
                color: const Color(0xFF00B0FF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 2.5,
              height: 8 + (v * 8),
              decoration: BoxDecoration(
                color: const Color(0xFF00B0FF),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        );
      },
    );
  }
}

