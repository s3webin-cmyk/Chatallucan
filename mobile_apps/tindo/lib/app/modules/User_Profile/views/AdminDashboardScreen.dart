import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'own_balance_transfer_dialog.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({Key? key}) : super(key: key);

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool isVerifying = true;
  bool isAuthorized = false;
  bool isOwner = false;
  bool isPrimaryOwner = false;
  bool isCoAdmin = false;
  bool hasFullAccess = false;
  bool canManageAdmins = false;
  List<String> protectedEmails = [];

  static const Map<String, bool> _defaultLimitedPermissions = {
    "canManageCoins": false,
    "canManageUsers": true,
    "canManageAgencies": false,
    "canManageRooms": true,
    "canManageAdmins": false,
    "canBanUsers": true,
  };

  static const Map<String, int> _defaultLimitedLimits = {
    "maxCoinMintPerDay": 0,
    "maxCoinTransfer": -1,
    "maxDiamondTransfer": -1,
  };

  Map<String, bool> myPermissions = Map<String, bool>.from(_defaultLimitedPermissions);
  Map<String, int> myLimits = Map<String, int>.from(_defaultLimitedLimits);

  bool _hasPerm(String key) => hasFullAccess || (myPermissions[key] == true);
  bool get _canManageCoins => _hasPerm("canManageCoins");
  bool get _canManageUsers => _hasPerm("canManageUsers");
  bool get _canManageAgencies => _hasPerm("canManageAgencies");
  bool get _canManageRooms => _hasPerm("canManageRooms");
  bool get _canManageAdmins => _hasPerm("canManageAdmins") || canManageAdmins;
  bool get _canBanUsers => _hasPerm("canBanUsers");

  Map<String, dynamic> myBalance = {
    "diamond": 0,
    "coin": 0,
    "purchasedFrames": <dynamic>[],
    "purchasedAnimations": <dynamic>[],
    "purchasedChatBubbles": <dynamic>[],
  };

  // Requests Tab
  bool isLoadingRequests = false;
  List<dynamic> requests = [];

  // Users Tab
  bool isLoadingUsers = false;
  List<dynamic> usersList = [];
  final TextEditingController _searchController = TextEditingController();

  // Admin Directory Tab
  bool isLoadingAdmins = false;
  List<dynamic> adminEmails = [];
  List<dynamic> appAdmins = [];
  final TextEditingController _newAdminEmailController = TextEditingController();
  bool _showAddAdminPerms = false;
  Map<String, bool> _newAdminPermissions = Map<String, bool>.from(_defaultLimitedPermissions);
  final TextEditingController _newMaxCoinMintController = TextEditingController(text: "0");
  final TextEditingController _newMaxCoinTransferController = TextEditingController(text: "-1");
  final TextEditingController _newMaxDiamondTransferController = TextEditingController(text: "-1");

  // Agents Tab
  bool isLoadingAgents = false;
  List<dynamic> agentsList = [];

  @override
  void initState() {
    super.initState();
    _verifyAdminAccess();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newAdminEmailController.dispose();
    _newMaxCoinMintController.dispose();
    _newMaxCoinTransferController.dispose();
    _newMaxDiamondTransferController.dispose();
    super.dispose();
  }

  // Strict double-verification: local state + backend API check
  Future<void> _verifyAdminAccess() async {
    if (!isAppAdmin.value) {
      _denyAccess("Unauthorized. Admin privileges required.");
      return;
    }

    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAdmin/checkAdmin?userId=$userID"),
        headers: AuthHeaders.headers(),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && data["isAdmin"] == true) {
          if (mounted) {
            final bool ownerFlag = data["isOwner"] == true;
            final storedEmail = (getstorage.read("UserEmail") ?? "").toString().toLowerCase().trim();
            final bool primaryOwnerFlag = data["isPrimaryOwner"] == true || storedEmail == "droy1998dipak@gmail.com";
            final bool coFlag = data["isCoAdmin"] == true;
            final bool fullFlag = data["hasFullAccess"] == true || ownerFlag || coFlag;
            final bool manageAdminsFlag = data["canManageAdmins"] == true || fullFlag;
            final Map<String, bool> resolvedPerms = Map<String, bool>.from(_defaultLimitedPermissions);
            if (fullFlag) {
              for (final k in resolvedPerms.keys) {
                resolvedPerms[k] = true;
              }
            } else if (data["permissions"] is Map) {
              final rawP = data["permissions"] as Map;
              for (final k in resolvedPerms.keys) {
                if (rawP.containsKey(k)) {
                  resolvedPerms[k] = rawP[k] == true;
                }
              }
            }
            final Map<String, int> resolvedLimits = Map<String, int>.from(_defaultLimitedLimits);
            if (fullFlag) {
              for (final k in resolvedLimits.keys) {
                resolvedLimits[k] = -1;
              }
            } else if (data["limits"] is Map) {
              final rawL = data["limits"] as Map;
              for (final k in resolvedLimits.keys) {
                if (rawL[k] != null) {
                  resolvedLimits[k] = int.tryParse(rawL[k].toString()) ?? (resolvedLimits[k] ?? -1);
                }
              }
            }
            final List<String> pEmails = [];
            if (data["ownerEmail"] != null) {
              pEmails.add(data["ownerEmail"].toString().toLowerCase().trim());
            }
            if (data["ownerEmails"] is List) {
              for (final e in data["ownerEmails"]) {
                final norm = e.toString().toLowerCase().trim();
                if (norm.isNotEmpty && !pEmails.contains(norm)) pEmails.add(norm);
              }
            }
            if (data["coAdminEmails"] is List) {
              for (final e in data["coAdminEmails"]) {
                pEmails.add(e.toString().toLowerCase().trim());
              }
            }
            setState(() {
              isAuthorized = true;
              isOwner = ownerFlag;
              isPrimaryOwner = primaryOwnerFlag;
              isCoAdmin = coFlag;
              hasFullAccess = fullFlag;
              canManageAdmins = manageAdminsFlag;
              myPermissions = resolvedPerms;
              myLimits = resolvedLimits;
              _newAdminPermissions = {
                for (final e in _defaultLimitedPermissions.entries)
                  e.key: e.value && (fullFlag || (resolvedPerms[e.key] == true)),
              };
              protectedEmails = pEmails;
              isVerifying = false;
              if (data["balance"] is Map) {
                myBalance = Map<String, dynamic>.from(data["balance"]);
              } else {
                myBalance["diamond"] = userDiamond.value;
                myBalance["coin"] = userCoins.value;
              }
            });
            _fetchAllData();
          }
          return;
        }
      }
      _denyAccess("Server verification failed. Access denied.");
    } catch (e) {
      _denyAccess("Network error during verification.");
    }
  }

  void _denyAccess(String msg) {
    isAppAdmin.value = false;
    getstorage.write("isAppAdmin", false);
    Fluttertoast.showToast(msg: msg, backgroundColor: Colors.red, textColor: Colors.white);
    if (mounted) {
      setState(() {
        isVerifying = false;
        isAuthorized = false;
      });
      if (Navigator.of(context).canPop()) {
        Get.back();
      }
    }
  }

  void _fetchAllData() {
    if (_canManageUsers || _canManageRooms || _canBanUsers || _canManageCoins) {
      fetchUsers(_searchController.text.trim());
    }
    _fetchMyInventory();
    if (_canManageCoins) {
      fetchRequests();
    }
    if (_canManageAgencies) {
      fetchAgents();
    }
    if (_canManageAdmins) {
      fetchAdmins();
    }
  }

  Future<void> _fetchMyInventory() async {
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAdmin/myBalance?adminId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && data["balance"] is Map && mounted) {
          setState(() {
            isOwner = data["isOwner"] == true;
            isCoAdmin = data["isCoAdmin"] == true;
            hasFullAccess = data["hasFullAccess"] == true || isOwner || isCoAdmin;
            myBalance = Map<String, dynamic>.from(data["balance"]);
          });
        }
      }
    } catch (_) {}
  }

  // ----------------- TAB 1: REQUESTS -----------------
  Future<void> fetchRequests() async {
    if (!mounted) return;
    setState(() => isLoadingRequests = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}${Constant.listDiamondRequests}?adminId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            requests = data["requests"] ?? [];
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching requests");
    } finally {
      if (mounted) setState(() => isLoadingRequests = false);
    }
  }

  Future<void> processRequest(String requestId, bool approve) async {
    String endpoint = approve ? Constant.approveDiamondRequest : Constant.rejectDiamondRequest;
    try {
      final response = await http.post(
        Uri.parse(Constant.BASE_URL + endpoint),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "requestId": requestId,
          "adminId": userID,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: approve ? "Request Approved & Balance Credited!" : "Request Rejected",
            backgroundColor: approve ? Colors.green : Colors.orange,
          );
          fetchRequests();
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Action failed");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error processing request");
    }
  }

  // ----------------- TAB 2: USER MANAGEMENT -----------------
  Future<void> fetchUsers([String search = ""]) async {
    if (!mounted) return;
    setState(() => isLoadingUsers = true);
    try {
      String url = "${Constant.BASE_URL}appAdmin/users?adminId=$userID";
      if (search.isNotEmpty) url += "&search=${Uri.encodeComponent(search)}";

      final response = await http.get(
        Uri.parse(url),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            usersList = data["users"] ?? [];
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error searching users");
    } finally {
      if (mounted) setState(() => isLoadingUsers = false);
    }
  }

  Future<void> toggleBlockUser(String targetUserId, bool currentStatus) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/user/block"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: currentStatus ? "User Unblocked" : "User Blocked");
          fetchUsers(_searchController.text);
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating block status");
    }
  }

  void _showEditUserDialog(Map<String, dynamic> user) {
    final nameCtrl = TextEditingController(text: user["name"] ?? "");
    final uidCtrl = TextEditingController(text: "${user["uniqueId"] ?? ""}");
    final phoneCtrl = TextEditingController(text: "${user["mobileNumber"] ?? ""}");
    final emailCtrl = TextEditingController(text: "${user["email"] ?? ""}");
    final bioCtrl = TextEditingController(text: "${user["bio"] ?? ""}");
    final levelCtrl = TextEditingController(text: "${user["level"] ?? 1}");
    final roomLevelCtrl = TextEditingController(text: "${user["roomLevel"] ?? 1}");
    final coinsCtrl = TextEditingController(text: "${user["coin"] ?? 0}");
    final diamondCtrl = TextEditingController(text: "${user["diamond"] ?? 0}");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Edit User: ${user["name"] ?? "User"}", style: const TextStyle(color: Colors.white)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_canManageUsers) ...[
                _buildTextField("Name", nameCtrl),
                const SizedBox(height: 10),
                _buildTextField("ID Number (Unique ID)", uidCtrl, isNum: true),
                const SizedBox(height: 10),
                _buildTextField("Contact Number", phoneCtrl),
                const SizedBox(height: 10),
                _buildTextField("Mail ID", emailCtrl),
                const SizedBox(height: 10),
                _buildTextField("Bio", bioCtrl),
                const SizedBox(height: 10),
                _buildTextField("ID Level", levelCtrl, isNum: true),
                const SizedBox(height: 10),
              ],
              if (_canManageRooms) ...[
                _buildTextField("Room Level", roomLevelCtrl, isNum: true),
                const SizedBox(height: 10),
              ],
              if (_canManageCoins) ...[
                _buildTextField("Coins", coinsCtrl, isNum: true),
                const SizedBox(height: 10),
                _buildTextField("Diamonds", diamondCtrl, isNum: true),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B48FF)),
            onPressed: () async {
              Navigator.pop(ctx);
              final payload = <String, dynamic>{};
              if (_canManageUsers) {
                payload["name"] = nameCtrl.text.trim();
                payload["uniqueId"] = int.tryParse(uidCtrl.text.trim()) ?? user["uniqueId"];
                payload["mobileNumber"] = phoneCtrl.text.trim();
                payload["email"] = emailCtrl.text.trim();
                payload["bio"] = bioCtrl.text.trim();
                payload["level"] = int.tryParse(levelCtrl.text.trim()) ?? user["level"];
              }
              if (_canManageRooms) {
                payload["roomLevel"] = int.tryParse(roomLevelCtrl.text.trim()) ?? user["roomLevel"] ?? 1;
              }
              if (_canManageCoins) {
                payload["coin"] = int.tryParse(coinsCtrl.text.trim()) ?? user["coin"];
                payload["diamond"] = int.tryParse(diamondCtrl.text.trim()) ?? user["diamond"];
              }
              await _updateUserDetails(user["_id"], payload);
            },
            child: const Text("Save Changes"),
          )
        ],
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      uidCtrl.dispose();
      phoneCtrl.dispose();
      emailCtrl.dispose();
      bioCtrl.dispose();
      levelCtrl.dispose();
      roomLevelCtrl.dispose();
      coinsCtrl.dispose();
      diamondCtrl.dispose();
    });
  }

  Future<void> _showUserInboxDialog(Map<String, dynamic> user) async {
    bool loadingThreads = true;
    bool loadingMessages = false;
    List<dynamic> threads = [];
    List<dynamic> messages = [];
    Map<String, dynamic>? selectedThread;
    String? errorMsg;
    bool didInitFetch = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          if (!didInitFetch) {
            didInitFetch = true;
            http.get(
              Uri.parse("${Constant.BASE_URL}appAdmin/user/inbox?adminId=$userID&targetUserId=${user['_id']}"),
              headers: AuthHeaders.headers(),
            ).then((res) {
              if (!ctx.mounted) return;
              final data = jsonDecode(res.body);
              setDialogState(() {
                loadingThreads = false;
                if (res.statusCode == 200 && data["status"] == true) {
                  threads = data["threads"] ?? [];
                } else {
                  errorMsg = data["message"] ?? "Failed to load inbox";
                }
              });
            }).catchError((_) {
              if (!ctx.mounted) return;
              setDialogState(() {
                loadingThreads = false;
                errorMsg = "Network error loading inbox";
              });
            });
          }

          Future<void> openThread(Map<String, dynamic> t) async {
            setDialogState(() {
              selectedThread = t;
              loadingMessages = true;
              messages = [];
            });
            try {
              final res = await http.get(
                Uri.parse(
                  "${Constant.BASE_URL}appAdmin/user/inbox?adminId=$userID&targetUserId=${user['_id']}&topicId=${t['topicId']}",
                ),
                headers: AuthHeaders.headers(),
              );
              if (!ctx.mounted) return;
              final data = jsonDecode(res.body);
              setDialogState(() {
                loadingMessages = false;
                messages = data["messages"] ?? [];
              });
            } catch (_) {
              if (!ctx.mounted) return;
              setDialogState(() => loadingMessages = false);
            }
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF1E1E2C),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                if (selectedThread != null)
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white70, size: 20),
                    onPressed: () => setDialogState(() {
                      selectedThread = null;
                      messages = [];
                    }),
                  )
                else
                  const Icon(Icons.inbox, color: Colors.cyanAccent, size: 22),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    selectedThread != null
                        ? "Chat with ${(selectedThread!['peer']?['name'] ?? 'User')}"
                        : "Inbox: ${user['name'] ?? 'User'}",
                    style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 360,
              child: loadingThreads
                  ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
                  : errorMsg != null
                      ? Center(child: Text(errorMsg!, style: const TextStyle(color: Colors.redAccent)))
                      : selectedThread != null
                          ? (loadingMessages
                              ? const Center(child: CircularProgressIndicator(color: Colors.cyanAccent))
                              : messages.isEmpty
                                  ? const Center(child: Text("No messages in thread.", style: TextStyle(color: Colors.white54)))
                                  : ListView.builder(
                                      itemCount: messages.length,
                                      itemBuilder: (_, i) {
                                        final m = messages[i];
                                        final isUserSender = m["senderId"]?.toString() == user["_id"]?.toString();
                                        return Align(
                                          alignment: isUserSender ? Alignment.centerRight : Alignment.centerLeft,
                                          child: Container(
                                            margin: const EdgeInsets.symmetric(vertical: 4),
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                            decoration: BoxDecoration(
                                              color: isUserSender ? const Color(0xFF4A148C) : const Color(0xFF2C2C3E),
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  (m["message"] ?? "[Media/Gift]").toString(),
                                                  style: const TextStyle(color: Colors.white, fontSize: 13),
                                                ),
                                                if (m["date"] != null)
                                                  Text(
                                                    m["date"].toString(),
                                                    style: const TextStyle(color: Colors.white38, fontSize: 9),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ))
                          : threads.isEmpty
                              ? const Center(child: Text("Inbox is empty.", style: TextStyle(color: Colors.white54)))
                              : ListView.separated(
                                  itemCount: threads.length,
                                  separatorBuilder: (_, __) => const Divider(color: Colors.white12),
                                  itemBuilder: (_, i) {
                                    final t = threads[i];
                                    final peer = t["peer"] ?? {};
                                    return ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: CircleAvatar(
                                        backgroundColor: const Color(0xFF2C2C3E),
                                        child: Text(
                                          ((peer["name"] ?? "U").toString().isNotEmpty ? peer["name"].toString()[0] : "U").toUpperCase(),
                                          style: const TextStyle(color: Colors.cyanAccent),
                                        ),
                                      ),
                                      title: Text(
                                        "${peer['name'] ?? 'User'} (UID: ${peer['uniqueId'] ?? 'N/A'})",
                                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                                      ),
                                      subtitle: Text(
                                        "${t['lastMessage'] ?? ''}",
                                        style: const TextStyle(color: Colors.white54, fontSize: 12),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      trailing: const Icon(Icons.chevron_right, color: Colors.white38),
                                      onTap: () => openThread(Map<String, dynamic>.from(t)),
                                    );
                                  },
                                ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Close", style: TextStyle(color: Colors.white70)),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showTransferOwnBalanceDialog(Map<String, dynamic> targetUser) {
    showOwnBalanceTransferDialog(
      context: context,
      targetUser: targetUser,
      senderBalance: myBalance,
      endpointUrl: "${Constant.BASE_URL}appAdmin/transferOwn",
      senderIdFieldName: "adminId",
      senderIdValue: userID,
      onTransferred: (updatedBalance) {
        if (mounted) {
          setState(() {
            if (updatedBalance.isNotEmpty) {
              myBalance = updatedBalance;
            }
          });
          fetchUsers(_searchController.text.trim());
        }
      },
    );
  }

  Future<void> _updateUserDetails(String targetUserId, Map<String, dynamic> updates) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/user/update"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
          ...updates,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: "User updated successfully!");
          fetchUsers(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Update failed");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating user");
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
        title: const Text("Grant Frame", style: TextStyle(color: Colors.white)),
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
                  await _assignFrameOrSkin("assignFrame", user["_id"], {"frameId": f["id"]});
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showAssignSkinDialog(Map<String, dynamic> user) {
    final skins = [
      {"id": "dj", "name": "DJ Stage Neon"},
      {"id": "nature", "name": "Emerald Forest Nature"},
      {"id": "beach", "name": "Sunny Sunset Beach"},
      {"id": "space", "name": "Cosmic Deep Space"},
      {"id": "party", "name": "Luxury Golden Party"},
      {"id": "cyberpunk", "name": "Cyberpunk Neon 2077"},
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Grant Room Skin", style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: skins.length,
            itemBuilder: (context, i) {
              final s = skins[i];
              return ListTile(
                leading: const Icon(Icons.wallpaper, color: Colors.cyanAccent),
                title: Text(s["name"] as String, style: const TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _assignFrameOrSkin("assignSkin", user["_id"], {"skinId": s["id"]});
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _showToggleOfficialBadgeDialog(Map<String, dynamic> user) {
    bool isOfficial = user["isOfficial"] == true;
    String selectedBadgeType = user["officialBadgeType"] ?? "official";
    final titleController = TextEditingController(text: user["officialBadgeTitle"] ?? "Official");
    final squadController = TextEditingController(text: user["squadName"] ?? "Chat All U Can Squad !");
    final squadLevelController = TextEditingController(text: (user["squadLevel"] ?? 30).toString());

    final availableBadges = [
      {"type": "official", "title": "Official", "category": "Pioneer (Official staff only)"},
      {"type": "superstar_host", "title": "Superstar Host", "category": "Activity"},
      {"type": "trainee_host", "title": "Trainee Host", "category": "Activity"},
      {"type": "diamond_agency", "title": "Official Diamond Agency", "category": "Activity"},
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: const Color(0xFF1E1E2C),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: const [
                Icon(Icons.verified, color: Colors.purpleAccent, size: 24),
                SizedBox(width: 8),
                Text("Official Badge & Squad", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Assign official badge and squad for ${user['name'] ?? 'User'}",
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 14),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text("Official Status", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      isOfficial ? "Badge active & visible to all" : "No official badge",
                      style: TextStyle(color: isOfficial ? Colors.purpleAccent : Colors.white38, fontSize: 12),
                    ),
                    value: isOfficial,
                    activeColor: Colors.purpleAccent,
                    onChanged: (val) {
                      setDialogState(() => isOfficial = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text("Select Official Role / Badge Type:", style: TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C3E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        dropdownColor: const Color(0xFF2C2C3E),
                        value: selectedBadgeType,
                        isExpanded: true,
                        items: availableBadges.map((b) {
                          return DropdownMenuItem<String>(
                            value: b["type"]!,
                            child: Text(
                              "${b["title"]} (${b["category"]})",
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() {
                              selectedBadgeType = val;
                              final match = availableBadges.firstWhere((e) => e["type"] == val);
                              titleController.text = match["title"]!;
                            });
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Custom Badge Display Title",
                      labelStyle: const TextStyle(color: Colors.purpleAccent),
                      hintText: "e.g. Official, Superstar Host, Diamond Agency",
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF2C2C3E),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: squadController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Squad Name",
                      labelStyle: const TextStyle(color: Colors.purpleAccent),
                      hintText: "e.g. Chat All U Can Squad !",
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF2C2C3E),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: squadLevelController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: "Squad Level",
                      labelStyle: const TextStyle(color: Colors.purpleAccent),
                      hintText: "e.g. 30",
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF2C2C3E),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await _assignFrameOrSkin("toggleOfficial", user["_id"], {
                    "isOfficial": isOfficial,
                    "officialBadgeTitle": titleController.text.trim(),
                    "officialBadgeType": selectedBadgeType,
                    "squadName": squadController.text.trim(),
                    "squadLevel": int.tryParse(squadLevelController.text.trim()) ?? 30,
                  });
                  fetchUsers(_searchController.text.trim());
                },
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7C4DFF)),
                child: const Text("Save Badge & Squad", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      titleController.dispose();
      squadController.dispose();
      squadLevelController.dispose();
    });
  }

  void _showAssignDressupDialog(Map<String, dynamic> user) {
    final dressups = [
      {"id": "casual_tank", "name": "Sporty Tank & Shorts (Default)", "icon": Icons.checkroom},
      {"id": "cyber_neon", "name": "Cyber Neon Streetwear", "icon": Icons.bolt},
      {"id": "royal_tuxedo", "name": "Royal Golden Tuxedo", "icon": Icons.military_tech},
      {"id": "summer_beach", "name": "Summer Sunset Breeze", "icon": Icons.beach_access},
      {"id": "warrior_gold", "name": "Golden Gladiator Armor", "icon": Icons.shield},
      {"id": "angel_white", "name": "Celestial Angel Wings", "icon": Icons.auto_awesome},
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Grant 3D Avatar Dressup", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        content: SizedBox(
            width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: dressups.length,
            itemBuilder: (context, i) {
              final d = dressups[i];
              return ListTile(
                leading: Icon(d["icon"] as IconData, color: const Color(0xFF7C4DFF)),
                title: Text(d["name"] as String, style: const TextStyle(color: Colors.white, fontSize: 14)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _assignFrameOrSkin("assignDressup", user["_id"], {"dressupId": d["id"]});
                  fetchUsers(_searchController.text.trim());
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _assignFrameOrSkin(String action, String targetUserId, Map<String, dynamic> data) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/user/$action"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
          ...data,
        }),
      );
      if (response.statusCode == 200) {
        final res = jsonDecode(response.body);
        if (res["status"] == true) {
          Fluttertoast.showToast(msg: res["message"] ?? "Assigned successfully!");
        } else {
          Fluttertoast.showToast(msg: res["message"] ?? "Failed to assign");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error assigning item");
    }
  }

  // ----------------- AGENT & VIP & COIN APPROVAL ACTIONS -----------------
  Future<void> fetchAgents() async {
    if (!mounted) return;
    setState(() => isLoadingAgents = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAdmin/agents?adminId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            agentsList = data["agents"] ?? [];
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching agents");
    } finally {
      if (mounted) setState(() => isLoadingAgents = false);
    }
  }

  void _showCreateAgentDialog() {
    final uidCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.business_center, color: Colors.cyanAccent),
            SizedBox(width: 8),
            Text("Designate New Agent", style: TextStyle(color: Colors.white, fontSize: 17)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Enter the Unique ID or Email of an existing user to grant them Agency permissions.",
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            _buildTextField("User Unique ID or Email", uidCtrl),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B48FF)),
            onPressed: () async {
              final query = uidCtrl.text.trim();
              if (query.isEmpty) {
                Fluttertoast.showToast(msg: "Please enter a UID or email");
                return;
              }
              Navigator.pop(ctx);
              await _createAgent(query);
            },
            child: const Text("Create Agent"),
          )
        ],
      ),
    ).whenComplete(() {
      uidCtrl.dispose();
    });
  }

  Future<void> _createAgent(String query) async {
    try {
      final isNum = int.tryParse(query) != null;
      final body = {
        "adminId": userID,
        if (isNum) "uniqueId": query else "email": query,
      };

      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/createAgent"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode(body),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: data["message"] ?? "Agent created successfully!", backgroundColor: Colors.green);
          fetchAgents();
          fetchUsers(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to create agent");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error creating agent");
    }
  }

  Future<void> _removeAgent(String targetUserId, String agentName) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/removeAgent"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: "Agent privileges revoked for $agentName");
          fetchAgents();
          fetchUsers(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to revoke agent");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error removing agent");
    }
  }

  void _showAssignAgencyDialog(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text("Assign ${user["name"] ?? "User"} to Agency", style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.close, color: Colors.redAccent),
                title: const Text("None (Remove from Agency)", style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _assignUserToAgent(user["_id"], null);
                },
              ),
              const Divider(color: Colors.white12),
              if (agentsList.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(15),
                  child: Text("No agencies created yet. Create an agent first in Agencies tab.", style: TextStyle(color: Colors.white54, fontSize: 12)),
                )
              else
                ...agentsList.map((ag) {
                  return ListTile(
                    leading: const Icon(Icons.business_center, color: Colors.cyanAccent),
                    title: Text(ag["name"] ?? "Agency", style: const TextStyle(color: Colors.white)),
                    subtitle: Text("UID: ${ag["uniqueId"] ?? "N/A"}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                    onTap: () async {
                      Navigator.pop(ctx);
                      await _assignUserToAgent(user["_id"], ag["_id"]);
                    },
                  );
                }).toList(),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _assignUserToAgent(String targetUserId, String? agentId) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/assignUserToAgent"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
          "agentId": agentId,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: agentId == null ? "User removed from Agency" : "User assigned to Agency successfully!");
          fetchUsers(_searchController.text);
          fetchAgents();
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Assignment failed");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error assigning user to agency");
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
          title: Text("Assign VIP Badge & Frame: ${user["name"] ?? "User"}", style: const TextStyle(color: Colors.white, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("VIP Level (1 - 16):", style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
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
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
              onPressed: () async {
                Navigator.pop(ctx);
                await _assignVipFrameDirect(user["_id"], selectedVipLevel, durationDays);
              },
              child: const Text("Grant VIP & Frame", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            )
          ],
        ),
      ),
    );
  }

  Future<void> _assignVipFrameDirect(String targetUserId, int vipLevel, int days) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/assignVipFrame"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": targetUserId,
          "vipLevel": vipLevel,
          "days": days,
          "frameId": "vip_badge_$vipLevel",
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(msg: "VIP $vipLevel Badge & Frame granted successfully!", backgroundColor: Colors.green);
          fetchUsers(_searchController.text);
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to grant VIP");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error granting VIP");
    }
  }

  void _showDirectApproveCoinsDialog([Map<String, dynamic>? preselectedUser]) {
    final uidCtrl = TextEditingController(text: preselectedUser != null ? "${preselectedUser["uniqueId"] ?? ""}" : "");
    final coinsCtrl = TextEditingController(text: "1000");
    final diamondsCtrl = TextEditingController(text: "0");
    final reasonCtrl = TextEditingController(text: "Admin Coin Credit");

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.paid, color: Colors.greenAccent),
            const SizedBox(width: 8),
            Text(
              preselectedUser != null ? "Credit: ${preselectedUser["name"] ?? "User"}" : "Approve & Credit Coins",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (preselectedUser == null) ...[
                _buildTextField("Target User Unique ID", uidCtrl, isNum: true),
                const SizedBox(height: 10),
              ],
              _buildTextField("Coin Amount", coinsCtrl, isNum: true),
              const SizedBox(height: 10),
              _buildTextField("Diamond Amount", diamondsCtrl, isNum: true),
              const SizedBox(height: 10),
              _buildTextField("Reason / Memo", reasonCtrl),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C853)),
            onPressed: () async {
              final targetUid = uidCtrl.text.trim();
              final targetId = preselectedUser != null ? preselectedUser["_id"] : null;
              if (targetId == null && targetUid.isEmpty) {
                Fluttertoast.showToast(msg: "Please provide a valid Unique ID");
                return;
              }
              Navigator.pop(ctx);
              await _directApproveCoins(
                targetUserId: targetId,
                targetUid: targetUid,
                coins: int.tryParse(coinsCtrl.text) ?? 0,
                diamonds: int.tryParse(diamondsCtrl.text) ?? 0,
                reason: reasonCtrl.text.trim(),
              );
            },
            child: const Text("Approve & Credit Balance"),
          )
        ],
      ),
    ).whenComplete(() {
      uidCtrl.dispose();
      coinsCtrl.dispose();
      diamondsCtrl.dispose();
      reasonCtrl.dispose();
    });
  }

  Future<void> _directApproveCoins({
    String? targetUserId,
    String? targetUid,
    required int coins,
    required int diamonds,
    required String reason,
  }) async {
    try {
      String resolvedUserId = targetUserId ?? "";
      if (resolvedUserId.isEmpty && targetUid != null && targetUid.isNotEmpty) {
        // Resolve target user by UID first
        final userSearchRes = await http.get(
          Uri.parse("${Constant.BASE_URL}appAdmin/users?adminId=$userID&search=$targetUid"),
          headers: AuthHeaders.headers(),
        );
        if (userSearchRes.statusCode == 200) {
          final sData = jsonDecode(userSearchRes.body);
          if (sData["status"] == true && (sData["users"] as List).isNotEmpty) {
            resolvedUserId = sData["users"][0]["_id"];
          }
        }
      }

      if (resolvedUserId.isEmpty) {
        Fluttertoast.showToast(msg: "User not found with UID $targetUid");
        return;
      }

      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/approveCoins"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "targetUserId": resolvedUserId,
          "coinAmount": coins,
          "diamondAmount": diamonds,
          "reason": reason,
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: data["message"] ?? "Coins & Diamonds credited successfully!",
            backgroundColor: Colors.green,
          );
          fetchUsers(_searchController.text);
          fetchRequests();
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Credit failed");
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error crediting balance");
    }
  }

  // ----------------- TAB 4: ADMIN EMAILS & DIRECTORY -----------------
  Future<void> fetchAdmins() async {
    if (!mounted) return;
    setState(() => isLoadingAdmins = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}appAdmin/listAdmins?adminId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true && mounted) {
          setState(() {
            adminEmails = data["configuredEmails"] ?? [];
            appAdmins = data["appAdmins"] ?? [];
            if (data["isPrimaryOwner"] == true) {
              isPrimaryOwner = true;
            }
          });
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error fetching admin list");
    } finally {
      if (mounted) setState(() => isLoadingAdmins = false);
    }
  }

  Future<void> _addAdminEmail(String email) async {
    if (email.isEmpty || !email.contains("@")) {
      Fluttertoast.showToast(msg: "Enter a valid email address");
      return;
    }
    final limitsPayload = {
      "maxCoinMintPerDay": int.tryParse(_newMaxCoinMintController.text.trim()) ?? 0,
      "maxCoinTransfer": int.tryParse(_newMaxCoinTransferController.text.trim()) ?? -1,
      "maxDiamondTransfer": int.tryParse(_newMaxDiamondTransferController.text.trim()) ?? -1,
    };
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/addAdminEmail"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "email": email.trim(),
          "permissions": _newAdminPermissions,
          "limits": limitsPayload,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data["status"] == true) {
        Fluttertoast.showToast(msg: data["message"] ?? "Admin added successfully!", backgroundColor: Colors.green);
        _newAdminEmailController.clear();
        fetchAdmins();
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Failed to add email", backgroundColor: Colors.red);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error adding admin email");
    }
  }

  Future<void> _updateAdminPermissions({
    required String email,
    String? targetUserId,
    required Map<String, bool> permissions,
    required Map<String, int> limits,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/updateAdminPermissions"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "email": email,
          if (targetUserId != null && targetUserId.isNotEmpty) "targetUserId": targetUserId,
          "permissions": permissions,
          "limits": limits,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data["status"] == true) {
        Fluttertoast.showToast(msg: data["message"] ?? "Permissions updated!", backgroundColor: Colors.green);
        fetchAdmins();
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Failed to update permissions", backgroundColor: Colors.red);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating permissions");
    }
  }

  static const List<Map<String, String>> _permissionMeta = [
    {"key": "canManageCoins", "label": "Manage Coins / Mint"},
    {"key": "canManageUsers", "label": "Manage Users & VIP"},
    {"key": "canManageAgencies", "label": "Manage Agencies"},
    {"key": "canManageRooms", "label": "Manage Rooms"},
    {"key": "canManageAdmins", "label": "Manage Sub-Admins"},
    {"key": "canBanUsers", "label": "Ban / Block Users"},
  ];

  Map<String, bool> _extractPermissions(dynamic raw) {
    final out = Map<String, bool>.from(_defaultLimitedPermissions);
    if (raw is Map) {
      for (final k in out.keys) {
        if (raw.containsKey(k)) {
          out[k] = raw[k] == true;
        }
      }
    }
    return out;
  }

  Map<String, int> _extractLimits(dynamic raw) {
    final out = Map<String, int>.from(_defaultLimitedLimits);
    if (raw is Map) {
      for (final k in out.keys) {
        if (raw[k] != null) {
          out[k] = int.tryParse(raw[k].toString()) ?? (out[k] ?? 0);
        }
      }
    }
    return out;
  }

  void _showEditAdminPermissionsDialog(Map<String, dynamic> adminItem, {String? targetUserId}) {
    final email = (adminItem["email"] ?? "").toString().trim();
    final perms = _extractPermissions(adminItem["permissions"]);
    final lims = _extractLimits(adminItem["limits"]);
    final mintCtrl = TextEditingController(text: "${lims['maxCoinMintPerDay'] ?? 0}");
    final coinTxCtrl = TextEditingController(text: "${lims['maxCoinTransfer'] ?? -1}");
    final diamondTxCtrl = TextEditingController(text: "${lims['maxDiamondTransfer'] ?? -1}");

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Edit Admin Permissions", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(email, style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ..._permissionMeta.map((meta) {
                  final k = meta["key"]!;
                  final callerHolds = _hasPerm(k);
                  return SwitchListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    activeColor: const Color(0xFF6B48FF),
                    title: Text(meta["label"]!, style: TextStyle(color: callerHolds ? Colors.white : Colors.white38, fontSize: 13)),
                    value: perms[k] == true,
                    onChanged: callerHolds
                        ? (val) => setDialogState(() => perms[k] = val)
                        : null,
                  );
                }),
                const Divider(color: Colors.white12, height: 20),
                const Text("Feature Limits (-1 = Unlimited)", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _buildTextField("Max Coin Mint / Day", mintCtrl, isNum: true),
                const SizedBox(height: 8),
                _buildTextField("Max Coin Transfer", coinTxCtrl, isNum: true),
                const SizedBox(height: 8),
                _buildTextField("Max Diamond Transfer", diamondTxCtrl, isNum: true),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF6B48FF)),
              onPressed: () async {
                Navigator.pop(ctx);
                await _updateAdminPermissions(
                  email: email,
                  targetUserId: targetUserId,
                  permissions: perms,
                  limits: {
                    "maxCoinMintPerDay": int.tryParse(mintCtrl.text.trim()) ?? 0,
                    "maxCoinTransfer": int.tryParse(coinTxCtrl.text.trim()) ?? -1,
                    "maxDiamondTransfer": int.tryParse(diamondTxCtrl.text.trim()) ?? -1,
                  },
                );
              },
              child: const Text("Save Permissions", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    ).whenComplete(() {
      mintCtrl.dispose();
      coinTxCtrl.dispose();
      diamondTxCtrl.dispose();
    });
  }

  Future<void> _removeAdminEmail(dynamic email, {String? targetUserId}) async {
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}appAdmin/removeAdminEmail"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "adminId": userID,
          "email": (email ?? "").toString(),
          if (targetUserId != null && targetUserId.isNotEmpty) "targetUserId": targetUserId,
        }),
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data["status"] == true) {
        Fluttertoast.showToast(msg: data["message"] ?? "Admin removed", backgroundColor: Colors.green);
        fetchAdmins();
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Unable to remove admin", backgroundColor: Colors.red);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error removing admin");
    }
  }

  // ----------------- UI BUILDERS -----------------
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
              CircularProgressIndicator(color: Color(0xFF6B48FF)),
              SizedBox(height: 15),
              Text("Verifying Admin Credentials...", style: TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      );
    }

    if (!isAuthorized) {
      return const Scaffold(
        backgroundColor: Color(0xFF14141E),
        body: Center(
          child: Text("Access Denied", style: TextStyle(color: Colors.redAccent, fontSize: 18, fontWeight: FontWeight.bold)),
        ),
      );
    }

    final List<Widget> tabHeaders = [];
    final List<Widget> tabViews = [];
    if (_canManageCoins) {
      tabHeaders.add(const Tab(icon: Icon(Icons.paid_outlined), text: "Coins/Req"));
      tabViews.add(_buildRequestsTab());
    }
    if (_canManageUsers || _canManageRooms || _canBanUsers || _canManageCoins) {
      tabHeaders.add(const Tab(icon: Icon(Icons.people_alt_outlined), text: "Users"));
      tabViews.add(_buildUsersTab());
    }
    if (_canManageAgencies) {
      tabHeaders.add(const Tab(icon: Icon(Icons.business_center_outlined), text: "Agencies"));
      tabViews.add(_buildAgentsTab());
    }
    if (_canManageAdmins) {
      tabHeaders.add(const Tab(icon: Icon(Icons.admin_panel_settings_outlined), text: "Admins"));
      tabViews.add(_buildAdminsTab());
    }
    if (tabViews.isEmpty) {
      tabHeaders.add(const Tab(icon: Icon(Icons.people_alt_outlined), text: "Users"));
      tabViews.add(_buildUsersTab());
    }

    return DefaultTabController(
      key: ValueKey(tabViews.length),
      length: tabViews.length,
      child: Scaffold(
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
              Icon(hasFullAccess ? Icons.shield : Icons.manage_accounts, color: Colors.amberAccent, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isOwner
                      ? "Owner Admin Dashboard"
                      : (hasFullAccess ? "Admin Dashboard" : "Limited Admin Panel"),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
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
          bottom: tabViews.length > 1
              ? TabBar(
                  indicatorColor: const Color(0xFF6B48FF),
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  tabs: tabHeaders,
                )
              : null,
        ),
        body: Column(
          children: [
            if (!hasFullAccess)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amberAccent.withOpacity(0.3)),
                ),
                child: Text(
                  "My Own Balance: 💎 ${myBalance['diamond'] ?? 0}  •  ₹ ${myBalance['coin'] ?? 0} (Transfers deduct from your own ID)",
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            Expanded(
              child: tabViews.length > 1
                  ? TabBarView(children: tabViews)
                  : tabViews.first,
            ),
          ],
        ),
      ),
    );
  }

  // Requests Tab View
  Widget _buildRequestsTab() {
    if (isLoadingRequests) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 5),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00C853),
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 20),
            label: const Text("Direct Credit Coins & Diamonds", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            onPressed: () => _showDirectApproveCoinsDialog(),
          ),
        ),
        Expanded(
          child: requests.isEmpty
              ? const Center(child: Text("No pending diamond/coin requests", style: TextStyle(color: Colors.white54)))
              : ListView.builder(
      padding: const EdgeInsets.all(15),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final req = requests[index] is Map ? requests[index] : <String, dynamic>{};
        final rawUser = req["userId"];
        Map<String, dynamic> user = {};
        if (rawUser is Map) {
          user = Map<String, dynamic>.from(rawUser);
        }

        final userNameStr = (user["name"] ?? req["userName"] ?? "User").toString();
        final userUidStr = (user["uniqueId"] ?? user["_id"] ?? req["userId"] ?? "N/A").toString();
        final userEmailStr = (user["email"] ?? "No Email").toString();
        final userImgStr = (user["profileImage"] ?? user["image"] ?? req["userImage"] ?? "").toString();

        final String reqType = (req["type"] ?? (req["coin"] != null && req["coin"] > 0 ? "coin" : "diamond")).toString().toLowerCase();
        final bool isCoinReq = reqType == "coin";
        final int reqAmount = req["amount"] ?? (isCoinReq ? req["coin"] : req["diamond"]) ?? req["diamond"] ?? req["coin"] ?? req["requestedAmount"] ?? 0;
        final int reqStatus = req["status"] is int ? req["status"] : (req["approvedBy"] != null ? 1 : 0);
        final String reasonStr = (req["reason"] ?? (isCoinReq ? "Coin Refill" : "Diamond Refill")).toString();
        final String dateStr = (req["date"] ?? req["createdAt"] ?? "").toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 15),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2C),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: reqStatus == 1 
                  ? Colors.green.withOpacity(0.4) 
                  : (reqStatus == 2 ? Colors.red.withOpacity(0.4) : Colors.white10),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: const Color(0xFF2C2C3E),
                    backgroundImage: userImgStr.isNotEmpty 
                        ? NetworkImage(Constant.resolveImage(userImgStr)) 
                        : null,
                    radius: 24,
                    child: userImgStr.isEmpty 
                        ? const Icon(Icons.person, color: Colors.white70) 
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userNameStr,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          "ID: $userUidStr | $userEmailStr",
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: (isCoinReq ? Colors.amber : Colors.cyan).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: (isCoinReq ? Colors.amberAccent : Colors.cyanAccent).withOpacity(0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isCoinReq ? Icons.monetization_on : Icons.diamond,
                          color: isCoinReq ? Colors.amberAccent : Colors.cyanAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "+$reqAmount",
                          style: TextStyle(
                            color: isCoinReq ? Colors.amberAccent : Colors.cyanAccent,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  )
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text("Reason: $reasonStr", style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const Spacer(),
                  if (dateStr.isNotEmpty)
                    Text(dateStr.length > 10 ? dateStr.substring(0, 10) : dateStr, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 12),
              if (reqStatus == 1) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.greenAccent.withOpacity(0.3)),
                  ),
                  alignment: Alignment.center,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                      SizedBox(width: 6),
                      Text("APPROVED & CREDITED", style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
              ] else if (reqStatus == 2) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                  ),
                  alignment: Alignment.center,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.cancel, color: Colors.redAccent, size: 16),
                      SizedBox(width: 6),
                      Text("REJECTED", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
              ] else ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => processRequest(req["_id"], false),
                        child: const Text("Reject", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00C853),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => processRequest(req["_id"], true),
                        child: const Text("Approve & Credit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // Users Tab View
  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: _searchController,
            style: const TextStyle(color: Colors.white),
            onSubmitted: (val) => fetchUsers(val.trim()),
            decoration: InputDecoration(
              hintText: "Search user by name, email, or uniqueId...",
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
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
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)))
              : usersList.isEmpty
                  ? const Center(child: Text("No users found", style: TextStyle(color: Colors.white54)))
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: usersList.length,
                      itemBuilder: (context, i) {
                        final u = usersList[i];
                        final isBlocked = u["isBlock"] == true;
                        final isAgentUser = u["isAgent"] == true;
                        final rawAgent = u["agentId"];

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2C),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isBlocked 
                                  ? Colors.redAccent.withOpacity(0.5) 
                                  : (isAgentUser ? Colors.cyanAccent.withOpacity(0.4) : Colors.white10),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Builder(builder: (context) {
                                    final img = (u["profileImage"] ?? u["image"] ?? "").toString();
                                    return CircleAvatar(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      backgroundImage: img.isNotEmpty ? NetworkImage(Constant.resolveImage(img)) : null,
                                      radius: 22,
                                      child: img.isEmpty ? const Icon(Icons.person, color: Colors.white70, size: 18) : null,
                                    );
                                  }),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(u["name"] ?? "User", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                                            if (isAgentUser) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: Colors.cyan, borderRadius: BorderRadius.circular(6)),
                                                child: const Text("AGENT", style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.bold)),
                                              )
                                            ],
                                            if (isBlocked) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(6)),
                                                child: const Text("BLOCKED", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                                              )
                                            ]
                                          ],
                                        ),
                                        Text("UID: ${u["uniqueId"] ?? "N/A"} | Room Lv.${u["roomLevel"] ?? 1} | ${u["email"] ?? "No Email"}", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                        if ((u["mobileNumber"] ?? "").toString().trim().isNotEmpty)
                                          Text("📞 ${u["mobileNumber"]}", style: const TextStyle(color: Colors.white38, fontSize: 11)),
                                        if (rawAgent != null)
                                          Text(
                                            "Agency: ${rawAgent is Map ? (rawAgent["name"] ?? "Assigned") : "Assigned"}",
                                            style: const TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.w500),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text("💎 ${u["diamond"] ?? 0}", style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                      Text("₹ ${u["coin"] ?? 0}", style: const TextStyle(color: Colors.amberAccent, fontSize: 12)),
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
                                  if (_canManageUsers || _canManageRooms || _canManageCoins)
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.edit, size: 14, color: Colors.white70),
                                      label: const Text("Edit Details", style: TextStyle(color: Colors.white, fontSize: 11)),
                                      onPressed: () => _showEditUserDialog(u),
                                    ),
                                  if (_canManageUsers)
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.inbox, size: 14, color: Colors.cyanAccent),
                                      label: const Text("Check Inbox", style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                                      onPressed: () => _showUserInboxDialog(u),
                                    ),
                                  ActionChip(
                                    backgroundColor: const Color(0xFF2C2C3E),
                                    avatar: const Icon(Icons.send, size: 14, color: Colors.lightGreenAccent),
                                    label: const Text("Send My Reward", style: TextStyle(color: Colors.lightGreenAccent, fontSize: 11)),
                                    onPressed: () => _showTransferOwnBalanceDialog(Map<String, dynamic>.from(u)),
                                  ),
                                  if (_canManageUsers) ...[
                                    ActionChip(
                                      backgroundColor: (u["isOfficial"] == true || u["isAgent"] == true || u["isAppAdmin"] == true)
                                          ? const Color(0xFF7B1FA2).withOpacity(0.35)
                                          : const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.verified, size: 14, color: Color(0xFFE040FB)),
                                      label: Text(
                                        u["isOfficial"] == true ? "★ Official" : "Official Badge",
                                        style: const TextStyle(color: Color(0xFFE040FB), fontSize: 11, fontWeight: FontWeight.bold),
                                      ),
                                      onPressed: () => _showToggleOfficialBadgeDialog(u),
                                    ),
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.checkroom, size: 14, color: Color(0xFF00E5FF)),
                                      label: const Text("Dressup", style: TextStyle(color: Color(0xFF00E5FF), fontSize: 11)),
                                      onPressed: () => _showAssignDressupDialog(u),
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
                                      label: const Text("Assign VIP", style: TextStyle(color: Colors.amber, fontSize: 11)),
                                      onPressed: () => _showAssignVipDialog(u),
                                    ),
                                  ],
                                  if (_canManageCoins)
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.paid, size: 14, color: Colors.greenAccent),
                                      label: const Text("Credit Coins", style: TextStyle(color: Colors.greenAccent, fontSize: 11)),
                                      onPressed: () => _showDirectApproveCoinsDialog(u),
                                    ),
                                  if (_canManageAgencies)
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.business_center, size: 14, color: Colors.cyanAccent),
                                      label: const Text("Agency", style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                                      onPressed: () => _showAssignAgencyDialog(u),
                                    ),
                                  if (_canManageRooms)
                                    ActionChip(
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      avatar: const Icon(Icons.wallpaper, size: 14, color: Colors.cyanAccent),
                                      label: const Text("Skin", style: TextStyle(color: Colors.cyanAccent, fontSize: 11)),
                                      onPressed: () => _showAssignSkinDialog(u),
                                    ),
                                  if (_canBanUsers)
                                    ActionChip(
                                      backgroundColor: isBlocked ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                                      avatar: Icon(isBlocked ? Icons.lock_open : Icons.block, size: 14, color: isBlocked ? Colors.greenAccent : Colors.redAccent),
                                      label: Text(isBlocked ? "Unblock" : "Block", style: TextStyle(color: isBlocked ? Colors.greenAccent : Colors.redAccent, fontSize: 11)),
                                      onPressed: () => toggleBlockUser(u["_id"], isBlocked),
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

  // Agencies Tab View
  Widget _buildAgentsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 15, 15, 5),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6B48FF),
              minimumSize: const Size(double.infinity, 46),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.person_add_alt_1, color: Colors.white, size: 20),
            label: const Text("Designate / Create New Agent", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
            onPressed: _showCreateAgentDialog,
          ),
        ),
        Expanded(
          child: isLoadingAgents
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)))
              : agentsList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.business_center_outlined, color: Colors.white38, size: 48),
                          SizedBox(height: 10),
                          Text("No agents created under this admin yet.", style: TextStyle(color: Colors.white54, fontSize: 14)),
                          SizedBox(height: 4),
                          Text("Click above to designate a user as Agent.", style: TextStyle(color: Colors.white38, fontSize: 12)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                      itemCount: agentsList.length,
                      itemBuilder: (context, i) {
                        final ag = agentsList[i];
                        final userCount = ag["userCount"] ?? 0;
                        final img = (ag["profileImage"] ?? "").toString();

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1E1E2C),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: const Color(0xFF2C2C3E),
                                backgroundImage: img.isNotEmpty ? NetworkImage(Constant.resolveImage(img)) : null,
                                radius: 24,
                                child: img.isEmpty ? const Icon(Icons.business_center, color: Colors.cyanAccent) : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      ag["name"] ?? "Agency",
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                                    ),
                                    Text(
                                      "UID: ${ag["uniqueId"] ?? "N/A"} | ${ag["email"] ?? "No Email"}",
                                      style: const TextStyle(color: Colors.white54, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Colors.cyan.withOpacity(0.15),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.cyanAccent.withOpacity(0.4)),
                                      ),
                                      child: Text(
                                        "$userCount Assigned Hosts",
                                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 10, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.person_remove_outlined, color: Colors.redAccent),
                                tooltip: "Revoke Agent Privileges",
                                onPressed: () => _removeAgent(ag["_id"], ag["name"] ?? "Agent"),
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

  // Admins Tab View
  Widget _buildAdminsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Add Admin Email Box
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2C),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF6B48FF).withOpacity(0.4)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.person_add_alt_1, color: Color(0xFF6B48FF), size: 20),
                    SizedBox(width: 8),
                    Text("Add Admin by Email", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isCoAdmin && !isOwner
                      ? "Users added here will receive Limited Admin access only (cannot add Admins, mint Coins/Diamonds, or change VIP)."
                      : "Users with this email will immediately be authorized as Limited App Admins.",
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _newAdminEmailController,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          hintText: "admin@example.com",
                          hintStyle: const TextStyle(color: Colors.white38),
                          filled: true,
                          fillColor: const Color(0xFF2C2C3E),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6B48FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      ),
                      onPressed: () => _addAdminEmail(_newAdminEmailController.text),
                      child: const Text("Add Admin", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: () => setState(() => _showAddAdminPerms = !_showAddAdminPerms),
                  child: Row(
                    children: [
                      Icon(_showAddAdminPerms ? Icons.expand_less : Icons.tune, color: Colors.amberAccent, size: 18),
                      const SizedBox(width: 6),
                      Text(
                        _showAddAdminPerms ? "Hide Permissions & Limits" : "Configure Permissions & Limits",
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                if (_showAddAdminPerms) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: _permissionMeta.map((meta) {
                      final k = meta["key"]!;
                      final callerHolds = _hasPerm(k);
                      final selected = _newAdminPermissions[k] == true;
                      return FilterChip(
                        selected: selected,
                        selectedColor: const Color(0xFF6B48FF).withOpacity(0.4),
                        backgroundColor: const Color(0xFF2C2C3E),
                        checkmarkColor: Colors.white,
                        label: Text(
                          meta["label"]!,
                          style: TextStyle(color: callerHolds ? Colors.white : Colors.white38, fontSize: 11),
                        ),
                        onSelected: callerHolds
                            ? (val) => setState(() => _newAdminPermissions[k] = val)
                            : null,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _buildTextField("Mint/Day", _newMaxCoinMintController, isNum: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildTextField("Max Coin Tx", _newMaxCoinTransferController, isNum: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildTextField("Max Dia Tx", _newMaxDiamondTransferController, isNum: true)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text("Tip: -1 = Unlimited", style: TextStyle(color: Colors.white38, fontSize: 10)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 25),

          // Configured Admin Emails List
          const Text("Configured Admin Emails", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          if (isLoadingAdmins)
            const Center(child: CircularProgressIndicator(color: Color(0xFF6B48FF)))
          else if (adminEmails.isEmpty)
            const Text("No specific admin emails configured yet.", style: TextStyle(color: Colors.white54, fontSize: 13))
          else
            ...adminEmails.map((item) {
              final em = (item["email"] ?? "").toString().toLowerCase().trim();
              final bool isPrimaryTarget = em == "droy1998dipak@gmail.com";
              final bool isProtectedEmail = protectedEmails.contains(em) ||
                  isPrimaryTarget ||
                  em == "devenmori@gmail.com" ||
                  em == "p40349150@gmail.com";
              final bool canRemove = isPrimaryOwner ? !isPrimaryTarget : (!isProtectedEmail && em.isNotEmpty);
              final bool canEditPerms = !isProtectedEmail && em.isNotEmpty;
              final itemPerms = _extractPermissions(item["permissions"]);
              final itemLimits = _extractLimits(item["limits"]);
              final activePermLabels = _permissionMeta
                  .where((m) => itemPerms[m["key"]] == true)
                  .map((m) => m["label"]!.replaceAll("Manage ", ""))
                  .toList();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.mail_outline, color: Colors.amberAccent, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item["email"] ?? "", style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500)),
                          Text(
                            isPrimaryTarget
                                ? "Primary Owner (Protected)"
                                : (isProtectedEmail ? (item["label"] ?? "Super Admin") : (item["label"] ?? "Limited Admin")),
                            style: TextStyle(color: isProtectedEmail ? Colors.greenAccent : Colors.white54, fontSize: 10),
                          ),
                          if (!isProtectedEmail)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                "${activePermLabels.isEmpty ? 'No permissions' : activePermLabels.join(' • ')} | Mint/d: ${itemLimits['maxCoinMintPerDay'] == -1 ? '∞' : itemLimits['maxCoinMintPerDay']}",
                                style: const TextStyle(color: Colors.cyanAccent, fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (canEditPerms)
                      IconButton(
                        tooltip: "Edit Permissions & Limits",
                        icon: const Icon(Icons.tune, color: Colors.amberAccent, size: 20),
                        onPressed: () => _showEditAdminPermissionsDialog(Map<String, dynamic>.from(item)),
                      ),
                    if (canRemove)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onPressed: () => _removeAdminEmail(item["email"]),
                      )
                    else
                      const Icon(Icons.lock_outline, color: Colors.white38, size: 18),
                  ],
                ),
              );
            }).toList(),

          const SizedBox(height: 25),

          // Active App Admins
          const Text("Active App Admins in System", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          if (appAdmins.isEmpty)
            const Text("No active app admins found in users collection.", style: TextStyle(color: Colors.white54, fontSize: 13))
          else
            ...appAdmins.map((adm) {
              final admEmail = (adm["email"] ?? "").toString().toLowerCase().trim();
              final admId = (adm["_id"] ?? "").toString().trim();
              final bool isPrimaryTarget = admEmail == "droy1998dipak@gmail.com";
              final bool isProtectedAdm = protectedEmails.contains(admEmail) ||
                  isPrimaryTarget ||
                  admEmail == "devenmori@gmail.com" ||
                  admEmail == "p40349150@gmail.com";
              final bool canRemoveActive = isPrimaryOwner && !isPrimaryTarget && admId.isNotEmpty;
              final bool canEditActivePerms = !isProtectedAdm && admEmail.isNotEmpty;
              final admPerms = _extractPermissions(adm["permissions"]);
              final admActivePerms = _permissionMeta
                  .where((m) => admPerms[m["key"]] == true)
                  .map((m) => m["label"]!.replaceAll("Manage ", ""))
                  .toList();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Builder(builder: (context) {
                      final admImg = (adm["profileImage"] ?? adm["image"] ?? "").toString();
                      return CircleAvatar(
                        backgroundColor: const Color(0xFF2C2C3E),
                        backgroundImage: admImg.isNotEmpty ? NetworkImage(Constant.resolveImage(admImg)) : null,
                        radius: 18,
                        child: admImg.isEmpty ? const Icon(Icons.shield, color: Colors.amberAccent, size: 16) : null,
                      );
                    }),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(adm["name"] ?? "Admin", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                          Text("${adm["email"] ?? "No Email"} | UID: ${adm["uniqueId"] ?? "N/A"}", style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          if (!isProtectedAdm)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                admActivePerms.isEmpty ? "No permissions" : admActivePerms.join(" • "),
                                style: const TextStyle(color: Colors.cyanAccent, fontSize: 10),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (canEditActivePerms)
                      IconButton(
                        tooltip: "Edit Permissions & Limits",
                        icon: const Icon(Icons.tune, color: Colors.amberAccent, size: 20),
                        onPressed: () => _showEditAdminPermissionsDialog(
                          Map<String, dynamic>.from(adm),
                          targetUserId: admId,
                        ),
                      ),
                    if (canRemoveActive)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                        onPressed: () => _removeAdminEmail(admEmail, targetUserId: admId),
                      )
                    else
                      const Icon(Icons.verified_user, color: Colors.greenAccent, size: 20),
                  ],
                ),
              );
            }).toList(),
        ],
      ),
    );
  }
}
