import 'package:flutter/material.dart';

/// Shows a safe, deduplicated seat request confirmation dialog whose Accept/Decline
/// actions close only the dialog route and never pop the underlying live room screen.
Future<void> showSeatRequestDialog({
  required BuildContext context,
  required Set<String> pendingUsers,
  required String requesterId,
  required String requesterName,
  required String seatLabel,
  required VoidCallback onAccept,
  required VoidCallback onDecline,
}) async {
  final key = requesterId.isNotEmpty ? requesterId : requesterName;
  if (pendingUsers.contains(key)) return;
  pendingUsers.add(key);

  try {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1B142B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Seat Request",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          "$requesterName wants to join $seatLabel",
          style: const TextStyle(color: Colors.white70, fontSize: 15),
        ),
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white54),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              onDecline();
            },
            child: const Text("Decline", style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            onPressed: () {
              Navigator.of(dialogCtx).pop();
              onAccept();
            },
            child: const Text("Accept", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  } finally {
    pendingUsers.remove(key);
  }
}
