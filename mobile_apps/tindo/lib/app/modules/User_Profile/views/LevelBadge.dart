import 'package:flutter/material.dart';

class LevelBadge extends StatelessWidget {
  final int level;
  final double size;
  final bool showText;

  const LevelBadge({
    Key? key,
    required this.level,
    this.size = 24,
    this.showText = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size * 2.8,
      height: size,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _getBadgeColors(level),
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _getBadgeColors(level).last.withOpacity(0.4),
            blurRadius: 8,
            spreadRadius: 1,
          )
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _getBadgeIcon(level, size * 0.6),
          if (showText) ...[
            const SizedBox(width: 4),
            Text(
              "Lvl $level",
              style: TextStyle(
                color: Colors.white,
                fontSize: size * 0.45,
                fontFamily: 'abold',
                letterSpacing: 0.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Color> _getBadgeColors(int lvl) {
    if (lvl >= 91) return [const Color(0xFFFFD700), Color(0xFFFF1493)]; // SVIP 5: Pink-Gold
    if (lvl >= 81) return [const Color(0xFFFF8C00), Color(0xFFFFD700)]; // SVIP 4: Orange-Gold
    if (lvl >= 71) return [const Color(0xFF00BFFF), Color(0xFF1E90FF)]; // SVIP 3: Deep Sky Blue
    if (lvl >= 61) return [const Color(0xFF32CD32), Color(0xFF006400)]; // SVIP 2: Lime Green
    if (lvl >= 51) return [const Color(0xFFFF6347), Color(0xFFB22222)]; // SVIP 1: Tomato Red
    if (lvl >= 41) return [Colors.purple, Colors.deepPurple];
    if (lvl >= 31) return [Colors.blue, Colors.indigo];
    if (lvl >= 21) return [Colors.green, Colors.teal];
    if (lvl >= 11) return [Colors.orange, Colors.redAccent];
    return [Colors.grey, Colors.blueGrey];
  }

  Widget _getBadgeIcon(int lvl, double iconSize) {
    IconData iconData;
    if (lvl >= 91) {
      iconData = Icons.auto_awesome;
    } else if (lvl >= 71) {
      iconData = Icons.stars;
    } else if (lvl >= 51) {
      iconData = Icons.workspace_premium;
    } else if (lvl >= 31) {
      iconData = Icons.military_tech;
    } else {
      iconData = Icons.star;
    }
    
    return Icon(
      iconData,
      color: Colors.white,
      size: iconSize,
    );
  }
}
