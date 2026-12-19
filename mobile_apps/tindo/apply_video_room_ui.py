import re

def update_video_room():
    path = "lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart"
    with open(path, "r", encoding="utf-8") as f:
        content = f.read()

    # 1. Add imports
    new_imports = """import 'LuxuryGiftSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'PkRewardDialog.dart';
import 'LuxuryEmojiSheet.dart';
"""
    if "LuxuryGiftSheet.dart" not in content:
        content = new_imports + content

    # 2. Add _activeGiftAnimation
    if "Widget? _activeGiftAnimation;" not in content:
        content = content.replace(
            "class _VideoRoomScreenState extends State<VideoRoomScreen> {",
            "class _VideoRoomScreenState extends State<VideoRoomScreen> {\n  Widget? _activeGiftAnimation;\n"
        )

    # 3. Add _handleSendLuxuryGift
    method_code = """
  void _handleSendLuxuryGift(LuxuryGiftModel gift, String recipientId, String recipientName, String recipientImage, int multiplier) {
    try {
      liveSocket.emit("UserGift", {
        "liveStreamingId": widget.liveRoomId,
        "user": userName,
        "image": userProfile.value,
        "userID": userID,
        "receiverId": recipientId,
        "gift": {
          "name": gift.name,
          "image": gift.image,
          "coin": gift.diamondPrice,
        },
        "coin": gift.diamondPrice * multiplier,
        "count": multiplier,
      });
    } catch (e) {
      log("Socket emit gift error: $e");
    }

    setState(() {
      _activeGiftAnimation = GiftAnimationOverlay(
        senderName: userName,
        senderImage: userProfile.value,
        recipientName: recipientName,
        giftName: gift.name,
        giftImage: gift.image,
        isAsset: gift.isAsset,
        multiplier: multiplier,
        onDismiss: () {
          if (mounted) setState(() => _activeGiftAnimation = null);
        },
      );
    });

    try {
      comments.add(HostComment(
        user: userName,
        message: "sent ${gift.name} x$multiplier to $recipientName 🎁💎",
        image: userProfile.value,
      ));
    } catch (_) {}

    Fluttertoast.showToast(msg: "Sent ${gift.name} x$multiplier!");
  }
"""
    if "_handleSendLuxuryGift(" not in content:
        content = content.replace(
            "class _VideoRoomScreenState extends State<VideoRoomScreen> {",
            "class _VideoRoomScreenState extends State<VideoRoomScreen> {" + method_code
        )

    # 4. In stack add _activeGiftAnimation
    if "if (_activeGiftAnimation != null) _activeGiftAnimation!," not in content:
        content = content.replace(
            "if (isGiftShowing) renderGiftOverlay(),",
            "if (isGiftShowing) renderGiftOverlay(),\n          if (_activeGiftAnimation != null) _activeGiftAnimation!,"
        )

    # 5. Bottom bar: Replace Recharge Bonus with Gift Button
    recharge_btn_pattern = re.compile(
        r'// 3D Luxury Recharge Bonus Button[\s\S]*?const Text\("Recharge Bonus"[\s\S]*?\),',
        re.MULTILINE
    )
    new_gift_btn = """// 3D Luxury Gift Button (Image 3)
            GestureDetector(
              onTap: () {
                Get.bottomSheet(
                  LuxuryGiftSheet(
                    hostName: userName,
                    hostImage: userProfile.value,
                    hostId: widget.liveHostId,
                    seats: seats,
                    onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                      _handleSendLuxuryGift(gift, recipientId, recipientName, recipientImage, multiplier);
                    },
                  ),
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.amber, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF7C4DFF).withOpacity(0.6),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: Image.asset("Images/icon_gift_emerald_box.jpg", fit: BoxFit.cover),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text("Gift",
                      style: TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              ),
            ),"""
    content = recharge_btn_pattern.sub(new_gift_btn, content)

    # 6. Bottom bar: Emoji button opens LuxuryEmojiSheet (Image 5)
    content = content.replace(
        """_bottomControl(Icons.emoji_emotions, () {
            _showEmojiPicker();
          })""",
        """_bottomControl(Icons.emoji_emotions, () {
            LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
              try {
                liveSocket.emit("reaction", {
                  "liveRoom": widget.liveRoomId,
                  "liveStreamingId": widget.liveRoomId,
                  "emoji": emoji,
                  'userID': userID,
                });
              } catch (_) {}
              _showReaction(emoji);
            });
          })"""
    )

    # 7. Treasure chest tap in header opens PkRewardDialog (Image 4)
    content = content.replace(
        """GestureDetector(
                onTap: () {
                  Fluttertoast.showToast(msg: "Open treasure: Reach level 2 to unlock!");
                },""",
        """GestureDetector(
                onTap: () {
                  PkRewardDialog.show(context, diamondCount: 4);
                },"""
    )

    with open(path, "w", encoding="utf-8") as f:
        f.write(content)
    print("VideoRoomScreen.dart updated successfully!")

if __name__ == "__main__":
    update_video_room()
