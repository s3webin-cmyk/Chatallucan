import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class MemberGroupDialog extends StatelessWidget {
  const MemberGroupDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Member group",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: const Icon(Icons.close, color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: const [
                Text(
                  "Today's Task Progress",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
                Text(
                  "Intimacy +40",
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.pinkAccent),
                ),
              ],
            ),
            const SizedBox(height: 15),
            _buildDailyTaskItem("Take the mic 10 mins", "0/1", 10),
            const SizedBox(height: 10),
            _buildDailyTaskItem("Take the mic 30 mins", "0/1", 20),
            const SizedBox(height: 10),
            _buildDailyTaskItem("Share the room", "0/1", 10),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyTaskItem(String taskName, String progress, int reward) {
    bool isCompleted = progress == "1/1";
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  taskName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.black87),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.favorite, color: Colors.pinkAccent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "+$reward Intimacy",
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.pinkAccent),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Row(
            children: [
              Text(
                progress,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black54),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: isCompleted ? null : () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: isCompleted ? Colors.grey.shade300 : const Color(0xFF7B3AF5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  elevation: 0,
                ),
                child: Text(
                  isCompleted ? "Done" : "Go",
                  style: TextStyle(color: isCompleted ? Colors.grey : Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
