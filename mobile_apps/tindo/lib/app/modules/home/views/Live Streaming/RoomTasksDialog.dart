import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class RoomTasksDialog extends StatefulWidget {
  final String liveStreamingId;
  final int stayDurationSeconds;
  final int messagesCount;
  final int giftCount;
  final int shareCount;
  final Function(int expGained)? onExpClaimed;

  const RoomTasksDialog({
    Key? key,
    required this.liveStreamingId,
    this.stayDurationSeconds = 0,
    this.messagesCount = 0,
    this.giftCount = 0,
    this.shareCount = 0,
    this.onExpClaimed,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    required String liveStreamingId,
    int stayDurationSeconds = 0,
    int messagesCount = 0,
    int giftCount = 0,
    int shareCount = 0,
    Function(int expGained)? onExpClaimed,
  }) {
    showDialog(
      context: context,
      builder: (context) => RoomTasksDialog(
        liveStreamingId: liveStreamingId,
        stayDurationSeconds: stayDurationSeconds,
        messagesCount: messagesCount,
        giftCount: giftCount,
        shareCount: shareCount,
        onExpClaimed: onExpClaimed,
      ),
    );
  }

  @override
  State<RoomTasksDialog> createState() => _RoomTasksDialogState();
}

class _RoomTasksDialogState extends State<RoomTasksDialog> {
  final GetStorage _storage = GetStorage();
  late String _todayKey;
  Set<int> _claimedTaskIds = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _todayKey = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
    _loadClaimedTasks();
  }

  void _loadClaimedTasks() {
    List<dynamic> saved = _storage.read('claimed_tasks_${_todayKey}_$userID') ?? [];
    setState(() {
      _claimedTaskIds = saved.map<int>((e) => int.tryParse(e.toString()) ?? 0).toSet();
    });
  }

  void _saveClaimedTasks() {
    _storage.write('claimed_tasks_${_todayKey}_$userID', _claimedTaskIds.toList());
  }

  void _claimTask(int taskId, int rewardExp, String title) async {
    setState(() {
      _claimedTaskIds.add(taskId);
      _saveClaimedTasks();
    });

    try {
      liveSocket.emit("addRoomExp", {
        "liveStreamingId": widget.liveStreamingId,
        "expAmount": rewardExp,
        "userName": userName,
      });

      await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/addRoomExp"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "liveStreamingId": widget.liveStreamingId,
          "userId": userID,
          "userName": userName,
          "expAmount": rewardExp,
        }),
      );
    } catch (_) {}

    widget.onExpClaimed?.call(rewardExp);

    Fluttertoast.showToast(
      msg: "+$rewardExp EXP Claimed! Room Fan Level Upgraded ⭐",
      backgroundColor: const Color(0xFF673AB7),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isStayCompleted = widget.stayDurationSeconds >= 300; // 5 mins
    bool isGiftCompleted = widget.giftCount >= 1;
    bool isMsgCompleted = widget.messagesCount >= 5;
    bool isShareCompleted = widget.shareCount >= 1;

    final List<Map<String, dynamic>> tasks = [
      {
        "id": 1,
        "title": "Stay in room for 5 mins",
        "rewardExp": 100,
        "isCompleted": isStayCompleted,
        "subtitle": isStayCompleted
            ? "Completed (5/5 mins)"
            : "Remaining: ${((300 - widget.stayDurationSeconds) / 60).ceil()} min",
      },
      {
        "id": 2,
        "title": "Send 1 gift in room",
        "rewardExp": 200,
        "isCompleted": isGiftCompleted,
        "subtitle": "${widget.giftCount}/1 sent",
      },
      {
        "id": 3,
        "title": "Send 5 messages in chat",
        "rewardExp": 150,
        "isCompleted": isMsgCompleted,
        "subtitle": "${widget.messagesCount}/5 messages",
      },
      {
        "id": 4,
        "title": "Share room with friends",
        "rewardExp": 100,
        "isCompleted": isShareCompleted,
        "subtitle": "${widget.shareCount}/1 shared",
      },
    ];

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1B2E),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFF3F3B5C), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.6),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header (Image 2)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: const [
                    Icon(Icons.military_tech, color: Color(0xFFFFB300), size: 26),
                    SizedBox(width: 8),
                    Text(
                      "Room Daily Tasks",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: const Icon(Icons.close, color: Colors.white70, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              "Complete tasks to upgrade room fan level & earn rewards",
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 16),

            // Tasks List
            ...tasks.map((task) {
              final taskId = task["id"] as int;
              final title = task["title"] as String;
              final rewardExp = task["rewardExp"] as int;
              final isCompleted = task["isCompleted"] as bool;
              final isClaimed = _claimedTaskIds.contains(taskId);
              final subtitle = task["subtitle"] as String;

              return Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF28243D),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.star, color: Color(0xFFFFB300), size: 14),
                              const SizedBox(width: 4),
                              Text(
                                "+$rewardExp EXP",
                                style: const TextStyle(
                                  color: Color(0xFFFFB300),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "($subtitle)",
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isClaimed
                            ? Colors.grey[700]
                            : (isCompleted ? const Color(0xFFFFB300) : const Color(0xFF3F3B5C)),
                        foregroundColor: isCompleted && !isClaimed ? Colors.black : Colors.white70,
                        elevation: isCompleted && !isClaimed ? 4 : 0,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      onPressed: (isCompleted && !isClaimed)
                          ? () => _claimTask(taskId, rewardExp, title)
                          : () {
                              Get.back();
                            },
                      child: Text(
                        isClaimed ? "Claimed" : (isCompleted ? "Claim" : "Go"),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}
