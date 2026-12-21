import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class InviteFriendsView extends StatelessWidget {
  const InviteFriendsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    String referralLink = "https://chatallucan.com/invite?ref=USER123";

    return Scaffold(
        backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Invite Friends", style: TextStyle(fontFamily: 'abold', fontSize: 20)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Get.back(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Reward Banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [ThemeColor.pink, ThemeColor.purple]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5)),
                ],
              ),
              child: Column(
                children: [
                  const Text(
                    "Invite 1000 Friends",
                    style: TextStyle(color: Colors.white, fontSize: 22, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Earn bonus diamonds for every 100 successful referrals!",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  const SizedBox(height: 20),
                  const LinearProgressIndicator(
                    value: 0.12, // Dummy progress
                    backgroundColor: ThemeColor.white24,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "120 / 1000 Friends Invited",
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Referral Link Section
            const Text(
              "Your Referral Link",
              style: TextStyle(fontSize: 18, fontFamily: 'abold'),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
              decoration: BoxDecoration(
                color: ThemeColor.white24,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: ThemeColor.white24),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      referralLink,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: ThemeColor.white54, fontSize: 15),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: referralLink));
                      Fluttertoast.showToast(msg: "Link Copied!");
                    },
                    child: Text("Copy", style: TextStyle(color: ThemeColor.pink, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Share Buttons
            const Text(
              "Share via",
              style: TextStyle(fontSize: 18, fontFamily: 'abold'),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _shareItem(Icons.chat_bubble_outline, "WhatsApp", Colors.green, () {
                  Share.share("Check out Chat All U Can! Use my referral link: $referralLink");
                }),
                _shareItem(Icons.camera_alt_outlined, "Instagram", Colors.purple, () {
                  Share.share("Check out Chat All U Can! Use my referral link: $referralLink");
                }),
                _shareItem(Icons.email, "Gmail", Colors.red, () {
                  Share.share("Check out Chat All U Can! Use my referral link: $referralLink");
                }),
                _shareItem(Icons.link, "More", ThemeColor.pink, () {
                  Share.share("Check out Chat All U Can! Use my referral link: $referralLink");
                }),
              ],
            ),

            const SizedBox(height: 50),
            // Illustration or decorative element
            Center(
              child: Opacity(
                opacity: 0.5,
                child: AppMediaImage(AppImages.coinImages, height: 100),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shareItem(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
