import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'dart:math';
import 'dart:convert';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

class RoomTasksBottomSheet extends StatefulWidget {
  final String hostName;
  final String hostImage;
  final int followers;
  final String? roomId;

  const RoomTasksBottomSheet({
    Key? key,
    required this.hostName,
    required this.hostImage,
    required this.followers,
    this.roomId,
  }) : super(key: key);

  @override
  State<RoomTasksBottomSheet> createState() => _RoomTasksBottomSheetState();
}

class _RoomTasksBottomSheetState extends State<RoomTasksBottomSheet> {
  UserProfileController userProfileController = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);
  
  List<Map<String, dynamic>> dailyTasks = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRandomTasks();
  }

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  Future<void> _loadRandomTasks() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String key = 'room_tasks_$today';

    String? savedTasks = prefs.getString(key);
    if (savedTasks != null) {
      dailyTasks = List<Map<String, dynamic>>.from(json.decode(savedTasks));
      _injectUIProperties(dailyTasks);
    } else {
      // Generate new tasks for today
      dailyTasks = _generateRandomTasks();
      prefs.setString(key, json.encode(_stripUIProperties(dailyTasks)));
    }

    // Sync real progress from backend API
    try {
      String? currentUserId = prefs.getString("userid");
      if (currentUserId != null && currentUserId.isNotEmpty) {
        var url = Uri.parse("${Constant.BASE_URL}/roomTask/daily?userId=$currentUserId");
        var response = await http.get(url, headers: _authHeaders(json: true));
        if (response.statusCode == 200) {
          var resData = json.decode(response.body);
          if (resData['status'] == true && resData['tasks'] != null) {
            var srv = resData['tasks'];
            for (var task in dailyTasks) {
              int taskId = task['id'];
              if (taskId == 1 && srv['roomSharedCount'] != null) {
                task['progress'] = max(task['progress'] as int, srv['roomSharedCount'] as int);
              } else if (taskId == 2 && srv['newTagUserMicMins'] != null) {
                task['progress'] = max(task['progress'] as int, srv['newTagUserMicMins'] as int);
              } else if (taskId == 3 && srv['receivedDiamondGift'] != null) {
                task['progress'] = max(task['progress'] as int, srv['receivedDiamondGift'] as int);
              } else if (taskId == 4 && srv['sentDiamondGift'] != null) {
                task['progress'] = max(task['progress'] as int, srv['sentDiamondGift'] as int);
              } else if (taskId == 5 && srv['stayInRoomMins'] != null) {
                task['progress'] = max(task['progress'] as int, srv['stayInRoomMins'] as int);
              }
              if (task['progress'] > task['target']) {
                task['progress'] = task['target'];
              }
            }
          }
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> _generateRandomTasks() {
    List<Map<String, dynamic>> allTasks = [
      {
        "id": 1,
        "title": "Three New Tag users are following my room",
        "target": 3,
        "reward": "Romantic Rose Frame",
        "frameId": "frame_rose_gold",
        "rewardType": "frame",
        "icon": Icons.favorite,
        "color": Colors.pinkAccent
      },
      {
        "id": 2,
        "title": "New Tag user took the mic in my room for 5 mins",
        "target": 5,
        "reward": "Cyber Neon Frame",
        "frameId": "frame_cyber_neon",
        "rewardType": "frame",
        "icon": Icons.mic,
        "color": Colors.cyanAccent
      },
      {
        "id": 3,
        "title": "Received gifts from New Tag users",
        "target": 5,
        "reward": "Galactic Astral Frame",
        "frameId": "frame_galaxy_nebula",
        "rewardType": "frame",
        "icon": Icons.auto_awesome,
        "color": Colors.purpleAccent
      },
      {
        "id": 4,
        "title": "Send gifts in room",
        "target": 10,
        "reward": "Royal Golden Wings Frame",
        "frameId": "frame_royal_gold",
        "rewardType": "frame",
        "icon": Icons.card_giftcard,
        "color": Colors.amber
      },
      {
        "id": 5,
        "title": "Stay in room for 30 minutes",
        "target": 1,
        "reward": "Golden Dragon Entrance Effect",
        "frameId": "entry_golden_dragon",
        "rewardType": "animation",
        "icon": Icons.timer,
        "color": Colors.deepOrangeAccent
      },
    ];
    
    allTasks.shuffle();
    var selected = allTasks.take(4).toList(); // Take 4 tasks
    for (var task in selected) {
      task["progress"] = 0;
      task["claimed"] = false;
    }
    return selected;
  }

  void _injectUIProperties(List<Map<String, dynamic>> tasks) {
    for (var task in tasks) {
      switch (task["id"]) {
        case 1:
          task["icon"] = Icons.favorite;
          task["color"] = Colors.pinkAccent;
          break;
        case 2:
          task["icon"] = Icons.mic;
          task["color"] = Colors.cyanAccent;
          break;
        case 3:
          task["icon"] = Icons.auto_awesome;
          task["color"] = Colors.purpleAccent;
          break;
        case 4:
          task["icon"] = Icons.card_giftcard;
          task["color"] = Colors.amber;
          break;
        case 5:
          task["icon"] = Icons.timer;
          task["color"] = Colors.deepOrangeAccent;
          break;
        default:
          task["icon"] = Icons.star;
          task["color"] = Colors.amber;
      }
    }
  }

  List<Map<String, dynamic>> _stripUIProperties(List<Map<String, dynamic>> tasks) {
    return tasks.map((task) {
      return {
        "id": task["id"],
        "title": task["title"],
        "target": task["target"],
        "reward": task["reward"],
        "frameId": task["frameId"],
        "rewardType": task["rewardType"],
        "progress": task["progress"],
        "claimed": task["claimed"],
      };
    }).toList();
  }

  Future<void> _saveTasks() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String key = 'room_tasks_$today';
    prefs.setString(key, json.encode(_stripUIProperties(dailyTasks)));
  }

  // Handle actual action when user taps "Go"
  void _handleTaskAction(int index) async {
    var task = dailyTasks[index];
    int taskId = task["id"];

    switch (taskId) {
      case 1: // Share / Invite friends to follow room
        Get.back();
        await Share.share("Join ${widget.hostName}'s live room on Chat All U Can! Download now: https://chatallucan.com");
        await _recordTaskProgress(taskType: "roomSharedCount", taskId: 1, increment: 1);
        break;

      case 2: // "New Tag user took the mic in my room for 5 mins"
        Get.back();
        Fluttertoast.showToast(msg: "Join a mic seat or invite speakers on stage to complete mic tasks!");
        break;

      case 3: // "Received 50 diamonds gifts from New Tag users"
        Get.back();
        Fluttertoast.showToast(msg: "Receive gifts from audience or stage members to complete this task!");
        break;

      case 4: // "Send diamond gifts"
        Get.back();
        Fluttertoast.showToast(msg: "Tap the Gift button in the live room to send gifts!");
        break;

      case 5: // "Stay in room for 30 minutes"
        Get.back();
        Fluttertoast.showToast(msg: "Stay in the room to automatically accumulate time!");
        break;

      default:
        Get.back();
        await Share.share("Join ${widget.hostName}'s live room on Chat All U Can! https://chatallucan.com");
        await _recordTaskProgress(taskType: "roomSharedCount", taskId: taskId, increment: 1);
        break;
    }
  }

  Future<void> _recordTaskProgress({
    required String taskType,
    required int taskId,
    required int increment,
  }) async {
    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      String? currentUserId = preferences.getString("userid");
      if (currentUserId != null && currentUserId.isNotEmpty) {
        var url = Uri.parse("${Constant.BASE_URL}/roomTask/update");
        await http.post(
          url,
          headers: _authHeaders(json: true),
          body: jsonEncode({
            "userId": currentUserId,
            "taskType": taskType,
            "increment": increment,
          }),
        );
      }
    } catch (_) {}

    int tIdx = dailyTasks.indexWhere((t) => t["id"] == taskId);
    if (tIdx != -1) {
      if (!mounted) return;
      setState(() {
        dailyTasks[tIdx]["progress"] = (dailyTasks[tIdx]["progress"] + increment).clamp(0, dailyTasks[tIdx]["target"]);
      });
      _saveTasks();
      Fluttertoast.showToast(msg: "Action completed! Task progress updated.");
    }
  }

  Future<void> _claimReward(int index) async {
    var task = dailyTasks[index];
    if (task["progress"] < task["target"]) {
      Fluttertoast.showToast(msg: "Complete the task first before claiming!");
      return;
    }

    if (task["claimed"] == true) return;

    final frameId = task["frameId"] ?? "frame_royal_gold";
    final rewardName = task["reward"] ?? "Achievement Frame";

    try {
      SharedPreferences preferences = await SharedPreferences.getInstance();
      String? currentUserId = preferences.getString("userid");
      if (currentUserId != null && currentUserId.isNotEmpty) {
        var url = Uri.parse("${Constant.BASE_URL}user/claimAchievementReward");
        await http.post(
          url,
          body: jsonEncode({
            "userId": currentUserId,
            "rewardType": task["rewardType"] ?? "frame",
            "frameId": frameId,
            "rewardName": rewardName,
          }),
          headers: _authHeaders(json: true),
        );
      }
    } catch (_) {}

    Fluttertoast.showToast(
      msg: "🎉 Unlocked $rewardName! Equipped to your profile.",
      toastLength: Toast.LENGTH_LONG,
    );

    if (!mounted) return;
    setState(() {
      task["claimed"] = true;
    });
    _saveTasks();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF0E6), Color(0xFFFFFFFF)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // Header section
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF0E6),
              borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFD4AF37), width: 2),
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.3), blurRadius: 6),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.purple,
                    backgroundImage: (widget.hostImage.isNotEmpty && !widget.hostImage.endsWith('/'))
                        ? NetworkImage(Constant.resolveImage(widget.hostImage))
                        : null,
                    child: (widget.hostImage.isEmpty || widget.hostImage.endsWith('/'))
                        ? const Icon(Icons.person, color: Colors.white, size: 28)
                        : null,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (widget.hostName.isEmpty || (widget.hostName.length >= 20 && RegExp(r'^[0-9a-fA-F]+$').hasMatch(widget.hostName)))
                            ? (userName.isNotEmpty ? userName : "Room Host")
                            : widget.hostName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF8B4513),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFDAB9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              "Follower: ${widget.followers} >",
                              style: const TextStyle(color: Color(0xFF8B4513), fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFDAB9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              "Ranking >",
                              style: TextStyle(color: Color(0xFF8B4513), fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: const Icon(Icons.help_outline, color: Color(0xFF8B4513)),
                ),
              ],
            ),
          ),
          
          // Task Title Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.assignment, color: Colors.orangeAccent),
                    const SizedBox(width: 8),
                    const Text(
                      "Room task",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Text(
                  "Refresh at 23:59(UTC+5:30)",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                )
              ],
            ),
          ),

          // Task List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: dailyTasks.length,
              itemBuilder: (context, index) {
                var task = dailyTasks[index];
                return _buildTaskCard(index, task);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(int index, Map<String, dynamic> task) {
    bool isCompleted = task["progress"] >= task["target"];
    bool isClaimed = task["claimed"];
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              shape: BoxShape.circle,
            ),
            child: Icon(task["icon"], color: task["color"], size: 24),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    text: "${task['title']} ",
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                    children: [
                      TextSpan(
                        text: "(${task['progress']}/${task['target']})",
                        style: const TextStyle(color: Colors.grey, fontWeight: FontWeight.normal),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Icon(
                      task["rewardType"] == "animation" ? Icons.animation : Icons.stars_rounded,
                      color: const Color(0xFFFFB300),
                      size: 16,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        "Reward: ${task['reward']}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFFE65100),
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: isClaimed
                ? null
                : (isCompleted
                    ? () => _claimReward(index)
                    : () => _handleTaskAction(index)),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: isClaimed ? Colors.grey.shade300 : const Color(0xFF4DB8FF),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isClaimed ? "Done" : (isCompleted ? "Claim" : "Go"),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
