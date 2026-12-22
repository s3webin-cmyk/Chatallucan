import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class ReferEarnEventCard extends StatelessWidget {
  final String? referralCode;
  final bool compact;

  const ReferEarnEventCard({
    Key? key,
    this.referralCode,
    this.compact = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final code = (referralCode != null && referralCode!.trim().isNotEmpty)
        ? referralCode!.trim()
        : (userUniqueId.isNotEmpty ? userUniqueId : (userID.isNotEmpty ? userID.substring(0, 8) : "77237486"));
    const referralAppUrl = "https://chatallucan.com";
    final shareMessage =
        "🔥 Join me on Chat All U Can to watch live streams, chat, make friends and earn rewards!\n\n🎁 Use my Referral Code: $code to get 1,000 Diamonds bonus!\n\n👉 Download Chat All U Can now: $referralAppUrl";

    Future<void> shareViaWhatsApp() async {
      final encoded = Uri.encodeComponent(shareMessage);
      try {
        final uri = Uri.parse("whatsapp://send?text=$encoded");
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
          return;
        }
      } catch (_) {}
      try {
        await launchUrl(Uri.parse("https://wa.me/?text=$encoded"), mode: LaunchMode.externalApplication);
      } catch (_) {
        Share.share(shareMessage, subject: "Join Chat All U Can - Earn 1,000 Diamonds");
      }
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F1147), Color(0xFF3E1874), Color(0xFF140B29)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.purpleAccent.withOpacity(0.4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF7B3AF5).withOpacity(0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF00E5FF), Color(0xFF2979FF)]),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          "Refer & Earn Event",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF00E676), Color(0xFF00C853)]),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            "ALWAYS ON",
                            style: TextStyle(color: Colors.black, fontSize: 8.5, fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Invite friends & earn 1,000 Diamonds per signup!",
                      style: TextStyle(color: Colors.white70, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.cyanAccent.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.cyanAccent.withOpacity(0.45)),
                ),
                child: const Text(
                  "💎 +1,000",
                  style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.38),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const Icon(Icons.vpn_key_rounded, color: Color(0xFFFFD700), size: 15),
                const SizedBox(width: 6),
                const Text("Code: ", style: TextStyle(color: Colors.white70, fontSize: 12)),
                Expanded(
                  child: Text(
                    code,
                    style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 13.5, letterSpacing: 0.8),
                  ),
                ),
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: shareMessage));
                    Fluttertoast.showToast(msg: "Referral link copied!", backgroundColor: Colors.green);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFF00B0FF)]),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Text(
                      "Copy Link",
                      style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: shareViaWhatsApp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1DB954),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.chat_rounded, color: Colors.white, size: 16),
                  label: const Text("WhatsApp", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => Share.share(shareMessage, subject: "Join Chat All U Can - Earn 1,000 Diamonds"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE91E63),
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  icon: const Icon(Icons.share_rounded, color: Colors.white, size: 16),
                  label: const Text("Share Invite", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
