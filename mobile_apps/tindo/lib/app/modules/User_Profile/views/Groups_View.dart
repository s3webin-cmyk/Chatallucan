import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class GroupsView extends StatelessWidget {
  const GroupsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Clubs & Groups",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            Center(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: ThemeColor.blacklight,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: ThemeColor.pink.withOpacity(0.2)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.group_add, color: ThemeColor.pink, size: 50),
                    const SizedBox(height: 15),
                    const Text(
                      "Find Your Community",
                      style: TextStyle(color: Colors.white, fontSize: 22, fontFamily: 'abold'),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Join an existing club or create your own to start chatting and sharing moments together.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: ThemeColor.textGray, fontSize: 14, fontFamily: 'amidum'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 30),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 25),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "Popular Clubs",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
                ),
              ),
            ),
            const SizedBox(height: 15),
            _buildClubItem("Gamerz Den", "5.2k Members", "Gaming, Esports, Fun"),
            _buildClubItem("Music Lovers", "1.8k Members", "Songs, Vocals, Instruments"),
            _buildClubItem("Midnight Chat", "3.4k Members", "Late night talks, Friends"),
            _buildClubItem("Art & Craft", "900 Members", "Painting, Design, Creativity"),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        height: 80,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        color: Colors.black,
        child: ElevatedButton(
          onPressed: () {
            Get.snackbar("Notice", "Club creation will be available soon!", 
                backgroundColor: ThemeColor.blackback, colorText: Colors.white);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: ThemeColor.pink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          ),
          child: const Text("Create My Club", style: TextStyle(fontSize: 16, fontFamily: 'abold')),
        ),
      ),
    );
  }

  Widget _buildClubItem(String name, String members, String tags) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: ThemeColor.white10,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: ThemeColor.white10),
      ),
      child: Row(
        children: [
          Container(
            height: 50,
            width: 50,
            decoration: BoxDecoration(
              color: ThemeColor.pink.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.people, color: ThemeColor.pink),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold')),
                Text(members, style: const TextStyle(color: ThemeColor.pink, fontSize: 12)),
                Text(tags, style: TextStyle(color: ThemeColor.textGray, fontSize: 11)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: ThemeColor.textGray),
        ],
      ),
    );
  }
}
