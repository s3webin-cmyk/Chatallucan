import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:cached_network_image/cached_network_image.dart';

class LiveStreamPlaceholder extends StatelessWidget {
  const LiveStreamPlaceholder({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Background Video Placeholder
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: NetworkImage("https://images.unsplash.com/photo-1516280440614-37939bbacd81?q=80&w=2070&auto=format&fit=crop"),
                fit: BoxFit.cover,
                opacity: 0.7,
              ),
            ),
            child: const Center(
              child: Icon(Icons.videocam_off, color: Colors.white, size: 80),
            ),
          ),

          // Top Bar (Creator Info & Viewers)
          Positioned(
            top: 50,
            left: 15,
            right: 15,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: ThemeColor.black54, borderRadius: BorderRadius.circular(30)),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 15,
                        backgroundImage: NetworkImage("https://images.unsplash.com/photo-1494790108377-be9c29b29330?q=80&w=1974&auto=format&fit=crop"),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Text("Sarah Live", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                          Text("12.5k viewers", style: TextStyle(color: ThemeColor.offwhite, fontSize: 10)),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: ThemeColor.pink, borderRadius: BorderRadius.circular(20)),
                        child: const Text("Follow", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: ThemeColor.black54, borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    children: const [
                      Icon(Icons.visibility, color: Colors.white, size: 16),
                      SizedBox(width: 5),
                      Text("1,234", style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
          ),

          // Bottom Section (Chat & Gift)
          Positioned(
            bottom: 30,
            left: 15,
            right: 15,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Chat Section
                SizedBox(
                  height: 200,
                  width: Get.width * 0.7,
                  child: ListView.builder(
                    itemCount: 5,
                    reverse: true,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: ThemeColor.black45, borderRadius: BorderRadius.circular(15)),
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: "User${index + 1}: ",
                                  style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const TextSpan(
                                  text: "This stream is amazing! 🔥",
                                  style: TextStyle(color: Colors.white, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 15),

                // Interaction Bar
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        height: 45,
                        decoration: BoxDecoration(color: ThemeColor.black54, borderRadius: BorderRadius.circular(25)),
                        child: const TextField(
                          style: TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            hintText: "Say something...",
                            hintStyle: TextStyle(color: ThemeColor.white54, fontSize: 14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    _actionButton(Icons.card_giftcard, ThemeColor.pink, () {
                      // Show Gift UI
                    }),
                    const SizedBox(width: 10),
                    _actionButton(Icons.share, Colors.blue, () {
                      // Share Live Link
                    }),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 45,
        width: 45,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }
}
