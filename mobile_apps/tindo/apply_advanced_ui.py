import re
import sys

def update_audio_screen():
    path = "lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart"
    with open(path, "r", encoding="utf-8") as f:
        content = f.read()

    # 1. Add imports if not present
    new_imports = """import 'LuxuryGiftSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'PkRewardDialog.dart';
import 'LuxuryEmojiSheet.dart';
"""
    if "LuxuryGiftSheet.dart" not in content:
        content = new_imports + content

    # 2. Add _activeGiftAnimation state variable
    if "Widget? _activeGiftAnimation;" not in content:
        content = content.replace(
            "class _AudioLiveScreenState extends State<AudioLiveScreen> {",
            "class _AudioLiveScreenState extends State<AudioLiveScreen> {\n  Widget? _activeGiftAnimation;\n"
        )

    # 3. Add _handleSendLuxuryGift method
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

    if (_pkActive) {
      setState(() {
        if (recipientId == _pkChallenger1Id) {
          _pkScore1 += gift.diamondPrice * multiplier;
        } else {
          _pkScore2 += gift.diamondPrice * multiplier;
        }
      });
    }

    Fluttertoast.showToast(msg: "Sent ${gift.name} x$multiplier!");
  }
"""
    if "_handleSendLuxuryGift(" not in content:
        content = content.replace(
            "class _AudioLiveScreenState extends State<AudioLiveScreen> {",
            "class _AudioLiveScreenState extends State<AudioLiveScreen> {" + method_code
        )

    # 4. In stack, add _activeGiftAnimation
    if "if (_activeGiftAnimation != null) _activeGiftAnimation!," not in content:
        content = content.replace(
            "if (isGiftShowing) renderGiftOverlay(),",
            "if (isGiftShowing) renderGiftOverlay(),\n          if (_activeGiftAnimation != null) _activeGiftAnimation!,"
        )

    # 5. Replace PK Battle Panel with Image 4 design
    old_pk_panel_pattern = re.compile(r'Widget _buildPKBattlePanel\(\)\s*\{[\s\S]*?\n  \}', re.MULTILINE)
    new_pk_panel = """Widget _buildPKBattlePanel() {
    return GestureDetector(
      onTap: () {
        PkRewardDialog.show(context, diamondCount: 4);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF1B142B).withOpacity(0.92),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF9C27B0), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6A1B9A).withOpacity(0.5),
              blurRadius: 15,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top badges matching Image 4
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF512DA8)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.calculate_outlined, color: Colors.white, size: 12),
                      SizedBox(width: 4),
                      Text("Calculator ranking", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF00ACC1), Color(0xFFFFB300)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text("Gift PK", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Avatars facing each other: Orange Flaming Ring vs Cyan Glowing Ring with VS in center
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Challenger 1 (Left) with +20% tag and flaming orange border
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFF6D00), width: 2.5),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFFFF6D00).withOpacity(0.6), blurRadius: 10, spreadRadius: 1),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundImage: _pkChallenger1Image.isNotEmpty ? NetworkImage(_pkChallenger1Image) : null,
                        backgroundColor: Colors.purple,
                        child: _pkChallenger1Image.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      left: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("+20%", style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),

                // Center glowing VS
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD54F), Color(0xFFFF6F00)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 8),
                    ],
                  ),
                  child: const Text(
                    "VS",
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13, fontStyle: FontStyle.italic),
                  ),
                ),

                // Challenger 2 (Right) with +20% tag and cyan glowing border
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF00E5FF), width: 2.5),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.6), blurRadius: 10, spreadRadius: 1),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundImage: _pkChallenger2Image.isNotEmpty ? NetworkImage(_pkChallenger2Image) : null,
                        backgroundColor: Colors.blueAccent,
                        child: _pkChallenger2Image.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("+20%", style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Progress Bar matching Image 4 with scores
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 14,
                color: Colors.black38,
                child: Row(
                  children: [
                    Expanded(
                      flex: _pkScore1 <= 0 && _pkScore2 <= 0 ? 1 : math.max(1, _pkScore1),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF3949AB)]),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "PK ${_pkScore1 > 0 ? '${_pkScore1}K' : '318K'}",
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Container(width: 2, color: Colors.white),
                    Expanded(
                      flex: _pkScore1 <= 0 && _pkScore2 <= 0 ? 1 : math.max(1, _pkScore2),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.centerRight,
                        child: Text(
                          "${_pkScore2 > 0 ? '${_pkScore2}K' : '655K'} PK",
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),

            // Timer: 27s
            Text(
              "${_pkSecondsLeft > 0 ? _pkSecondsLeft : 27}s",
              style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }"""
    content = old_pk_panel_pattern.sub(new_pk_panel, content)

    # 6. Update Header & Host Profile Banner (Image 2)
    # Search for userProfile.value in the top header and replace with luxury banner
    top_header_pattern = re.compile(
        r'// Top Bar[\s\S]*?// Seat Grid',
        re.MULTILINE
    )

    new_top_header = """// Top Bar matching Image 2 & Image 1
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Host Luxury Profile Banner (Image 2)
                          GestureDetector(
                            onTap: () {
                              Get.bottomSheet(
                                RoomProfileBottomSheet(
                                  mongoID: widget.mongoID,
                                  isHost: widget.clientRole == ClientRole.Broadcaster,
                                  onMuteCountChanged: (count) {
                                    setState(() => activeMicCount = count);
                                  },
                                  onThemeChanged: (theme) {
                                    if (mounted) setState(() => activeSkin = theme);
                                  },
                                ),
                                isScrollControlled: true,
                              );
                            },
                            child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.centerLeft,
                              children: [
                                // Luxury Golden/Bronze Banner
                                Container(
                                  margin: const EdgeInsets.only(left: 20),
                                  padding: const EdgeInsets.fromLTRB(26, 4, 10, 4),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFD4AF37), Color(0xFF996515)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.4),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            userName.length > 8 ? "${userName.substring(0, 8)}..." : userName,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontStyle: FontStyle.italic,
                                              fontSize: 12,
                                              shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 1))],
                                            ),
                                          ),
                                          Text(
                                            "ID:${userID.isNotEmpty ? userID : widget.channelName}",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(width: 6),
                                      // Level circle
                                      Container(
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: const LinearGradient(colors: [Color(0xFF00E676), Color(0xFF00B0FF)]),
                                          border: Border.all(color: Colors.amber, width: 1.2),
                                        ),
                                        child: Text(
                                          "${userLevel.value}",
                                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      // VIP golden card badge
                                      const Icon(Icons.confirmation_num_rounded, color: Colors.amberAccent, size: 14),
                                      const SizedBox(width: 2),
                                      const Text("💎", style: TextStyle(fontSize: 10)),
                                    ],
                                  ),
                                ),

                                // Avatar with Ornate Gold Crown Frame (Image 2)
                                Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    CircleAvatar(
                                      backgroundImage: NetworkImage(userProfile.value),
                                      radius: 17,
                                    ),
                                    SizedBox(
                                      width: 46,
                                      height: 46,
                                      child: Image.asset(
                                        "Images/icon_profile_frame_gold.jpg",
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Top Action Icons (Image 1 & Image 2)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _topLuxuryButton(Icons.people_alt_rounded, const Color(0xFF7C4DFF), () {
                                Get.bottomSheet(
                                  MemberGroupBottomSheet(
                                    hostName: userName,
                                    hostImage: userProfile.value,
                                    members: viewData.length,
                                  ),
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                );
                              }),
                              _topLuxuryButton(Icons.auto_awesome, const Color(0xFFFF5252), () {
                                Get.bottomSheet(
                                  RoomTasksBottomSheet(
                                    hostName: widget.channelName,
                                    hostImage: userProfile.value,
                                    followers: viewData.length,
                                  ),
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                );
                              }),
                              // Share button styled matching Image 2
                              GestureDetector(
                                onTap: () {
                                  Get.bottomSheet(ShareRoomBottomSheet(
                                    friendsList: const [],
                                    onShare: (uid) {},
                                  ));
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.18),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white38, width: 1),
                                  ),
                                  child: const Icon(Icons.reply_outlined, color: Colors.white, size: 18),
                                ),
                              ),
                              _buildPopupMenu(),
                              // Red power exit button
                              GestureDetector(
                                onTap: () => showDialog(context: context, builder: (context) => backDialog()),
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 3),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(colors: [Color(0xFFE53935), Color(0xFFB71C1C)]),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white38, width: 1),
                                    boxShadow: [
                                      BoxShadow(color: Colors.red.withOpacity(0.5), blurRadius: 6),
                                    ],
                                  ),
                                  child: const Icon(Icons.power_settings_new, color: Colors.white, size: 18),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),

                      // Subrow: Trophy 2.59M > and viewer avatars with count (Image 2)
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amber.withOpacity(0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Text("🏆", style: TextStyle(fontSize: 11)),
                                SizedBox(width: 4),
                                Text("2.59M", style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                                Icon(Icons.chevron_right, color: Colors.amber, size: 12),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Text("👑", style: TextStyle(fontSize: 12)),
                          const SizedBox(width: 2),
                          const Text("🥇", style: TextStyle(fontSize: 12)),
                          const Spacer(),
                          Row(
                            children: [
                              for (int i = 0; i < math.min(3, viewData.length); i++)
                                Align(
                                  widthFactor: 0.7,
                                  child: CircleAvatar(
                                    radius: 10,
                                    backgroundImage: NetworkImage(viewData[i].image ?? ""),
                                    backgroundColor: Colors.purple,
                                  ),
                                ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  "${math.max(viewData.length, 1)}",
                                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Seat Grid"""

    if "top_header_pattern" != "":
        content = top_header_pattern.sub(new_top_header, content)

    # 7. Add _topLuxuryButton definition
    luxury_btn_code = """
  Widget _topLuxuryButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.25),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.6), width: 1.2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.3), blurRadius: 6),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      ),
    );
  }
"""
    if "_topLuxuryButton(" not in content:
        content = content.replace("Widget _topIcon(", luxury_btn_code + "\n  Widget _topIcon(")

    # 8. Replace bottom bar Recharge Bonus with Gift Button (Image 3)
    recharge_btn_pattern = re.compile(
        r'// 3D Luxury Recharge Bonus[\s\S]*?const Text\("Recharge Bonus"[\s\S]*?\),',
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

    # 9. Update Emoji Button on bottom bar to open LuxuryEmojiSheet (Image 5)
    content = content.replace(
        "_bottomControl(Icons.emoji_emotions, () {\n              _showEmojiPicker();\n            })",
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

    # 10. Right column: Chest button opens PkRewardDialog (Image 4)
    content = content.replace(
        """onTap: () {
                    Get.bottomSheet(
                      PKRewardsBottomSheet(mongoID: widget.mongoID),
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                    );
                  }""",
        """onTap: () {
                    PkRewardDialog.show(context, diamondCount: 4);
                  }"""
    )

    with open(path, "w", encoding="utf-8") as f:
        f.write(content)
    print("AudioLiveScreen.dart updated successfully!")

if __name__ == "__main__":
    update_audio_screen()
