import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

/// Shows a shared transfer dialog allowing an Agency ID or Limited Admin
/// to send Diamonds, Coins, or owned Backpack rewards strictly from their own balance.
Future<void> showOwnBalanceTransferDialog({
  required BuildContext context,
  required Map<String, dynamic> targetUser,
  required Map<String, dynamic> senderBalance,
  required String endpointUrl,
  required String senderIdFieldName,
  required String senderIdValue,
  required void Function(Map<String, dynamic> updatedSenderBalance) onTransferred,
}) async {
  final int myDiamonds = int.tryParse("${senderBalance['diamond'] ?? 0}") ?? 0;
  final int myCoins = int.tryParse("${senderBalance['coin'] ?? 0}") ?? 0;

  final List<Map<String, String>> ownedItems = [];
  for (final id in (senderBalance['purchasedFrames'] as List? ?? [])) {
    final s = id.toString().trim();
    if (s.isNotEmpty) ownedItems.add({"type": "frame", "id": s, "label": "Frame: $s"});
  }
  for (final id in (senderBalance['purchasedAnimations'] as List? ?? [])) {
    final s = id.toString().trim();
    if (s.isNotEmpty) ownedItems.add({"type": "animation", "id": s, "label": "Entry Animation: $s"});
  }
  for (final id in (senderBalance['purchasedChatBubbles'] as List? ?? [])) {
    final s = id.toString().trim();
    if (s.isNotEmpty) ownedItems.add({"type": "bubble", "id": s, "label": "Chat Bubble: $s"});
  }

  final diamondCtrl = TextEditingController();
  final coinCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  Map<String, String>? selectedReward;
  bool isSubmitting = false;

  await showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setDialogState) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E1E2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: [
              const Icon(Icons.card_giftcard, color: Colors.amberAccent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Send to ${targetUser['name'] ?? 'User'}",
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2C2C3E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.cyanAccent.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Your Own Available Balance",
                        style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "💎 $myDiamonds Diamonds   •   ₹ $myCoins Coins",
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "🎒 Owned Rewards in Backpack: ${ownedItems.length}",
                        style: const TextStyle(color: Colors.amberAccent, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: diamondCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Diamonds to Send (Max $myDiamonds)",
                    labelStyle: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFF2C2C3E),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: coinCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Coins to Send (Max $myCoins)",
                    labelStyle: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFF2C2C3E),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                if (ownedItems.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Text(
                    "Or Transfer an Owned Reward Item:",
                    style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2C2C3E),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<Map<String, String>>(
                        isExpanded: true,
                        dropdownColor: const Color(0xFF2C2C3E),
                        hint: const Text("None (Currency only)", style: TextStyle(color: Colors.white54, fontSize: 12)),
                        value: selectedReward,
                        items: [
                          const DropdownMenuItem<Map<String, String>>(
                            value: null,
                            child: Text("None (Currency only)", style: TextStyle(color: Colors.white54, fontSize: 12)),
                          ),
                          ...ownedItems.map((item) => DropdownMenuItem<Map<String, String>>(
                                value: item,
                                child: Text(item["label"] ?? "", style: const TextStyle(color: Colors.white, fontSize: 12)),
                              )),
                        ],
                        onChanged: (val) => setDialogState(() => selectedReward = val),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Note (Optional)",
                    labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFF2C2C3E),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C853)),
              onPressed: isSubmitting
                  ? null
                  : () async {
                      final int dAmt = int.tryParse(diamondCtrl.text.trim()) ?? 0;
                      final int cAmt = int.tryParse(coinCtrl.text.trim()) ?? 0;
                      if (dAmt <= 0 && cAmt <= 0 && selectedReward == null) {
                        Fluttertoast.showToast(msg: "Enter diamonds, coins, or pick an owned reward.");
                        return;
                      }
                      if (dAmt > myDiamonds) {
                        Fluttertoast.showToast(msg: "Not enough diamonds in your ID.");
                        return;
                      }
                      if (cAmt > myCoins) {
                        Fluttertoast.showToast(msg: "Not enough coins in your ID.");
                        return;
                      }

                      setDialogState(() => isSubmitting = true);
                      try {
                        final res = await http.post(
                          Uri.parse(endpointUrl),
                          headers: AuthHeaders.headers(json: true),
                          body: jsonEncode({
                            senderIdFieldName: senderIdValue,
                            "targetUserId": targetUser["_id"],
                            "diamondAmount": dAmt,
                            "coinAmount": cAmt,
                            if (selectedReward != null) ...{
                              "rewardType": selectedReward!["type"],
                              "rewardId": selectedReward!["id"],
                            },
                            "reason": noteCtrl.text.trim(),
                          }),
                        );
                        final data = jsonDecode(res.body);
                        if (res.statusCode == 200 && data["status"] == true) {
                          final updated = Map<String, dynamic>.from(data["senderBalance"] ?? {});
                          if (updated["diamond"] is int) {
                            userDiamond.value = updated["diamond"];
                          }
                          if (updated["coin"] is int) {
                            userCoins.value = updated["coin"];
                          }
                          onTransferred(updated);
                          Fluttertoast.showToast(
                            msg: data["message"] ?? "Transfer successful!",
                            backgroundColor: Colors.green,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        } else {
                          Fluttertoast.showToast(
                            msg: data["message"] ?? "Transfer failed",
                            backgroundColor: Colors.redAccent,
                          );
                        }
                      } catch (e) {
                        Fluttertoast.showToast(msg: "Network error during transfer");
                      } finally {
                        if (ctx.mounted) setDialogState(() => isSubmitting = false);
                      }
                    },
              child: isSubmitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text("Transfer Now", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    ),
  );
}
