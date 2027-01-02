import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/family_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/API_Models/family_model.dart';
import 'CreateFamilyView.dart';
import 'package:cached_network_image/cached_network_image.dart';

class FamilyView extends StatefulWidget {
  const FamilyView({Key? key}) : super(key: key);

  @override
  State<FamilyView> createState() => _FamilyViewState();
}

class _FamilyViewState extends State<FamilyView> {
  final FamilyController controller = Get.put(FamilyController());
  List<Map<String, dynamic>> _familyRooms = [];
  bool _isLoadingRooms = false;
  bool _isStartingRoom = false;

  @override
  void initState() {
    super.initState();
    _fetchFamilyRooms();
  }

  Future<void> _fetchFamilyRooms() async {
    if (userID.isEmpty) return;
    if (mounted) setState(() => _isLoadingRooms = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}family/my?userId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["family"] is Map) {
          final fam = data["family"];
          final List<Map<String, dynamic>> rooms = [];
          final seenIds = <String>{};
          if (fam["liveRoom"] is Map) {
            final lr = Map<String, dynamic>.from(fam["liveRoom"]);
            final id = (lr["_id"] ?? lr["liveStreamingId"] ?? "").toString();
            if (id.isNotEmpty) seenIds.add(id);
            rooms.add(lr);
          }
          if (fam["liveRooms"] is List) {
            for (final item in fam["liveRooms"]) {
              if (item is Map) {
                final lr = Map<String, dynamic>.from(item);
                final id = (lr["_id"] ?? lr["liveStreamingId"] ?? "").toString();
                if (id.isEmpty || seenIds.add(id)) {
                  rooms.add(lr);
                }
              }
            }
          }
          if (mounted) setState(() => _familyRooms = rooms);
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoadingRooms = false);
  }

  Future<void> _startOrOpenFamilyRoom(Family family) async {
    if (_isStartingRoom) return;
    setState(() => _isStartingRoom = true);
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}family/toggleRoomAccess"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "userId": userID,
          "familyId": family.id,
          "accessMode": "Family Only",
          "createIfMissing": true,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["liveRoom"] is Map) {
          final room = Map<String, dynamic>.from(data["liveRoom"]);
          await _fetchFamilyRooms();
          await _joinFamilyRoom(family, room);
          return;
        }
      }
      Fluttertoast.showToast(msg: "Unable to start Family Audio Room");
    } catch (_) {
      Fluttertoast.showToast(msg: "Network error starting Family Audio Room");
    } finally {
      if (mounted) setState(() => _isStartingRoom = false);
    }
  }

  Future<void> _joinFamilyRoom(Family family, Map<String, dynamic> liveRoom) async {
    final roomImg = (liveRoom["roomImage"] ?? family.image ?? "").toString();
    final hostImg = (liveRoom["profileImage"] ?? family.image ?? "").toString();
    globalRoomManager.setRoomImage(roomImg, hostImg: hostImg);

    await Get.to(() => AudioLiveScreen(
          token: (liveRoom["token"] ?? "").toString(),
          liveRoomId: (liveRoom["liveStreamingId"] ?? liveRoom["_id"] ?? "").toString(),
          channelName: (liveRoom["channel"] ?? liveRoom["liveStreamingId"] ?? liveRoom["_id"] ?? "").toString(),
          liveHostId: (liveRoom["userId"] ?? family.ownerId ?? userID).toString(),
          clientRole: ClientRoleType.clientRoleAudience,
          mongoID: (liveRoom["_id"] ?? "").toString(),
          liveHostName: (liveRoom["roomName"] ?? family.name ?? "Family Audio Room").toString(),
          liveHostImage: roomImg.isNotEmpty ? roomImg : hostImg,
          backgroundSkin: (liveRoom["roomSkin"] ?? "Party").toString(),
          roomTitle: (liveRoom["roomName"] ?? "${family.name ?? 'Family'} Audio Room").toString(),
          roomNumber: liveRoom["roomNumber"]?.toString(),
          isFamilyRoom: true,
          familyId: family.id,
          familyRoomAccess: (liveRoom["familyRoomAccess"] ?? liveRoom["roomEnterPermission"] ?? "Family Only").toString(),
        ));
    _fetchFamilyRooms();
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Family Community",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
        centerTitle: true,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.myFamily.value == null) {
          return const Center(child: CircularProgressIndicator(color: ThemeColor.pink));
        }

        if (controller.myFamily.value != null) {
          return _buildMyFamilyDashboard(controller.myFamily.value!);
        } else {
          return _buildNoFamilyView(controller);
        }
      }),
      bottomNavigationBar: Obx(() {
        if (controller.myFamily.value == null) {
          return SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              color: const Color(0xFF0F172A),
              child: ElevatedButton(
                onPressed: () => Get.to(() => const CreateFamilyView()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColor.pink,
                  minimumSize: const Size(double.infinity, 55),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  elevation: 10,
                  shadowColor: ThemeColor.pink.withOpacity(0.4),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                     Icon(Icons.add_circle_outline, color: Colors.white),
                     SizedBox(width: 10),
                     Flexible(child: Text("Create My Family (30 Diamonds)", overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontFamily: 'abold', color: Colors.white))),
                  ],
                ),
              ),
            ),
          );
        }
        return const SizedBox.shrink();
      }),
    );
  }

  Widget _buildNoFamilyView(FamilyController controller) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 30),
          _buildHeroSection(),
          const SizedBox(height: 40),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Discover Families", style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold')),
                TextButton(onPressed: () => controller.fetchAllFamilies(), child: const Text("Refresh", style: TextStyle(color: ThemeColor.pink))),
              ],
            ),
          ),
          const SizedBox(height: 15),
          if (controller.allFamilies.isEmpty)
             const Padding(
               padding: EdgeInsets.only(top: 50),
               child: Text("No families found yet. Be the first!", style: TextStyle(color: Colors.white54)),
             )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: controller.allFamilies.length,
              itemBuilder: (context, index) => _buildFamilyListItem(controller.allFamilies[index], controller),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(30),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)]),
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: Colors.white10),
          boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: const Offset(0, 10))],
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: ThemeColor.pink.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.groups_rounded, color: ThemeColor.pink, size: 60),
            ),
            const SizedBox(height: 20),
            const Text("Stronger Together", style: TextStyle(color: Colors.white, fontSize: 24, fontFamily: 'abold')),
            const SizedBox(height: 12),
            const Text(
              "Join or create a family to earn rewards, compete in battles, and build your own legacy on Chat All U Can.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, fontSize: 14, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFamilyListItem(Family family, FamilyController controller) {
    final resolvedImg = Constant.resolveImage(family.image);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: resolvedImg.isNotEmpty
                ? CachedNetworkImage(imageUrl: resolvedImg, height: 60, width: 60, fit: BoxFit.cover)
                : Container(color: Colors.white10, height: 60, width: 60, child: const Icon(Icons.people, color: Colors.white38)),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(family.name ?? "Strong Family", style: const TextStyle(color: Colors.white, fontSize: 17, fontFamily: 'abold')),
                const SizedBox(height: 4),
                Text("${family.members?.length ?? 0} Members • Lvl ${family.level ?? 1}", style: const TextStyle(color: ThemeColor.pink, fontSize: 13)),
                const SizedBox(height: 2),
                Text(family.bio ?? "The best family on Chat All U Can!", maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white38, fontSize: 12)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: (family.id == null || family.id!.isEmpty) ? null : () => controller.joinFamily(family.id!),
            style: ElevatedButton.styleFrom(
              backgroundColor: ThemeColor.pink.withOpacity(0.1),
              foregroundColor: ThemeColor.pink,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: ThemeColor.pink.withOpacity(0.3)),
              ),
            ),
            child: const Text("Join", style: TextStyle(fontFamily: 'abold')),
          ),
        ],
      ),
    );
  }

  Widget _buildMyFamilyDashboard(Family family) {
    bool isOwner = family.ownerId == userID;
    final resolvedImg = Constant.resolveImage(family.image);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: [
          const SizedBox(height: 20),
          // Family Info Card
          Container(
             margin: const EdgeInsets.symmetric(horizontal: 20),
             padding: const EdgeInsets.all(25),
             decoration: BoxDecoration(
               gradient: const LinearGradient(colors: [ThemeColor.pink, Colors.purpleAccent]),
               borderRadius: BorderRadius.circular(30),
               boxShadow: [BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
             ),
             child: Column(
               children: [
                 ClipRRect(
                   borderRadius: BorderRadius.circular(20),
                   child: resolvedImg.isNotEmpty
                       ? CachedNetworkImage(imageUrl: resolvedImg, height: 100, width: 100, fit: BoxFit.cover)
                       : Container(color: Colors.white24, height: 100, width: 100, child: const Icon(Icons.groups, color: Colors.white, size: 50)),
                 ),
                 const SizedBox(height: 15),
                 Text(family.name ?? "My Family", style: const TextStyle(color: Colors.white, fontSize: 24, fontFamily: 'abold')),
                 const SizedBox(height: 8),
                 Text(family.bio ?? "Together we are stronger!", textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 14)),
                 const SizedBox(height: 20),
                 Row(
                   mainAxisAlignment: MainAxisAlignment.center,
                   children: [
                     _badgeInfo("LVL ${family.level ?? 1}"),
                     const SizedBox(width: 15),
                     _badgeInfo("${family.members?.length ?? 0} MEMBERS"),
                   ],
                 )
               ],
             ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Family Audio Rooms", style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold')),
                if (_isLoadingRooms)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: ThemeColor.pink, strokeWidth: 2),
                  )
                else
                  TextButton.icon(
                    onPressed: _isStartingRoom ? null : () => _startOrOpenFamilyRoom(family),
                    icon: const Icon(Icons.mic_rounded, color: ThemeColor.pink, size: 18),
                    label: Text(
                      _isStartingRoom ? "Starting..." : "Start Room",
                      style: const TextStyle(color: ThemeColor.pink, fontFamily: 'abold'),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (_familyRooms.isEmpty && !_isLoadingRooms)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white10),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: ThemeColor.pink.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.mic_rounded, color: ThemeColor.pink, size: 24),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "No active family room right now. Start one for your family!",
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _isStartingRoom ? null : () => _startOrOpenFamilyRoom(family),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThemeColor.pink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text("Start", style: TextStyle(fontFamily: 'abold')),
                  ),
                ],
              ),
            )
          else
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _familyRooms.length,
              itemBuilder: (context, idx) {
                final lr = _familyRooms[idx];
                final roomName = (lr["roomName"] ?? "${family.name ?? 'Family'} Audio Room").toString();
                final access = (lr["familyRoomAccess"] ?? lr["roomEnterPermission"] ?? "Family Only").toString();
                final isFamOnly = access.toLowerCase() == "family only";
                final roomThumb = Constant.resolveImage((lr["roomImage"] ?? family.image ?? "").toString());
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E293B),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: ThemeColor.pink.withOpacity(0.35)),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: roomThumb.isNotEmpty
                            ? CachedNetworkImage(imageUrl: roomThumb, width: 48, height: 48, fit: BoxFit.cover)
                            : Container(
                                width: 48,
                                height: 48,
                                color: ThemeColor.pink.withOpacity(0.2),
                                child: const Icon(Icons.mic_rounded, color: ThemeColor.pink),
                              ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              roomName,
                              style: const TextStyle(color: Colors.white, fontSize: 15, fontFamily: 'abold'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              isFamOnly ? "🔒 Family Members Only" : "🌐 Open to Any Users",
                              style: TextStyle(
                                color: isFamOnly ? Colors.amberAccent : Colors.tealAccent,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () => _joinFamilyRoom(family, lr),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ThemeColor.pink,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text("Join", style: TextStyle(fontFamily: 'abold')),
                      ),
                    ],
                  ),
                );
              },
            ),

          const SizedBox(height: 28),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 25),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text("Family Members", style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold')),
            ),
          ),
          const SizedBox(height: 15),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: family.members?.length ?? 0,
            itemBuilder: (context, index) {
              final member = family.members![index];
              final memberImg = Constant.resolveImage(member.profileImage);
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 25, vertical: 5),
                leading: CircleAvatar(
                  radius: 25,
                  backgroundColor: Colors.white12,
                  backgroundImage: memberImg.isNotEmpty ? NetworkImage(memberImg) : null,
                  child: memberImg.isEmpty ? const Icon(Icons.person, color: Colors.white54) : null,
                ),
                title: Text(member.name ?? "User", style: const TextStyle(color: Colors.white, fontFamily: 'abold')),
                subtitle: Text(member.role?.toUpperCase() ?? "MEMBER", style: TextStyle(color: member.role == "owner" ? ThemeColor.pink : Colors.white54, fontSize: 11, letterSpacing: 1)),
                trailing: isOwner && member.userId != userID 
                    ? IconButton(
                        icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: const Color(0xFF1E293B),
                              title: const Text("Kick Member", style: TextStyle(color: Colors.white)),
                              content: Text(
                                "Remove ${member.name ?? 'this member'} from the family?",
                                style: const TextStyle(color: Colors.white70),
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx),
                                  child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                                ),
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(ctx);
                                    try {
                                      final res = await http.post(
                                        Uri.parse("${Constant.BASE_URL}family/kick"),
                                        headers: AuthHeaders.headers(json: true),
                                        body: jsonEncode({
                                          'familyId': family.id,
                                          'memberId': member.userId,
                                          'userId': userID,
                                        }),
                                      );
                                      final data = jsonDecode(res.body);
                                      if (res.statusCode == 200 && data["status"] == true) {
                                        Fluttertoast.showToast(msg: data["message"] ?? "Member removed");
                                        if (Get.isRegistered<FamilyController>()) {
                                          Get.find<FamilyController>().fetchMyFamily();
                                        }
                                      } else {
                                        Fluttertoast.showToast(msg: data["message"] ?? "Failed to remove member");
                                      }
                                    } catch (_) {
                                      Fluttertoast.showToast(msg: "Failed to remove member");
                                    }
                                  },
                                  child: const Text("Kick", style: TextStyle(color: Colors.redAccent)),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                    : null,
              );
            },
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _badgeInfo(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: const TextStyle(color: Colors.white, fontSize: 11, fontFamily: 'abold')),
    );
  }
}
