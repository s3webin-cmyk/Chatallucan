import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AgencyDashboardScreen extends StatefulWidget {
  const AgencyDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AgencyDashboardScreen> createState() => _AgencyDashboardScreenState();
}

class _AgencyDashboardScreenState extends State<AgencyDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool isVerifying = true;
  bool isAuthorized = false;

  Map<String, dynamic> agencyInfo = {};

  // Tab 1: My Hosts
  bool isLoadingHosts = false;
  List<dynamic> hostsList = [];
  final TextEditingController _searchController = TextEditingController();

  // Tab 2: Live Monitor
  bool isLoadingMonitor = false;
  Map<String, dynamic> monitorSummary = {};
  List<dynamic> liveHosts = [];
  List<dynamic> onlineHosts = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _verifyAgencyAccess();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _verifyAgencyAccess() async {
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAgent/checkAgent?userId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && data["isAgent"] == true) {
          if (mounted) {
            setState(() {
              isAuthorized = true;
              isVerifying = false;
              agencyInfo = data["agent"] ?? {};
            });
            _fetchAllData();
          }
          return;
        }
      }
      _denyAccess("Unauthorized. Agency / Agent privileges required.");
    } catch (e) {
      if (isAppAgent.value) {
        if (mounted) {
          setState(() {
            isAuthorized = true;
            isVerifying = false;
          });
          _fetchAllData();
        }
      } else {
        _denyAccess("Network error during agency verification.");
      }
    }
  }

  void _denyAccess(String msg) {
    isAppAgent.value = false;
    getstorage.write("isAppAgent", false);
    Fluttertoast.showToast(msg: msg, backgroundColor: Colors.red, textColor: Colors.white);
    if (mounted) {
      Get.back();
    }
  }

  void _fetchAllData() {
    fetchMyHosts();
    fetchLiveMonitor();
  }

  // ----------------- TAB 1: MY HOSTS -----------------
  Future<void> fetchMyHosts([String search = ""]) async {
    if (!mounted) return;
    setState(() => isLoadingHosts = true);
    try {
      String url = "${Constant.BASE_URL}appAgent/myUsers?agentId=$userID";
      if (search.isNotEmpty) url += "&search=${Uri.encodeComponent(search)}";

      final response = await http.get(
        Uri.parse(url),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            hostsList = data["users"] ?? [];
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching agency hosts");
    } finally {
      if (mounted) setState(() => isLoadingHosts = false);
    }
  }

  void _showEditHostDialog(Map<String, dynamic> user) {
    final nameCtrl = TextEditingController(text: user["name"] ?? "");
    final bioCtrl = TextEditingController(text: user["bio"] ?? "");
    final ageCtrl = TextEditingController(text: "${user["age"] ?? 20}");
    String gender = user["gender"] ?? "Female";

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Edit Host: ${user["name"] ?? "Host"}", style: const TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTextField("Host Name", nameCtrl),
                const SizedBox(height: 10),
                _buildTextField("Bio", bioCtrl),
                const SizedBox(height: 10),
                _buildTextField("Age", ageCtrl, isNum: true),
                const SizedBox(height: 12),
                const Text("Gender", style: TextStyle(color: Colors.white70, fontSize: 13)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    ChoiceChip(
                      label: const Text("Female"),
                      selected: gender.toLowerCase() == "female",
                      selectedColor: const Color(0xFF6B48FF),
                      labelStyle: const TextStyle(color: Colors.white),
                      onSelected: (val) {
                        if (val) setDialogState(() => gender = "Female");
                      },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      label: const Text("Male"),
                      selected: gender.toLowerCase() == "male",
                      selectedColor: const Color(0xFF6B48FF),
                      labelStyle: const TextStyle(color: Colors.white),
                      onSelected: (val) {
                        if (val) setDialogState(() => gender = "Male");
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amberAccent.withOpacity(0.3)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amberAccent, size: 16),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "Coins & Diamonds are strictly managed and approved by Admin only.",
                          style: TextStyle(color: Colors.amberAccent, fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B48FF)),
              onPressed: () async {
                Navigator.pop(ctx);
                await _updateHostDetails(user["_id"], {
                  "name": nameCtrl.text.trim(),
                  "bio": bioCtrl.text.trim(),
                  "age": int.tryParse(ageCtrl.text) ?? user["age"],
                  "gender": gender,
                });
              },
              child: const Text("Save Details"),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _updateHostDetails(String targetUserId, Map<String, dynamic> updates) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAgent/user/update"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "agentId": userID,
          "targetUserId": targetUserId,
          ...updates,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: "Host updated successfully!");
          fetchMyHosts(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Update failed");
        }
      } else {
        final data = jsonDecode(response.body);
        Fluttertoast.showToast(msg: data["message"] ?? "Update failed");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating host");
    }
  }

  void _showAssignFrameDialog(Map<String, dynamic> user) {
    final frames = [
      {"id": "gold_luxury", "name": "Gold Luxury Frame", "icon": Icons.workspace_premium},
      {"id": "vip_diamond", "name": "VIP Diamond Frame", "icon": Icons.diamond},
      {"id": "fire_phoenix", "name": "Fire Phoenix Frame", "icon": Icons.local_fire_department},
      {"id": "cyber_neon", "name": "Cyber Neon Frame", "icon": Icons.auto_awesome},
      {"id": "royal_crown", "name": "Royal Crown Frame", "icon": Icons.military_tech},
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Grant Frame to ${user["name"] ?? "Host"}", style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: frames.length,
            itemBuilder: (context, i) {
              final f = frames[i];
              return ListTile(
                leading: Icon(f["icon"] as IconData, color: Colors.amberAccent),
                title: Text(f["name"] as String, style: const TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _assignFrame(user["_id"], f["id"] as String);
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _assignFrame(String targetUserId, String frameId) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAgent/user/assignFrame"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "agentId": userID,
          "targetUserId": targetUserId,
          "frameId": frameId,
        }),
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res["status"] == true) {
          Fluttertoast.showToast(msg: "Frame granted to host successfully!");
          fetchMyHosts(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: res["message"] ?? "Failed to grant frame");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error assigning frame");
    }
  }

  void _showAssignVipDialog(Map<String, dynamic> user) {
    int selectedVipLevel = 1;
    int durationDays = 30;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text("Assign VIP Badge to ${user["name"] ?? "Host"}", style: const TextStyle(color: Colors.white, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Select VIP Badge Level (1 - 16):", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(16, (index) {
                    final lvl = index + 1;
                    return ChoiceChip(
                      label: Text("VIP $lvl"),
                      selected: selectedVipLevel == lvl,
                      selectedColor: Colors.amber,
                      backgroundColor: const Color(0xFF2C2C3E),
                      labelStyle: TextStyle(
                        color: selectedVipLevel == lvl ? Colors.black : Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                      onSelected: (val) {
                        if (val) setDialogState(() => selectedVipLevel = lvl);
                      },
                    );
                  }),
                ),
                const SizedBox(height: 15),
              const Text("Duration (Days):", style: TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 8),
              Row(
                children: [30, 60, 90, 365].map((days) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text("$days d"),
                      selected: durationDays == days,
                      selectedColor: const Color(0xFF6B48FF),
                      labelStyle: const TextStyle(color: Colors.white, fontSize: 11),
                      onSelected: (val) {
                        if (val) setDialogState(() => durationDays = days);
                      },
                    ),
                  );
                }).toList(),
              )
            ],
          ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              onPressed: () async {
                Navigator.pop(ctx);
                await _assignVip(user["_id"], selectedVipLevel, durationDays);
              },
              child: const Text("Grant VIP Badge", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _assignVip(String targetUserId, int vipLevel, int days) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAgent/user/assignVip"),
        headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
        body: jsonEncode({
          "agentId": userID,
          "targetUserId": targetUserId,
          "vipLevel": vipLevel,
          "days": days,
          "frameId": "vip_diamond",
        }),
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res["status"] == true) {
          Fluttertoast.showToast(msg: "VIP Badge granted successfully!");
          fetchMyHosts(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: res["message"] ?? "Failed to grant VIP");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error granting VIP badge");
    }
  }

  // ----------------- TAB 2: LIVE MONITOR -----------------
  Future<void> fetchLiveMonitor() async {
    if (!mounted) return;
    setState(() => isLoadingMonitor = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAgent/monitor?agentId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            monitorSummary = data["summary"] ?? {};
            liveHosts = data["liveHosts"] ?? [];
            onlineHosts = data["onlineUsers"] ?? [];
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error loading live monitor");
    } finally {
      if (mounted) setState(() => isLoadingMonitor = false);
    }
  }

  Widget _buildTextField(String label, TextEditingController ctrl, {bool isNum = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isNum ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.grey),
        filled: true,
        fillColor: const Color(0xFF2C2C3E),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isVerifying) {
      return const Scaffold(
        backgroundColor: Color(0xFF14141E),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Colors.cyanAccent),
              SizedBox(height: 15),
              Text("Verifying Agency Credentials...", style: TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      );
    }

    if (!isAuthorized) {
      return const Scaffold(
        backgroundColor: Color(0xFF14141E),
        body: Center(
          child: Text("Access Denied: Agency privileges required.", style: TextStyle(color: Colors.redAccent, fontSize: 16)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF14141E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E2C),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Row(
          children: [
            const Icon(Icons.business_center, color: Colors.cyanAccent, size: 22),
            const SizedBox(width: 8),
            Text(
              agencyInfo["name"] != null ? "${agencyInfo["name"]} (Agency)" : "Agency Panel",
              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _fetchAllData,
          )
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.cyanAccent,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(icon: Icon(Icons.people_alt_outlined), text: "My Hosts"),
            Tab(icon: Icon(Icons.live_tv_outlined), text: "Live Monitor"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildHostsTab(),
          _buildMonitorTab(),
        ],
      ),
    );
  }

  // Hosts Tab
  Widget _buildHostsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onSubmitted: (val) => fetchMyHosts(val.trim()),
            decoration: InputDecoration(
              hintText: "Search your assigned hosts...",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.cyanAccent),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, color: Colors.white54),
                onPressed: () {
                  _searchController.clear();
                  fetchMyHosts();
                },
              ),
              filled: true,
              fillColor: const Color(0xFF1E1E2C),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: isLoadingHosts
              ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
              : hostsList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.person_off_outlined, color: Colors.white38, size: 48),
                          SizedBox(height: 10),
                          Text("No hosts assigned under your agency yet.", style: TextStyle(color: Colors.white54, fontSize: 14)),
                          SizedBox(height: 4),
                          Text("Contact the Admin to assign users to your agency.", style: TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: hostsList.length,
                      itemBuilder: (context, i) {
                        final u = hostsList[i];
                        final isLive = u["isLive"] == true;
                        final isOnline = u["isOnline"] == true;
                        final isVipHost = u["isVip"] == true;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2C),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isLive ? Colors.redAccent.withOpacity(0.6) : Colors.white10,
                              width: isLive ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Builder(builder: (context) {
                                    final img = (u["profileImage"] ?? "").toString();
                                    return Stack(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor: const Color(0xFF2C2C3E),
                                          backgroundImage: img.isNotEmpty ? NetworkImage(Constant.resolveImage(img)) : null,
                                          radius: 24,
                                          child: img.isEmpty ? const Icon(Icons.person, color: Colors.white70) : null,
                                        ),
                                        if (isLive)
                                          Positioned(
                                            bottom: 0,
                                            right: 0,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                              decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
                                              child: const Text("LIVE", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                                            ),
                                          )
                                        else if (isOnline)
                                          Positioned(
                                            bottom: 0,
                                            right: 0,
                                            child: Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: Colors.greenAccent,
                                                shape: BoxShape.circle,
                                                border: Border.all(color: const Color(0xFF1E1E2C), width: 1.5),
                                              ),
                                            ),
                                          )
                                      ],
                                    );
                                  }),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(u["name"] ?? "Host", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                            if (isVipHost) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  gradient: const LinearGradient(colors: [Colors.amber, Colors.orange]),
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: Text("VIP ${u["vipLevel"] ?? 1}", style: const TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)),
                                              )
                                            ]
                                          ],
                                        ),
                                        Text("UID: ${u["uniqueId"] ?? "N/A"} | ${u["email"] ?? "No Email"}", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text("💎 ${u["diamond"] ?? 0}", style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                      Text("🪙 ${u["coin"] ?? 0}", style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
                                      Text("🎁 ${u["totalGiftEarnings"] ?? u["receivedGiftDiamonds"] ?? 0}", style: const TextStyle(color: Color(0xFFFF80AB), fontSize: 11, fontWeight: FontWeight.bold)),
                                      Text("Lv. ${u["level"] ?? 1}", style: const TextStyle(color: Colors.purpleAccent, fontSize: 10)),
                                    ],
                                  )
                                ],
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  ActionChip(
                                    backgroundColor: const Color(0xFF2C2C3E),
                                    avatar: const Icon(Icons.edit, size: 14, color: Colors.cyanAccent),
                                    label: const Text("Edit Details", style: TextStyle(color: Colors.white, fontSize: 11)),
                                    onPressed: () => _showEditHostDialog(u),
                                  ),
                                  ActionChip(
                                    backgroundColor: const Color(0xFF2C2C3E),
                                    avatar: const Icon(Icons.workspace_premium, size: 14, color: Colors.amberAccent),
                                    label: const Text("Grant Frame", style: TextStyle(color: Colors.amberAccent, fontSize: 11)),
                                    onPressed: () => _showAssignFrameDialog(u),
                                  ),
                                  ActionChip(
                                    backgroundColor: const Color(0xFF2C2C3E),
                                    avatar: const Icon(Icons.diamond, size: 14, color: Colors.amber),
                                    label: const Text("Assign VIP Badge", style: TextStyle(color: Colors.amber, fontSize: 11)),
                                    onPressed: () => _showAssignVipDialog(u),
                                  ),
                                ],
                              )
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  // Live Monitor Tab
  Widget _buildMonitorTab() {
    if (isLoadingMonitor) {
      return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
    }

    final total = monitorSummary["totalAssigned"] ?? 0;
    final live = monitorSummary["liveCount"] ?? 0;
    final online = monitorSummary["onlineCount"] ?? 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Stat Counters
          Row(
            children: [
              _buildStatCard("Total Hosts", "$total", Icons.people, Colors.blueAccent),
              const SizedBox(width: 10),
              _buildStatCard("Currently Live", "$live", Icons.live_tv, Colors.redAccent),
              const SizedBox(width: 10),
              _buildStatCard("Online Now", "$online", Icons.online_prediction, Colors.greenAccent),
            ],
          ),
          const SizedBox(height: 20),

          // Live Hosts Section
          const Row(
            children: [
              Icon(Icons.circle, color: Colors.redAccent, size: 12),
              SizedBox(width: 6),
              Text("Currently Live Hosts", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 10),
          if (liveHosts.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF1E1E2C), borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: const Text("No hosts are currently live right now.", style: TextStyle(color: Colors.white54)),
            )
          else
            ...liveHosts.map((h) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    Builder(builder: (context) {
                      final img = (h["profileImage"] ?? "").toString();
                      return CircleAvatar(
                        backgroundColor: const Color(0xFF2C2C3E),
                        backgroundImage: img.isNotEmpty ? NetworkImage(Constant.resolveImage(img)) : null,
                        radius: 20,
                        child: img.isEmpty ? const Icon(Icons.person, color: Colors.white70) : null,
                      );
                    }),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(h["name"] ?? "Host", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          Text("Channel: ${h["channel"] ?? "Live Room"}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.redAccent),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 10),
                          SizedBox(width: 4),
                          Text("ON AIR", style: TextStyle(color: Colors.redAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  ],
                ),
              );
            }).toList(),

          const SizedBox(height: 25),

          // Online Hosts Section
          const Text("Online Hosts (Ready to Stream)", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          if (onlineHosts.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF1E1E2C), borderRadius: BorderRadius.circular(12)),
              alignment: Alignment.center,
              child: const Text("No other hosts online right now.", style: TextStyle(color: Colors.white54)),
            )
          else
            ...onlineHosts.map((h) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFF1E1E2C), borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFF2C2C3E),
                      backgroundImage: (h["profileImage"] ?? "").toString().isNotEmpty ? NetworkImage(Constant.resolveImage(h["profileImage"])) : null,
                      radius: 18,
                      child: (h["profileImage"] ?? "").toString().isEmpty ? const Icon(Icons.person, color: Colors.white70, size: 18) : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(h["name"] ?? "Host", style: const TextStyle(color: Colors.white, fontSize: 14)),
                    ),
                    const Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white54, fontSize: 10), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
