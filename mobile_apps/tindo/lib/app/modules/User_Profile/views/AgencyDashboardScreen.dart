import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'own_balance_transfer_dialog.dart';

class AgencyDashboardScreen extends StatefulWidget {
  const AgencyDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AgencyDashboardScreen> createState() => _AgencyDashboardScreenState();
}

class _AgencyDashboardScreenState extends State<AgencyDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool isVerifying = true;
  bool isAuthorized = false;

  Map<String, dynamic> agencyInfo = {};
  Map<String, dynamic> agentBalance = {
    "diamond": 0,
    "coin": 0,
    "purchasedFrames": <dynamic>[],
    "purchasedAnimations": <dynamic>[],
    "purchasedChatBubbles": <dynamic>[],
  };

  bool isLoadingUsers = false;
  List<dynamic> usersList = [];
  final TextEditingController _searchController = TextEditingController();

  bool isLoadingHistory = false;
  List<dynamic> transferLogs = [];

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
            final ag = Map<String, dynamic>.from(data["agent"] ?? {});
            setState(() {
              isAuthorized = true;
              isVerifying = false;
              agencyInfo = ag;
              agentBalance = {
                "diamond": ag["diamond"] ?? userDiamond.value,
                "coin": ag["coin"] ?? userCoins.value,
                "purchasedFrames": ag["purchasedFrames"] ?? <dynamic>[],
                "purchasedAnimations": ag["purchasedAnimations"] ?? <dynamic>[],
                "purchasedChatBubbles": ag["purchasedChatBubbles"] ?? <dynamic>[],
              };
            });
            _fetchAllData();
          }
          return;
        }
      }
      _denyAccess("Unauthorized. Agency privileges required.");
    } catch (e) {
      if (isAppAgent.value) {
        if (mounted) {
          setState(() {
            isAuthorized = true;
            isVerifying = false;
            agentBalance["diamond"] = userDiamond.value;
            agentBalance["coin"] = userCoins.value;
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
    fetchUsers(_searchController.text.trim());
    fetchTransferHistory();
  }

  Future<void> fetchUsers([String search = ""]) async {
    if (!mounted) return;
    setState(() => isLoadingUsers = true);
    try {
      String url = "${Constant.BASE_URL}appAgent/users?agentId=$userID";
      if (search.isNotEmpty) url += "&search=${Uri.encodeComponent(search)}";

      final response = await http.get(
        Uri.parse(url),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            usersList = data["users"] ?? [];
            if (data["agentBalance"] is Map) {
              agentBalance = Map<String, dynamic>.from(data["agentBalance"]);
            }
          });
        }
      }
    } catch (_) {
      Fluttertoast.showToast(msg: "Error loading users");
    } finally {
      if (mounted) setState(() => isLoadingUsers = false);
    }
  }

  Future<void> fetchTransferHistory() async {
    if (!mounted) return;
    setState(() => isLoadingHistory = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAgent/transfers?agentId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() => transferLogs = data["logs"] ?? []);
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => isLoadingHistory = false);
    }
  }

  void _openTransferDialog(Map<String, dynamic> targetUser) {
    showOwnBalanceTransferDialog(
      context: context,
      targetUser: targetUser,
      senderBalance: agentBalance,
      endpointUrl: "${Constant.BASE_URL}appAgent/transfer",
      senderIdFieldName: "agentId",
      senderIdValue: userID,
      onTransferred: (updatedSenderBalance) {
        if (mounted) {
          setState(() {
            if (updatedSenderBalance.isNotEmpty) {
              agentBalance = updatedSenderBalance;
            }
          });
          fetchUsers(_searchController.text.trim());
          fetchTransferHistory();
        }
      },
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
          child: Text("Access Denied: Agency privileges required.",
              style: TextStyle(color: Colors.redAccent, fontSize: 16)),
        ),
      );
    }

    final int rewardCount = (agentBalance["purchasedFrames"] as List? ?? []).length +
        (agentBalance["purchasedAnimations"] as List? ?? []).length +
        (agentBalance["purchasedChatBubbles"] as List? ?? []).length;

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
            const Icon(Icons.card_giftcard, color: Colors.cyanAccent, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                agencyInfo["name"] != null ? "${agencyInfo["name"]} (Agency)" : "Agency Transfer",
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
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
            Tab(icon: Icon(Icons.send_rounded), text: "Send Rewards"),
            Tab(icon: Icon(Icons.history), text: "Transfers"),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF004D40), Color(0xFF1E1E2C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.account_balance_wallet, color: Colors.cyanAccent, size: 26),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "My Transferable Balance (Agency Mode)",
                        style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        "💎 ${agentBalance['diamond'] ?? 0}   •   ₹ ${agentBalance['coin'] ?? 0}   •   🎒 $rewardCount",
                        style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildSendUsersTab(),
                _buildHistoryTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSendUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onSubmitted: (val) => fetchUsers(val.trim()),
            decoration: InputDecoration(
              hintText: "Search user by name, UID, or email...",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.cyanAccent),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear, color: Colors.white54),
                onPressed: () {
                  _searchController.clear();
                  fetchUsers();
                },
              ),
              filled: true,
              fillColor: const Color(0xFF1E1E2C),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(
          child: isLoadingUsers
              ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
              : usersList.isEmpty
                  ? const Center(
                      child: Text("No users found.", style: TextStyle(color: Colors.white54, fontSize: 14)),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: usersList.length,
                      itemBuilder: (context, i) {
                        final u = usersList[i];
                        final img = (u["profileImage"] ?? "").toString();
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2C),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white10),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFF2C2C3E),
                                backgroundImage: img.isNotEmpty ? NetworkImage(Constant.resolveImage(img)) : null,
                                radius: 22,
                                child: img.isEmpty ? const Icon(Icons.person, color: Colors.white70) : null,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      u["name"] ?? "User",
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      "UID: ${u["uniqueId"] ?? "N/A"}",
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    ),
                                    Text(
                                      "💎 ${u["diamond"] ?? 0}  •  ₹ ${u["coin"] ?? 0}",
                                      style: const TextStyle(color: Colors.cyanAccent, fontSize: 11),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF00C853),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                ),
                                icon: const Icon(Icons.send, size: 15, color: Colors.white),
                                label: const Text("Send", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                onPressed: () => _openTransferDialog(Map<String, dynamic>.from(u)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  Widget _buildHistoryTab() {
    if (isLoadingHistory) {
      return const Center(child: CircularProgressIndicator(color: Colors.cyanAccent));
    }
    if (transferLogs.isEmpty) {
      return const Center(
        child: Text("No transfers yet.", style: TextStyle(color: Colors.white54, fontSize: 14)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: transferLogs.length,
      itemBuilder: (context, i) {
        final log = transferLogs[i];
        final target = log["targetUserId"] is Map ? log["targetUserId"] : <String, dynamic>{};
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2C),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.cyanAccent.withOpacity(0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "To: ${target['name'] ?? 'User'} (UID: ${target['uniqueId'] ?? 'N/A'})",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Text(
                "${log['details'] ?? ''}",
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
              ),
              if (log['createdAt'] != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    "${log['createdAt']}".split(".").first.replaceAll("T", " "),
                    style: const TextStyle(color: Colors.white38, fontSize: 10),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
