import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/pkBattle/controllers/pk_battle_controller.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

/// PK Battle score overlay widget — placed inside the live streaming screen.
/// Shows two host bars with scores and a countdown timer.
class PKBattleOverlay extends GetView<PKBattleController> {
  const PKBattleOverlay({Key? key}) : super(key: key);

  static int parseSideScore(dynamic side) {
    if (side is! Map) return 0;
    final raw = side['score'] ?? side['diamonds'] ?? 0;
    return num.tryParse(raw.toString())?.toInt() ?? 0;
  }

  static int computeSecondsLeft(Map<String, dynamic> battle, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final expiresAt = battle['expiresAt'] != null
        ? DateTime.tryParse(battle['expiresAt'].toString())
        : null;
    if (expiresAt != null) {
      return expiresAt.difference(current).inSeconds;
    }
    final startedAt = battle['startedAt'] != null
        ? DateTime.tryParse(battle['startedAt'].toString())
        : null;
    final durationSeconds =
        num.tryParse((battle['durationSeconds'] ?? 180).toString())?.toInt() ?? 180;
    if (startedAt != null) {
      return startedAt.add(Duration(seconds: durationSeconds)).difference(current).inSeconds;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    if (!isPKBattleActive) return const SizedBox.shrink();

    return Obx(() {
      final battle = controller.currentBattle.value;
      if (battle == null) return const SizedBox.shrink();

      final String hostAName = battle['hostA']?['name']?.toString() ?? 'Host A';
      final String hostBName = battle['hostB']?['name']?.toString() ?? 'Host B';

      final int diamondsA = parseSideScore(battle['hostA']);
      final int diamondsB = parseSideScore(battle['hostB']);
      final int total = diamondsA + diamondsB;
      final double ratioA = total > 0 ? diamondsA / total : 0.5;

      final secondsLeft = computeSecondsLeft(battle);

      if (secondsLeft <= 0) return const SizedBox.shrink();

      final mins = secondsLeft ~/ 60;
      final secs = secondsLeft % 60;

      return Container(
        margin: const EdgeInsets.only(top: 100, left: 16, right: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.pinkAccent.withOpacity(0.2), width: 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Timer
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.flash_on, color: Colors.amber, size: 16),
                const SizedBox(width: 4),
                Text(
                  'PK BATTLE ${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Score bar
            Row(
              children: [
                // Host A info
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(hostAName,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text('💎 $diamondsA',
                          style: const TextStyle(color: Colors.pinkAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
                // Battle bar
                Expanded(
                  flex: 5,
                  child: Container(
                    height: 16,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: ThemeColor.offwhite,
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: Stack(
                      children: [
                        FractionallySizedBox(
                          widthFactor: ratioA,
                          child: Container(color: Colors.pinkAccent),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FractionallySizedBox(
                            widthFactor: 1 - ratioA,
                            child: Container(color: Colors.blue),
                          ),
                        ),
                        const Center(
                          child: Text("VS", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
                // Host B info
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(hostBName,
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text('💎 $diamondsB',
                          style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold, fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }
}
