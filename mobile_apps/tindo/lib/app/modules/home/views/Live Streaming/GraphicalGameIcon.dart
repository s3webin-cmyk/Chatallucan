import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class GraphicalGameIcon extends StatelessWidget {
  final String title;

  const GraphicalGameIcon({Key? key, required this.title}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (title == "PK" || title == "Room PK" || title == "PK Battle") {
      return Container(
        height: 52,
        width: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.purple.withOpacity(0.4),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
          border: Border.all(color: Colors.amberAccent.withOpacity(0.6), width: 1.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: AppMediaImage("Images/icon_pk_3d.jpg", fit: BoxFit.cover),
        ),
      );
    }

    // Default gradient and icon
    List<Color> gradientColors = [Colors.orangeAccent, Colors.deepOrange];
    String emoji = "🎮";

    switch (title) {
      case "Truth & Dare":
        gradientColors = [Colors.purpleAccent, Colors.deepPurple];
        emoji = "🍾";
        break;
      case "Undercover":
        gradientColors = [Colors.brown.shade400, Colors.brown.shade800];
        emoji = "🕵️";
        break;
      case "Dominoes":
        gradientColors = [Colors.tealAccent, Colors.teal];
        emoji = "🁣";
        break;
      case "Draw & guess":
      case "Draw & Guess":
        gradientColors = [Colors.blueAccent, Colors.blue];
        emoji = "🎨";
        break;
      case "Ludo":
        gradientColors = [Colors.redAccent, Colors.red];
        emoji = "🎲";
        break;
      case "Blind Pick":
      case "Blind date":
        gradientColors = [Colors.pinkAccent, Colors.pink];
        emoji = "💌";
        break;
      case "Talent":
        gradientColors = [Colors.orangeAccent, Colors.orange];
        emoji = "🎤";
        break;
      case "Video":
      case "Video Room":
        gradientColors = [const Color(0xFF00C6FF), const Color(0xFF0072FF)];
        emoji = "📹";
        break;
      case "Snakes & ladders":
      case "Snakes & Ladders":
        gradientColors = [Colors.greenAccent, Colors.green];
        emoji = "🐍";
        break;
      case "Carrom":
        gradientColors = [Colors.amber, Colors.deepOrange];
        emoji = "🎯";
        break;
      case "No bomb":
      case "No.Bomb":
        gradientColors = [Colors.blue, Colors.indigo];
        emoji = "💣";
        break;
      case "Yummy crush":
      case "Yummy Crush":
        gradientColors = [Colors.orange, Colors.redAccent];
        emoji = "🍬";
        break;
      case "Music":
        gradientColors = [Colors.black87, Colors.black];
        emoji = "🎵";
        break;
      case "Chat":
        gradientColors = [const Color(0xFF7B3AF5), const Color(0xFF512DA8)];
        emoji = "💬";
        break;
      case "Lucky Wheel":
        gradientColors = [Colors.yellow, Colors.orange];
        emoji = "🎡";
        break;
      case "Calculator":
        gradientColors = [Colors.blueGrey, Colors.black87];
        emoji = "7️⃣";
        break;
      case "Sound effect":
        gradientColors = [Colors.orangeAccent, Colors.deepOrange];
        emoji = "🥁";
        break;
      case "Lucky bag":
        gradientColors = [Colors.amberAccent, Colors.orange];
        emoji = "💰";
        break;
      case "Turntable":
        gradientColors = [Colors.orangeAccent, Colors.red];
        emoji = "📀";
        break;
      default:
        gradientColors = [Colors.grey, Colors.blueGrey];
        emoji = "🎮";
        break;
    }

    return Container(
      height: 52,
      width: 52,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withOpacity(0.5),
            blurRadius: 6,
            offset: const Offset(0, 3),
          )
        ],
        border: Border.all(color: Colors.white24, width: 1.5),
      ),
      child: Center(
        child: Text(
          emoji,
          style: const TextStyle(fontSize: 26),
        ),
      ),
    );
  }
}
