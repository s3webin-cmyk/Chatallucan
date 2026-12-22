import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/custom/follow_room_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';

import 'MatchScreen.dart';

class MatchingWithUser extends StatefulWidget {
  const MatchingWithUser({Key? key}) : super(key: key);

  @override
  State<MatchingWithUser> createState() => _MatchingWithUserState();
}

class _MatchingWithUserState extends State<MatchingWithUser> with TickerProviderStateMixin {
  final HomeController homeController = Get.put(HomeController());
  late AnimationController _entryController;
  late AnimationController _sparkleController;
  late Animation<double> _leftSlide;
  late Animation<double> _rightSlide;
  late Animation<double> _heartScale;

  String _matchName = "Sofia Adams";
  String _matchImage = "";
  String _matchUserId = "";
  int _matchScore = 98;

  @override
  void initState() {
    super.initState();
    _pickRealCandidate();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _leftSlide = Tween<double>(begin: -140, end: -48).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack),
    );
    _rightSlide = Tween<double>(begin: 140, end: 48).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.2, end: 1.35), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 40),
    ]).animate(CurvedAnimation(parent: _entryController, curve: Curves.easeOut));

    _entryController.forward();
  }

  void _pickRealCandidate() {
    try {
      final list = homeController.userThumbListModel.value?.user ?? [];
      final candidates = list.where((u) => (u.userId ?? "").toString() != userID).toList();
      if (candidates.isNotEmpty) {
        final picked = candidates[math.Random().nextInt(candidates.length)];
        _matchName = (picked.name ?? "Live Star").toString();
        _matchImage = Constant.resolveImage((picked.profileImage ?? picked.coverImage ?? "").toString());
        _matchUserId = (picked.userId ?? picked.id ?? "").toString();
        _matchScore = 92 + math.Random().nextInt(8);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _entryController.dispose();
    _sparkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myImage = userProfile.value.isNotEmpty ? Constant.resolveImage(userProfile.value) : "";

    return WillPopScope(
      onWillPop: () async {
        Get.back();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0E081B),
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.95,
              colors: [
                Color(0xFF4B125D),
                Color(0xFF1E0833),
                Color(0xFF0A0412),
              ],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _sparkleController,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _MatchCelebrationPainter(progress: _sparkleController.value),
                      );
                    },
                  ),
                ),
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Get.back(),
                            icon: const Icon(Icons.arrow_back_ios_new_outlined, color: Colors.white, size: 22),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [Color(0xFFFF2D7A), Color(0xFF8A1BE3)]),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              "$_matchScore% Chemistry Match",
                              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(width: 48),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFFFF80AB), Color(0xFFFFD54F), Color(0xFF80D8FF)],
                      ).createShader(bounds),
                      child: const Text(
                        "IT'S A BLIND DATE MATCH!",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "Matched with $_matchName",
                      style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_entryController, _sparkleController]),
                        builder: (context, _) {
                          final double beat = 1.0 + math.sin(_sparkleController.value * math.pi * 2) * 0.08;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.translate(
                                offset: Offset(_leftSlide.value, 0),
                                child: _MatchAvatarCrest(
                                  imageUrl: myImage,
                                  ringColors: const [Color(0xFF00E5FF), Color(0xFF651FFF)],
                                  label: userName.isNotEmpty ? userName : "You",
                                ),
                              ),
                              Transform.translate(
                                offset: Offset(_rightSlide.value, 0),
                                child: _MatchAvatarCrest(
                                  imageUrl: _matchImage,
                                  ringColors: const [Color(0xFFFF2D7A), Color(0xFFFFB300)],
                                  label: _matchName,
                                ),
                              ),
                              Transform.scale(
                                scale: _heartScale.value * beat,
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFF1744), Color(0xFFD500F9)],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    border: Border.all(color: Colors.white, width: 2.2),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFFFF1744).withOpacity(0.65),
                                        blurRadius: 18,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: const Icon(Icons.favorite, color: Colors.white, size: 28),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        if (_matchUserId.isNotEmpty) {
                          FollowRoomHelper.joinFollowedUserRoom(
                            context,
                            targetUserId: _matchUserId,
                            targetUserName: _matchName,
                          );
                        } else {
                          Fluttertoast.showToast(msg: "Opening $_matchName's room...");
                        }
                      },
                      child: Container(
                        alignment: Alignment.center,
                        height: 50,
                        width: 220,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(25),
                          gradient: const LinearGradient(
                            colors: [Color(0xFFDB177C), Color(0xFF8A1BE3)],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFDB177C).withOpacity(0.45),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.sensors_rounded, color: Colors.white, size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Meet Now",
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_matchUserId.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => Get.to(() => SecondUserProfileView(userID: _matchUserId)),
                            icon: const Icon(Icons.person_outline, color: Colors.amberAccent, size: 18),
                            label: const Text("View Profile", style: TextStyle(color: Colors.amberAccent, fontSize: 14)),
                          ),
                        TextButton.icon(
                          onPressed: () => Get.off(() => const MatchScreen()),
                          icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 18),
                          label: const Text("Match Again", style: TextStyle(color: Colors.white70, fontSize: 14)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      "Go meet people around the world",
                      style: TextStyle(color: Colors.white60, fontSize: 14, fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchAvatarCrest extends StatelessWidget {
  final String imageUrl;
  final List<Color> ringColors;
  final String label;

  const _MatchAvatarCrest({
    required this.imageUrl,
    required this.ringColors,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 112,
          height: 112,
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: ringColors),
            boxShadow: [
              BoxShadow(
                color: ringColors.first.withOpacity(0.45),
                blurRadius: 18,
                spreadRadius: 2,
              ),
            ],
          ),
          child: CircleAvatar(
            backgroundColor: const Color(0xFF1D1030),
            backgroundImage: imageUrl.isNotEmpty ? CachedNetworkImageProvider(imageUrl) : null,
            child: imageUrl.isEmpty ? const Icon(Icons.person, color: Colors.white, size: 42) : null,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 100,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

class _MatchCelebrationPainter extends CustomPainter {
  final double progress;
  _MatchCelebrationPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 22; i++) {
      final seedX = ((i * 53 + 11) % 100) / 100.0 * size.width;
      final baseY = ((i * 37 + 19) % 100) / 100.0 * size.height;
      final y = (baseY - progress * 80) % size.height;
      final r = 2.0 + (i % 3) * 1.4;
      p.color = (i % 3 == 0
              ? Colors.pinkAccent
              : (i % 3 == 1 ? Colors.amberAccent : Colors.cyanAccent))
          .withOpacity(0.25 + 0.35 * math.sin((progress + i * 0.2) * math.pi * 2).abs());
      canvas.drawCircle(Offset(seedX, y), r, p);
    }
  }

  @override
  bool shouldRepaint(_MatchCelebrationPainter oldDelegate) => oldDelegate.progress != progress;
}
