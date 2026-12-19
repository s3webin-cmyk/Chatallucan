import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class GameView extends StatelessWidget {
  const GameView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Games", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(15),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 15,
          mainAxisSpacing: 15,
          childAspectRatio: 0.85,
        ),
        itemCount: 6,
        itemBuilder: (context, index) {
          List<Map<String, dynamic>> games = [
            {"name": "Ludo", "color": Colors.red, "icon": Icons.casino},
            {"name": "Teen Patti", "color": Colors.green, "icon": Icons.style},
            {"name": "Carrom", "color": Colors.orange, "icon": Icons.circle},
            {"name": "UNO", "color": Colors.blue, "icon": Icons.filter_9_plus},
            {"name": "Chess", "color": Colors.purple, "icon": Icons.account_balance},
            {"name": "Poker", "color": Colors.teal, "icon": Icons.monetization_on},
          ];
          var game = games[index];
          return Container(
            decoration: BoxDecoration(
              color: game['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: game['color'].withOpacity(0.3), width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(game['icon'], size: 60, color: game['color']),
                const SizedBox(height: 15),
                Text(
                  game['name'],
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: game['color'],
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {
                    Get.snackbar("Connecting...", "Starting ${game['name']} game room",
                        snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.black87, colorText: Colors.white);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: game['color'],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  child: const Text("Play", style: TextStyle(color: Colors.white)),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
