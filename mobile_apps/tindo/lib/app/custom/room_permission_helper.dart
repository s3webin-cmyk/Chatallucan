import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class RoomPermissionHelper {
  static final Map<String, DateTime> _verifiedRoomEntries = {};
  static final Map<String, Future<bool>> _inFlightEntryChecks = {};

  static void markEntryVerified(String liveStreamingId) {
    final k = liveStreamingId.trim();
    if (k.isNotEmpty) {
      _verifiedRoomEntries[k] = DateTime.now();
    }
  }

  static void clearVerifiedEntry(String liveStreamingId) {
    _verifiedRoomEntries.remove(liveStreamingId.trim());
  }

  static bool _isRecentlyVerified(String liveStreamingId) {
    final k = liveStreamingId.trim();
    if (k.isEmpty) return false;
    final ts = _verifiedRoomEntries[k];
    if (ts == null) return false;
    if (DateTime.now().difference(ts).inMinutes >= 20) {
      _verifiedRoomEntries.remove(k);
      return false;
    }
    return true;
  }

  /// Verifies room entry permission against backend DB before letting a non-host enter.
  static Future<bool> verifyRoomEntry({
    required String liveStreamingId,
    required String hostId,
    String? hostName,
    bool forceRefresh = false,
  }) async {
    final roomKey = liveStreamingId.trim();
    if (roomKey.isEmpty) return true;
    if (hostId == userID || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))) {
      return true;
    }
    if (!forceRefresh && _isRecentlyVerified(roomKey)) {
      return true;
    }
    final existingFuture = _inFlightEntryChecks[roomKey];
    if (existingFuture != null) {
      return await existingFuture;
    }

    final future = _performVerifyRoomEntry(
      liveStreamingId: roomKey,
      hostId: hostId,
      hostName: hostName,
    );
    _inFlightEntryChecks[roomKey] = future;
    try {
      return await future;
    } finally {
      _inFlightEntryChecks.remove(roomKey);
    }
  }

  static Future<bool> _performVerifyRoomEntry({
    required String liveStreamingId,
    required String hostId,
    String? hostName,
  }) async {
    try {
      final res = await http
          .get(
            Uri.parse("${Constant.BASE_URL}liveUser/checkRoomEntry?liveStreamingId=$liveStreamingId&userId=$userID&checkType=entry"),
            headers: {"key": Constant.SECRET_KEY},
          )
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["allowed"] == false) {
          final reason = (data["reason"] ?? "").toString();
          final msg = (data["message"] ?? "Room entry is restricted").toString();
          if (reason == "followers_only") {
            final didFollow = await Get.dialog<bool>(
              AlertDialog(
                backgroundColor: const Color(0xFF1E1B2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: const Text("Followers Only Room", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                content: Text(msg, style: const TextStyle(color: Colors.white70)),
                actions: [
                  TextButton(
                    onPressed: () => Get.back(result: false),
                    child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B3AF5)),
                    onPressed: () async {
                      try {
                        await FollowRequestServices().followRequestServices(hostId);
                        Fluttertoast.showToast(msg: "Followed ${hostName ?? 'Host'}!", backgroundColor: Colors.green);
                        Get.back(result: true);
                      } catch (_) {
                        Get.back(result: false);
                      }
                    },
                    child: const Text("Follow & Enter", style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
              barrierDismissible: false,
            );
            if (didFollow == true) {
              markEntryVerified(liveStreamingId);
              return true;
            }
            return false;
          } else if (reason == "room_locked" && data["requiresPassword"] == true) {
            final passCtrl = TextEditingController();
            final unlocked = await Get.dialog<bool>(
              AlertDialog(
                backgroundColor: const Color(0xFF1E1B2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: const Text("Locked Room", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                content: TextField(
                  controller: passCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Enter room passcode",
                    hintStyle: TextStyle(color: Colors.white54),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Get.back(result: false),
                    child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B3AF5)),
                    onPressed: () async {
                      try {
                        final checkPass = await http.get(
                          Uri.parse("${Constant.BASE_URL}liveUser/checkRoomEntry?liveStreamingId=$liveStreamingId&userId=$userID&checkType=entry&password=${Uri.encodeComponent(passCtrl.text.trim())}"),
                          headers: {"key": Constant.SECRET_KEY},
                        );
                        final checkData = jsonDecode(checkPass.body);
                        if (checkData["allowed"] == true) {
                          Get.back(result: true);
                        } else {
                          Fluttertoast.showToast(msg: "Incorrect room passcode!", backgroundColor: Colors.redAccent);
                        }
                      } catch (_) {
                        Get.back(result: false);
                      }
                    },
                    child: const Text("Unlock", style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
              barrierDismissible: false,
            );
            if (unlocked == true) {
              markEntryVerified(liveStreamingId);
              return true;
            }
            return false;
          } else {
            String title = "Entry Restricted";
            if (reason == "vip_only") title = "VIP Only Room";
            else if (reason == "non_vip_only") title = "Non-VIP Only Room";
            else if (reason == "girls_only") title = "Girls Only Room";
            else if (reason == "admin_only_room") title = "Admin-Only Room 🔒";
            else if (reason == "family_only") title = "Family Members Only 🔒";
            else if (reason == "kicked_blocked") title = "Access Removed";
            else if (reason == "room_locked") title = "Room Locked 🔒";
            await Get.dialog(
              AlertDialog(
                backgroundColor: const Color(0xFF1E1B2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: Text(
                  title,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
                content: Text(msg, style: const TextStyle(color: Colors.white70)),
                actions: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B3AF5)),
                    onPressed: () => Get.back(),
                    child: const Text("OK", style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
              barrierDismissible: false,
            );
            return false;
          }
        }

        if (data["alreadyPaid"] == true) {
          markEntryVerified(liveStreamingId);
          return true;
        }

        // Paid Entry check (Video Mode or Female Audio Room = deducts diamonds from viewer ID)
        if (data["paidEntryRequired"] == true) {
          final int fee = int.tryParse((data["entryDiamondFee"] ?? 1).toString()) ?? 1;
          final String feeReason = (data["feeReason"] ?? "Paid Live Room").toString();
          bool isPaying = false;
          final paidOk = await Get.dialog<bool>(
            StatefulBuilder(
              builder: (ctx, setDialogState) => AlertDialog(
                backgroundColor: const Color(0xFF1E1B2E),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                title: Text("$feeReason Entry", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                content: Text(
                  "Joining this $feeReason deducts $fee Diamond(s) from your ID.",
                  style: const TextStyle(color: Colors.white70),
                ),
                actions: [
                  TextButton(
                    onPressed: isPaying ? null : () => Get.back(result: false),
                    child: const Text("Leave", style: TextStyle(color: Colors.white54)),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7B3AF5)),
                    onPressed: isPaying
                        ? null
                        : () async {
                            setDialogState(() => isPaying = true);
                            try {
                              final payRes = await http.post(
                                Uri.parse("${Constant.BASE_URL}liveUser/payRoomEntry"),
                                headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
                                body: jsonEncode({"userId": userID, "liveStreamingId": liveStreamingId, "fee": fee}),
                              );
                              final payData = jsonDecode(payRes.body);
                              if (payData["status"] == true) {
                                if (payData["diamond"] != null) {
                                  userDiamond.value = (payData["diamond"] as num).toInt();
                                }
                                markEntryVerified(liveStreamingId);
                                if (payData["alreadyPaid"] != true) {
                                  Fluttertoast.showToast(msg: payData["message"] ?? "$fee Diamond deducted", backgroundColor: Colors.green);
                                }
                                Get.back(result: true);
                              } else {
                                Fluttertoast.showToast(msg: payData["message"] ?? "Insufficient Diamonds!", backgroundColor: Colors.redAccent);
                                Get.back(result: false);
                              }
                            } catch (_) {
                              Get.back(result: false);
                            }
                          },
                    child: Text(isPaying ? "Joining..." : "Pay $fee 💎 & Join", style: const TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
            barrierDismissible: false,
          );
          return paidOk == true;
        }
        markEntryVerified(liveStreamingId);
      }
    } catch (_) {}
    return true;
  }

  /// Checks mic permission before joining an empty seat.
  /// Returns "allow", "request", or "deny".
  static Future<String> checkMicJoinAction({
    required String liveStreamingId,
    required String hostId,
    required String localMicPermission,
    List<dynamic> admins = const [],
  }) async {
    final isPriv = hostId.toString().trim() == userID.toString().trim() ||
        isAppAdmin.value ||
        parseSafeBool(getstorage.read("isAppAdmin")) ||
        admins.any((a) => a.toString() == userID.toString());
    if (isPriv) return "allow";

    final permLower = localMicPermission.trim().toLowerCase();
    if (permLower == "admin & host only") {
      Fluttertoast.showToast(
        msg: "Only Host & Room Admins can take a mic seat.",
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
      );
      return "deny";
    }
    if (permLower == "invite only") {
      return "request";
    }

    try {
      final res = await http
          .get(
            Uri.parse("${Constant.BASE_URL}liveUser/checkRoomEntry?liveStreamingId=$liveStreamingId&userId=$userID&checkType=mic"),
            headers: {"key": Constant.SECRET_KEY},
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["allowed"] == false) {
          final reason = (data["reason"] ?? "").toString();
          final msg = (data["message"] ?? "Mic permission restricted").toString();
          if (reason == "invite_only") return "request";
          Fluttertoast.showToast(msg: msg, backgroundColor: Colors.redAccent, textColor: Colors.white);
          return "deny";
        }
      }
    } catch (_) {}

    return permLower == "invite only" ? "request" : "allow";
  }
}

class LiveMusicModeBar extends StatelessWidget {
  final String trackTitle;
  final bool isPlaying;
  final bool isHost;
  final VoidCallback onOpenPlaylist;
  final VoidCallback? onTogglePlay;
  final VoidCallback? onExitMusicMode;

  const LiveMusicModeBar({
    Key? key,
    required this.trackTitle,
    required this.isPlaying,
    required this.isHost,
    required this.onOpenPlaylist,
    this.onTogglePlay,
    this.onExitMusicMode,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A148C), Color(0xFF880E4F)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.purpleAccent.withOpacity(0.55), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B3AF5).withOpacity(0.35),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: const BoxDecoration(
              color: Colors.white12,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPlaying ? Icons.equalizer_rounded : Icons.music_note_rounded,
              color: Colors.amberAccent,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: isHost ? onOpenPlaylist : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    "MUSIC MODE",
                    style: TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                    ),
                  ),
                  Text(
                    trackTitle.isNotEmpty
                        ? trackTitle
                        : (isHost ? "Tap to pick a song to play in room" : "Host opened Music Mode 🎵"),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
          if (isHost) ...[
            if (onTogglePlay != null)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(
                  isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                  color: Colors.white,
                  size: 26,
                ),
                onPressed: onTogglePlay,
              ),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              icon: const Icon(Icons.queue_music_rounded, color: Colors.white, size: 22),
              onPressed: onOpenPlaylist,
            ),
            if (onExitMusicMode != null)
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                onPressed: onExitMusicMode,
              ),
          ],
        ],
      ),
    );
  }
}
