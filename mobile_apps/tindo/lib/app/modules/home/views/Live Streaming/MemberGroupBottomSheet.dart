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

class MemberGroupBottomSheet extends StatefulWidget {
  final String hostName;
  final String hostImage;
  final int members;
  final String? roomId;

  const MemberGroupBottomSheet({
    Key? key,
    required this.hostName,
    required this.hostImage,
    required this.members,
    this.roomId,
  }) : super(key: key);

  @override
  State<MemberGroupBottomSheet> createState() => _MemberGroupBottomSheetState();
}

class _MemberGroupBottomSheetState extends State<MemberGroupBottomSheet> {
  UserProfileController userProfileController = Get.isRegistered<UserProfileController>()
      ? Get.find<UserProfileController>()
      : Get.put(UserProfileController(), permanent: true);
  
  List<Map<String, dynamic>> dailyTasks = [];
  bool isLoading = true;
  int totalIntimacy = 0;

  @override
  void initState() {
    super.initState();
    _loadRandomTasks();
  }

  Future<void> _loadRandomTasks() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String today = DateTime.now().toIso8601String().split('T')[0];
      String key = 'member_tasks_$today';
      String intimacyKey = 'member_intimacy_$today';

      String? savedTasks = prefs.getString(key);
      totalIntimacy = prefs.getInt(intimacyKey) ?? 0;

      if (savedTasks != null) {
        dailyTasks = List<Map<String, dynamic>>.from(json.decode(savedTasks));
        _injectUIProperties(dailyTasks);
      } else {
        // Generate new tasks for today
        dailyTasks = _generateRandomTasks();
        prefs.setString(key, json.encode(_stripUIProperties(dailyTasks)));
      }

      // Sync with backend API
      String? currentUserId = prefs.getString("userid");
      if (currentUserId != null && currentUserId.isNotEmpty) {
        var url = Uri.parse("${Constant.BASE_URL}/roomTask/daily?userId=$currentUserId");
        var response = await http.get(url, headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        });
        if (response.statusCode == 200) {
          var resData = json.decode(response.body);
          if (resData['status'] == true && resData['tasks'] != null) {
            var srv = resData['tasks'];
            if (srv['intimacyPoints'] != null && srv['intimacyPoints'] > 0) {
              totalIntimacy = max(totalIntimacy, srv['intimacyPoints'] as int);
            }
            for (var task in dailyTasks) {
              if (task['id'] == 2 && srv['sharedRoomCount'] != null) {
                task['progress'] = max(task['progress'] as int, srv['sharedRoomCount'] as int);
              } else if (task['id'] == 1 && srv['micTimeMins'] != null) {
                task['progress'] = max(task['progress'] as int, srv['micTimeMins'] as int);
              } else if (task['id'] == 3 && srv['sentDiamondGift'] != null) {
                task['progress'] = max(task['progress'] as int, srv['sentDiamondGift'] as int);
              } else if (task['id'] == 4 && srv['receivedDiamondGift'] != null) {
                task['progress'] = max(task['progress'] as int, srv['receivedDiamondGift'] as int);
              }
              if (task['progress'] > task['reward']) {
                task['progress'] = task['reward'];
              }
            }
          }
        }
      }
    } catch (e) {
      dailyTasks = _generateRandomTasks();
    }
    setState(() {
      isLoading = false;
    });
  }

  List<Map<String, dynamic>> _generateRandomTasks() {
    List<Map<String, dynamic>> allTasks = [
      {"id": 1, "title": "Take the mic 10 mins", "reward": 10, "icon": Icons.mic, "color": Colors.purpleAccent},
      {"id": 2, "title": "Share the room", "reward": 10, "icon": Icons.home, "color": Colors.blueAccent},
      {"id": 3, "title": "Send the diamond gift", "reward": 20, "icon": Icons.volunteer_activism, "color": Colors.pinkAccent},
      {"id": 4, "title": "Receive the diamond gift", "reward": 20, "icon": Icons.card_giftcard, "color": Colors.orangeAccent},
      {"id": 5, "title": "Take the mic 30 mins", "reward": 30, "icon": Icons.timer, "color": Colors.teal},
    ];
    
    allTasks.shuffle();
    var selected = allTasks.take(4).toList(); 
    for (var task in selected) {
      task["progress"] = 0;
    }
    return selected;
  }

  Future<void> _saveTasks() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String today = DateTime.now().toIso8601String().split('T')[0];
    String key = 'member_tasks_$today';
    String intimacyKey = 'member_intimacy_$today';
    prefs.setString(key, json.encode(_stripUIProperties(dailyTasks)));
    prefs.setInt(intimacyKey, totalIntimacy);
  }

  void _injectUIProperties(List<Map<String, dynamic>> tasks) {
    for (var task in tasks) {
      switch (task["id"]) {
        case 1:
          task["icon"] = Icons.mic;
          task["color"] = Colors.purpleAccent;
          break;
        case 2:
          task["icon"] = Icons.home;
          task["color"] = Colors.blueAccent;
          break;
        case 3:
          task["icon"] = Icons.volunteer_activism;
          task["color"] = Colors.pinkAccent;
          break;
        case 4:
          task["icon"] = Icons.card_giftcard;
          task["color"] = Colors.orangeAccent;
          break;
        case 5:
          task["icon"] = Icons.timer;
          task["color"] = Colors.teal;
          break;
        default:
          task["icon"] = Icons.star;
          task["color"] = Colors.grey;
      }
    }
  }

  List<Map<String, dynamic>> _stripUIProperties(List<Map<String, dynamic>> tasks) {
    return tasks.map((task) {
      return {
        "id": task["id"],
        "title": task["title"],
        "reward": task["reward"],
        "progress": task["progress"],
      };
    }).toList();
  }

  // Real action handler on task tap
  void _handleMemberTaskAction(int index) async {
    var task = dailyTasks[index];
    int taskId = task["id"];

    if (task["title"] == "Share the room" || taskId == 2) {
      Get.back();
      await Share.share("Join ${widget.hostName}'s member group and live room on Chat All U Can! Download now: https://chatallucan.com");
      
      // Update intimacy & share count in backend
      try {
        SharedPreferences preferences = await SharedPreferences.getInstance();
        String? currentUserId = preferences.getString("userid");
        if (currentUserId != null && currentUserId.isNotEmpty) {
          var url = Uri.parse("${Constant.BASE_URL}/roomTask/update");
          await http.post(
            url,
            headers: {
              "key": Constant.SECRET_KEY,
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "userId": currentUserId,
              "taskType": "sharedRoomCount",
              "increment": 1,
            }),
          );
        }
      } catch (_) {}

      setState(() {
        if (task["progress"] < task["reward"]) {
          task["progress"] += 1;
          totalIntimacy += 5;
        }
      });
      _saveTasks();
      Fluttertoast.showToast(msg: "Room shared! +5 Intimacy points awarded.");
    } else if (task["title"].toString().contains("Take the mic") || taskId == 1 || taskId == 5) {
      Get.back();
      Fluttertoast.showToast(msg: "Join a mic seat on stage to accumulate talk time!");
    } else if (task["title"].toString().contains("Send") || taskId == 3) {
      Get.back();
      Fluttertoast.showToast(msg: "Send gifts to the host or stage guests to boost intimacy!");
    } else if (task["title"].toString().contains("Receive") || taskId == 4) {
      Get.back();
      Fluttertoast.showToast(msg: "Receive diamond gifts on stage to earn intimacy!");
    }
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
          colors: [Color(0xFFFF9A9E), Color(0xFFFECFEF), Color(0xFFFFF0E6)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // Header section
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.purple,
                  backgroundImage: (widget.hostImage.isNotEmpty && !widget.hostImage.endsWith('/'))
                      ? NetworkImage(Constant.resolveImage(widget.hostImage))
                      : null,
                  child: (widget.hostImage.isEmpty || widget.hostImage.endsWith('/'))
                      ? const Icon(Icons.person, color: Colors.white, size: 30)
                      : null,
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${widget.hostName.isNotEmpty ? widget.hostName : (userName.isNotEmpty ? userName : 'Host')}'s\nMember Group",
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          "Members: ${widget.members} >",
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: const Icon(Icons.help_outline, color: Colors.white),
                ),
              ],
            ),
          ),
          
          // Task Title Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: const [
                    Icon(Icons.star, color: Colors.amber, size: 24),
                    SizedBox(width: 8),
                    Text(
                      "Today's Task Progress",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  "Intimacy points: +$totalIntimacy",
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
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
                return GestureDetector(
                  onTap: () => _handleMemberTaskAction(index),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85), // Soft white
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4),
                            ],
                          ),
                          child: Icon(task["icon"], color: task["color"], size: 24),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Text(
                            task["title"],
                            style: const TextStyle(fontSize: 15, color: Colors.black87),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          "${task['progress']} / ${task['reward']}",
                          style: const TextStyle(color: Colors.pinkAccent, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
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
