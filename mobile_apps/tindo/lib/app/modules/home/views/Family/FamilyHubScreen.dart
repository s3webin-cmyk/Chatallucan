import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'CreateFamilyIntroScreen.dart';

class FamilyHubScreen extends StatefulWidget {
  const FamilyHubScreen({Key? key}) : super(key: key);

  @override
  State<FamilyHubScreen> createState() => _FamilyHubScreenState();
}

class _FamilyHubScreenState extends State<FamilyHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isLoadingMyFamily = true;
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _families = [];
  Map<String, dynamic>? _myFamily;
  String _selectedCountry = "India";
  String _currentTab = "hot"; // "my", "hot", "new"

  final List<Map<String, String>> _countries = [
    {"name": "India", "flag": "🇮🇳"},
    {"name": "Saudi Arabia", "flag": "🇸🇦"},
    {"name": "United Arab Emirates", "flag": "🇦🇪"},
    {"name": "Pakistan", "flag": "🇵🇰"},
    {"name": "Bangladesh", "flag": "🇧🇩"},
    {"name": "All", "flag": "🌐"},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: 1);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index == 0) _currentTab = "my";
        if (_tabController.index == 1) _currentTab = "hot";
        if (_tabController.index == 2) _currentTab = "new";
        if (_tabController.index == 0) {
          _fetchMyFamily();
        } else {
          _fetchFamilies();
        }
      }
    });
    _refreshAll();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _refreshAll() async {
    await Future.wait([_fetchMyFamily(), _fetchFamilies()]);
  }

  Future<void> _fetchMyFamily() async {
    if (userID.isEmpty) {
      if (mounted) setState(() => _isLoadingMyFamily = false);
      return;
    }
    if (mounted) setState(() => _isLoadingMyFamily = true);
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}family/my?userId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            _myFamily = (data["status"] == true && data["family"] is Map)
                ? Map<String, dynamic>.from(data["family"])
                : null;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching my family: $e");
    }
    if (mounted) setState(() => _isLoadingMyFamily = false);
  }

  Future<void> _fetchFamilies() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final typeParam = _currentTab == "new" ? "new" : "hot";
      final countryParam = _selectedCountry == "All" ? "" : "&country=$_selectedCountry";
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}family/all?type=$typeParam$countryParam"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && mounted) {
          setState(() {
            _families = data["families"] ?? [];
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching families: $e");
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _joinFamily(String familyId, String familyName, {bool switchFamily = false}) async {
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}family/join"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userID,
          "familyId": familyId,
          "switchFamily": switchFamily,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: data["message"] ?? "Joined $familyName!",
            backgroundColor: Colors.green,
            textColor: Colors.white,
          );
          await _refreshAll();
          if (mounted) _tabController.animateTo(0);
        } else if (data["alreadyInOtherFamily"] == true) {
          final oldName = (data["currentFamilyName"] ?? "your current family").toString();
          _confirmSwitchFamily(oldName, familyId, familyName);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to join");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error joining family");
    }
  }

  void _confirmSwitchFamily(String oldName, String newId, String newName) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("Switch Family?", style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          "You are currently a member of \"$oldName\". Would you like to leave it and join \"$newName\"?",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              _tabController.animateTo(0);
            },
            child: const Text("View My Family"),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              _joinFamily(newId, newName, switchFamily: true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF7C4DFF),
              foregroundColor: Colors.white,
            ),
            child: const Text("Switch Family"),
          ),
        ],
      ),
    );
  }

  Future<void> _leaveCurrentFamily() async {
    final famName = (_myFamily?["name"] ?? "this family").toString();
    final confirm = await Get.dialog<bool>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("Leave Family?"),
        content: Text("Are you sure you want to leave \"$famName\"?"),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () => Get.back(result: true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
            child: const Text("Leave"),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}family/leave"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({"userId": userID, "familyId": _myFamily?["_id"]}),
      );
      final data = jsonDecode(res.body);
      Fluttertoast.showToast(msg: data["message"] ?? "Left family");
      await _refreshAll();
    } catch (_) {
      Fluttertoast.showToast(msg: "Unable to leave family");
    }
  }

  Future<void> _showFamilyGroupSheet(String familyId) async {
    Get.bottomSheet(
      FutureBuilder<http.Response>(
        future: http.get(
          Uri.parse("${Constant.BASE_URL}family/details?familyId=$familyId"),
          headers: {"key": Constant.SECRET_KEY},
        ),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return Container(
              height: 360,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF))),
            );
          }
          Map<String, dynamic>? fam;
          try {
            final parsed = jsonDecode(snapshot.data!.body);
            if (parsed["status"] == true && parsed["family"] is Map) {
              fam = Map<String, dynamic>.from(parsed["family"]);
            }
          } catch (_) {}

          if (fam == null) {
            return Container(
              height: 220,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: const Center(child: Text("Could not load family group")),
            );
          }

          return Container(
            height: Get.height * 0.72,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: _buildFamilyGroupBody(fam, isModal: true),
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Future<Map<String, dynamic>?> _createOrFetchFamilyRoom(Map<String, dynamic> fam) async {
    final famId = (fam["_id"] ?? "").toString();
    if (famId.isEmpty) return null;
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}family/toggleRoomAccess"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userID,
          "familyId": famId,
          "accessMode": (fam["roomAccessMode"] ?? "Family Only").toString(),
          "createIfMissing": true,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["liveRoom"] is Map) {
          return Map<String, dynamic>.from(data["liveRoom"]);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _openFamilyAudioRoom(
    Map<String, dynamic> fam, {
    bool isModal = false,
    Map<String, dynamic>? specificRoom,
  }) async {
    final famId = (fam["_id"] ?? "").toString();
    Map<String, dynamic>? liveRoom = specificRoom ??
        (fam["liveRoom"] is Map ? Map<String, dynamic>.from(fam["liveRoom"]) : null);

    if (liveRoom == null && famId.isNotEmpty) {
      try {
        final res = await http.get(
          Uri.parse("${Constant.BASE_URL}family/details?familyId=$famId"),
          headers: {"key": Constant.SECRET_KEY},
        );
        if (res.statusCode == 200) {
          final parsed = jsonDecode(res.body);
          if (parsed["status"] == true && parsed["family"] is Map && parsed["family"]["liveRoom"] is Map) {
            liveRoom = Map<String, dynamic>.from(parsed["family"]["liveRoom"]);
          }
        }
      } catch (_) {}
    }

    final isMember = _myFamily != null && (_myFamily!["_id"] ?? "").toString() == famId;
    if (liveRoom == null && isMember) {
      liveRoom = await _createOrFetchFamilyRoom(fam);
    }

    if (liveRoom == null) {
      Fluttertoast.showToast(msg: "No active Family Audio Room found.");
      return;
    }

    final access = (liveRoom["familyRoomAccess"] ?? liveRoom["roomEnterPermission"] ?? "Family Only").toString();
    if (access.toLowerCase() == "family only" && !isMember && !isAppAdmin.value) {
      Fluttertoast.showToast(
        msg: "Only members of \"${fam["name"]}\" can join while set to Family Only!",
        backgroundColor: Colors.deepOrange,
        textColor: Colors.white,
      );
      return;
    }

    final roomImg = (liveRoom["roomImage"] ?? fam["image"] ?? "").toString();
    final hostImg = (liveRoom["profileImage"] ?? fam["image"] ?? "").toString();
    globalRoomManager.setRoomImage(roomImg, hostImg: hostImg);

    if (isModal) Get.back();
    await Get.to(() => AudioLiveScreen(
          token: (liveRoom!["token"] ?? "").toString(),
          liveRoomId: (liveRoom["liveStreamingId"] ?? liveRoom["_id"] ?? "").toString(),
          channelName: (liveRoom["channel"] ?? liveRoom["liveStreamingId"] ?? liveRoom["_id"] ?? "").toString(),
          liveHostId: (liveRoom["userId"] ?? fam["ownerId"]?["_id"] ?? "").toString(),
          clientRole: ClientRoleType.clientRoleAudience,
          mongoID: (liveRoom["_id"] ?? "").toString(),
          liveHostName: (liveRoom["roomName"] ?? fam["name"] ?? "Family Audio Room").toString(),
          liveHostImage: roomImg.isNotEmpty ? roomImg : hostImg,
          backgroundSkin: (liveRoom["roomSkin"] ?? "Party").toString(),
          roomTitle: (liveRoom["roomName"] ?? "${fam["name"]} Audio Room").toString(),
          roomNumber: liveRoom["roomNumber"]?.toString(),
          isFamilyRoom: true,
          familyId: famId,
          familyRoomAccess: access,
        ));
    _refreshAll();
  }

  Future<void> _toggleFamilyRoomAccess(Map<String, dynamic> fam, String targetMode) async {
    final famId = (fam["_id"] ?? "").toString();
    final liveRoom = fam["liveRoom"] is Map ? fam["liveRoom"] as Map : null;
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}family/toggleRoomAccess"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "userId": userID,
          "familyId": famId,
          "liveStreamingId": liveRoom?["_id"]?.toString() ?? "",
          "accessMode": targetMode,
        }),
      );
      final data = jsonDecode(res.body);
      if (data["status"] == true) {
        Fluttertoast.showToast(
          msg: data["message"] ?? "Room access updated",
          backgroundColor: Colors.green,
          textColor: Colors.white,
        );
        await _refreshAll();
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Unable to update room access");
      }
    } catch (_) {
      Fluttertoast.showToast(msg: "Network error toggling room access");
    }
  }

  List<Widget> _buildFamilyRoomsCards(
    Map<String, dynamic> fam,
    String famName,
    bool iAmMember, {
    bool isModal = false,
  }) {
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

    if (rooms.isEmpty) {
      if (!iAmMember) return [];
      return [
        Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF3E8FF),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFD8B4FE)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF7C4DFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Family Audio Room",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                    ),
                    Text(
                      "Start an audio room for your family members",
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ),
              ElevatedButton.icon(
                onPressed: () => _openFamilyAudioRoom(fam, isModal: isModal),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: const Text("Start Room", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7C4DFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ];
    }

    return rooms.map((lr) {
      final access = (lr["familyRoomAccess"] ?? lr["roomEnterPermission"] ?? fam["roomAccessMode"] ?? "Family Only").toString();
      final bool isFamOnly = access.toLowerCase() == "family only";
      return Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF3E8FF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFD8B4FE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C4DFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.mic_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (lr["roomName"] ?? "$famName Audio Room").toString(),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        isFamOnly ? "🔒 Family Members Only" : "🌐 Open to Any Users",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isFamOnly ? const Color(0xFF6B21A8) : Colors.teal.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => _openFamilyAudioRoom(fam, isModal: isModal, specificRoom: lr),
                  icon: const Icon(Icons.headset_mic_rounded, size: 15),
                  label: const Text("Join Room", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C4DFF),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
            if (iAmMember) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _toggleFamilyRoomAccess(fam, "Family Only"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: isFamOnly ? const Color(0xFF6B21A8) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF6B21A8)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "🔒 Family Members Only",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isFamOnly ? Colors.white : const Color(0xFF6B21A8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _toggleFamilyRoomAccess(fam, "Any Users"),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        decoration: BoxDecoration(
                          color: !isFamOnly ? const Color(0xFF00897B) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF00897B)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          "🌐 Any Users",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: !isFamOnly ? Colors.white : const Color(0xFF00897B),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    }).toList();
  }

  Widget _buildFamilyGroupBody(Map<String, dynamic> fam, {bool isModal = false}) {
    final String famId = (fam["_id"] ?? "").toString();
    final String famName = (fam["name"] ?? "Family Group").toString();
    final String famImg = Constant.resolveImage(fam["image"]?.toString());
    final String famBio = (fam["announcement"] ?? fam["bio"] ?? "Stronger together!").toString();
    final int famLevel = int.tryParse((fam["level"] ?? 1).toString()) ?? 1;
    final List<dynamic> members = (fam["members"] is List) ? List.from(fam["members"]) : [];
    final bool iAmMember = _myFamily != null && (_myFamily!["_id"] ?? "").toString() == famId;
    final String shortFamId = formatNumericId(famId);

    return Column(
      children: [
        if (isModal)
          Container(
            margin: const EdgeInsets.only(top: 10, bottom: 6),
            width: 42,
            height: 4,
            decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(4)),
          ),
        // Header Group Card
        Container(
          margin: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFFAB47BC)]),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF7C4DFF).withOpacity(0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 60,
                  height: 60,
                  color: Colors.white24,
                  child: famImg.isNotEmpty
                      ? CachedNetworkImage(imageUrl: famImg, fit: BoxFit.cover)
                      : const Center(child: Text("🏡", style: TextStyle(fontSize: 28))),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      famName,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: shortFamId));
                        Fluttertoast.showToast(msg: "Family ID $shortFamId copied!");
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text("Group ID: $shortFamId", style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          const SizedBox(width: 4),
                          const Icon(Icons.copy, color: Colors.white70, size: 11),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      famBio,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
                          child: Text("Lv.$famLevel", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
                          child: Text("${members.length} Members", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (iAmMember)
                TextButton(
                  onPressed: () {
                    if (isModal) Get.back();
                    _leaveCurrentFamily();
                  },
                  style: TextButton.styleFrom(
                    backgroundColor: Colors.white24,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("Leave", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                )
              else
                ElevatedButton(
                  onPressed: () {
                    if (isModal) Get.back();
                    _joinFamily(famId, famName);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF7C4DFF),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text("Join", style: TextStyle(fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),

        // Dedicated Family Audio Room Cards (active rooms or Start Room for members)
        ..._buildFamilyRoomsCards(fam, famName, iAmMember, isModal: isModal),

        // Members Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Row(
            children: [
              const Icon(Icons.groups_rounded, color: Color(0xFF7C4DFF), size: 20),
              const SizedBox(width: 6),
              Text(
                "Family Group Users (${members.length})",
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
            ],
          ),
        ),

        Expanded(
          child: members.isEmpty
              ? const Center(child: Text("No members in this group yet.", style: TextStyle(color: Colors.black45)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                  itemCount: members.length,
                  itemBuilder: (context, idx) {
                    final rawMember = members[idx];
                    if (rawMember is! Map) return const SizedBox.shrink();
                    final userObj = rawMember["userId"] is Map
                        ? Map<String, dynamic>.from(rawMember["userId"])
                        : <String, dynamic>{"_id": rawMember["userId"]?.toString()};
                    final mId = (userObj["_id"] ?? "").toString();
                    final mName = (userObj["name"] ?? rawMember["name"] ?? "Member").toString();
                    final mImg = Constant.resolveImage((userObj["profileImage"] ?? userObj["image"])?.toString());
                    final mRole = (rawMember["role"] ?? "member").toString().toUpperCase();
                    final mUnique = formatNumericId(mId, preferredNumeric: userObj["uniqueId"]?.toString());
                    final mLevel = int.tryParse((userObj["level"] ?? 1).toString()) ?? 1;

                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: ListTile(
                        onTap: () {
                          if (mId.isNotEmpty && mId != userID) {
                            Get.to(() => SecondUserProfileView(userID: mId));
                          }
                        },
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: Colors.purple.shade50,
                          child: mImg.isNotEmpty
                              ? ClipOval(
                                  child: CachedNetworkImage(
                                    imageUrl: mImg,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.cover,
                                    errorWidget: (_, __, ___) => const Icon(Icons.person, color: Colors.black45),
                                  ),
                                )
                              : const Icon(Icons.person, color: Colors.black45),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                mName,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: mRole == "OWNER" ? const Color(0xFFFFD700) : const Color(0xFFEDE9FE),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                mRole == "OWNER" ? "LEADER" : "MEMBER",
                                style: TextStyle(
                                  color: mRole == "OWNER" ? Colors.black87 : const Color(0xFF7C4DFF),
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          "ID: $mUnique • Lv.$mLevel",
                          style: const TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                        trailing: const Icon(Icons.chevron_right, color: Colors.black38),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim().toLowerCase();
    final filteredFamilies = query.isEmpty
        ? _families
        : _families.where((f) {
            final name = (f["name"] ?? "").toString().toLowerCase();
            return name.contains(query);
          }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade100),
            child: const Icon(Icons.arrow_back, color: Colors.black87, size: 20),
          ),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Family",
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_showSearch ? Icons.close : Icons.search, color: Colors.black87, size: 22),
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) _searchController.clear();
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: Colors.black87, size: 22),
            onPressed: () => Get.to(() => const CreateFamilyIntroScreen()),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(_showSearch ? 96 : 46),
          child: Column(
            children: [
              TabBar(
                controller: _tabController,
                indicatorColor: const Color(0xFF7C4DFF),
                indicatorWeight: 3,
                indicatorSize: TabBarIndicatorSize.label,
                labelColor: Colors.black87,
                unselectedLabelColor: Colors.black45,
                labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                tabs: const [
                  Tab(text: "My Family"),
                  Tab(text: "Hot Family"),
                  Tab(text: "New Family"),
                ],
              ),
              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.black87, fontSize: 14),
                    cursorColor: const Color(0xFF7C4DFF),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: "Search family name...",
                      prefixIcon: const Icon(Icons.search, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 0: My Joined Family Group & Members
          RefreshIndicator(
            onRefresh: _refreshAll,
            child: _isLoadingMyFamily
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
                : _myFamily == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text("🏡", style: TextStyle(fontSize: 54)),
                              const SizedBox(height: 12),
                              const Text(
                                "You haven't joined any family yet",
                                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: Colors.black87),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                "Join an existing family or create your own to gather members together.",
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.black54, fontSize: 13),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: () => _tabController.animateTo(1),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00B0FF),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                ),
                                child: const Text("Browse Hot Families", style: TextStyle(fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildFamilyGroupBody(_myFamily!, isModal: false),
          ),

          // Tab 1 & 2: Discover Families
          _buildDiscoverTab(filteredFamilies),
          _buildDiscoverTab(filteredFamilies),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: GestureDetector(
          onTap: () => Get.to(() => const CreateFamilyIntroScreen())?.then((_) => _refreshAll()),
          child: Container(
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF7C4DFF), Color(0xFF651FFF)]),
              borderRadius: BorderRadius.circular(25),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF7C4DFF).withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, color: Colors.white, size: 20),
                SizedBox(width: 6),
                Text(
                  "Create Family",
                  style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoverTab(List<dynamic> familiesList) {
    final String? myFamId = _myFamily?["_id"]?.toString();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_myFamily != null)
          GestureDetector(
            onTap: () => _tabController.animateTo(0),
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE9FE),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF7C4DFF).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_rounded, color: Color(0xFF7C4DFF), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "My Family: ${_myFamily!['name']} (${(_myFamily!['members'] as List?)?.length ?? 1} users) — Tap to view group",
                      style: const TextStyle(color: Color(0xFF5B21B6), fontSize: 12, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: Color(0xFF7C4DFF), size: 14),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            "Countries/Regions",
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _countries.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final c = _countries[index];
              final isSelected = c["name"] == _selectedCountry;
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedCountry = c["name"]!);
                  _fetchFamilies();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF00B0FF) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Text(c["flag"]!, style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 6),
                      Text(
                        c["name"]!,
                        style: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C4DFF)))
              : familiesList.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text("🏡", style: TextStyle(fontSize: 48)),
                          SizedBox(height: 10),
                          Text(
                            "No families found in this region.\nCreate the first family!",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.black54, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _refreshAll,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 85),
                        itemCount: familiesList.length,
                        itemBuilder: (context, index) {
                          final f = familiesList[index];
                          final name = (f["name"] ?? "Family").toString();
                          final image = Constant.resolveImage(f["image"]?.toString());
                          final level = f["level"] ?? 1;
                          final count = f["memberCount"] ?? 1;
                          final max = f["maxMembers"] ?? 50;
                          final id = (f["_id"] ?? "").toString();
                          final bool isJoined = myFamId != null && myFamId == id;

                          return GestureDetector(
                            onTap: () => _showFamilyGroupSheet(id),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: isJoined ? const Color(0xFF7C4DFF) : Colors.grey.shade200,
                                  width: isJoined ? 1.5 : 1,
                                ),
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
                                    child: Container(
                                      width: 64,
                                      height: 64,
                                      color: Colors.purple.shade50,
                                      child: image.isNotEmpty
                                          ? CachedNetworkImage(
                                              imageUrl: image,
                                              fit: BoxFit.cover,
                                              errorWidget: (_, __, ___) =>
                                                  const Center(child: Text("🏡", style: TextStyle(fontSize: 28))),
                                            )
                                          : const Center(child: Text("🏡", style: TextStyle(fontSize: 28))),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black87,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: level >= 40
                                                    ? const Color(0xFFEF5350)
                                                    : const Color(0xFFAB47BC),
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                "Lv.$level",
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            const Text("🛡️ 👑", style: TextStyle(fontSize: 12)),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.people_alt_rounded, size: 14, color: Colors.black45),
                                          const SizedBox(width: 3),
                                          Text(
                                            "$count/$max",
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black54,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      GestureDetector(
                                        onTap: () {
                                          if (isJoined) {
                                            _tabController.animateTo(0);
                                          } else {
                                            _joinFamily(id, name);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: isJoined ? const Color(0xFF7C4DFF) : const Color(0xFF00B0FF),
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Text(
                                            isJoined ? "View" : "Join",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
