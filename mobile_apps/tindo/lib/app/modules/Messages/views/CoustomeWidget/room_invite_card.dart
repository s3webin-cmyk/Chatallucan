import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/services/deep_link_room_service.dart';

/// Shared boxed room-invitation card rendered in DM chat bubbles without showing raw URL links.
class RoomInviteBoxCard extends StatelessWidget {
  final String rawMessage;

  const RoomInviteBoxCard({Key? key, required this.rawMessage}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final roomId = DeepLinkRoomService.extractRoomId(rawMessage);
    final displayText = DeepLinkRoomService.formatRoomInviteDisplayText(rawMessage);

    return Container(
      margin: const EdgeInsets.fromLTRB(6, 6, 6, 18),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.22),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amberAccent.withOpacity(0.45), width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.mic_rounded, color: Colors.amberAccent, size: 16),
              SizedBox(width: 6),
              Text(
                "Live Room Invitation",
                style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            displayText,
            style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500, height: 1.3),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: () {
              if (roomId != null && roomId.isNotEmpty) {
                DeepLinkRoomService.joinLiveRoomById(roomId);
              } else {
                Fluttertoast.showToast(msg: "Room invite link unavailable");
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFFA000)],
                ),
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.login_rounded, color: Colors.black87, size: 15),
                  SizedBox(width: 6),
                  Text(
                    "Join Room",
                    style: TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
