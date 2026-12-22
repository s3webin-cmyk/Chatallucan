import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import 'MatchingWithUser.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({Key? key}) : super(key: key);

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _pulseController;
  int _statusIdx = 0;

  final List<String> _statusMessages = const [
    "Scanning nearby & global matches...",
    "Finding someone with matching vibe...",
    "Connecting your Blind Date match...",
  ];

  @override
  void initState() {
    super.initState();
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);

    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _statusIdx = 1);
    });
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _statusIdx = 2);
    });
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Get.off(() => const MatchingWithUser());
    });
  }

  @override
  void dispose() {
    _radarController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUserImg = userProfile.value.isNotEmpty
        ? Constant.resolveImage(userProfile.value)
        : "";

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
              center: Alignment(0, -0.08),
              radius: 0.95,
              colors: [
                Color(0xFF3E1159),
                Color(0xFF1A092B),
                Color(0xFF0B0514),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.arrow_back_ios_new_outlined, color: Colors.white, size: 22),
                      ),
                      const Expanded(
                        child: Text(
                          "Blind Date Match",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    _statusMessages[_statusIdx],
                    key: ValueKey(_statusIdx),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.pinkAccent.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.pinkAccent.withOpacity(0.4)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 14),
                      SizedBox(width: 5),
                      Text(
                        "Live Instant Chemistry",
                        style: TextStyle(color: Colors.pinkAccent, fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 320,
                  height: 320,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_radarController, _pulseController]),
                    builder: (context, _) {
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(320, 320),
                            painter: _MatchRadarPainter(
                              radarProgress: _radarController.value,
                              pulse: _pulseController.value,
                            ),
                          ),
                          Transform.scale(
                            scale: 0.96 + _pulseController.value * 0.08,
                            child: Container(
                              width: 100,
                              height: 100,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF2D7A), Color(0xFF8A1BE3), Color(0xFF00E5FF)],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFFF2D7A).withOpacity(0.55),
                                    blurRadius: 24,
                                    spreadRadius: 4,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                backgroundColor: const Color(0xFF1F1233),
                                backgroundImage: resolvedUserImg.isNotEmpty
                                    ? CachedNetworkImageProvider(resolvedUserImg)
                                    : null,
                                child: resolvedUserImg.isEmpty
                                    ? const Icon(Icons.person, color: Colors.white, size: 44)
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                const Spacer(),
                const Padding(
                  padding: EdgeInsets.only(bottom: 36),
                  child: Text(
                    "Connecting hearts around the world ✨",
                    style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MatchRadarPainter extends CustomPainter {
  final double radarProgress;
  final double pulse;

  _MatchRadarPainter({required this.radarProgress, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width / 2 - 10;

    // Expanding multi-wave ripple rings
    for (int i = 0; i < 3; i++) {
      final p = (radarProgress + i / 3.0) % 1.0;
      final r = 52 + (maxR - 52) * p;
      final alpha = (1.0 - p).clamp(0.0, 1.0) * 0.55;
      final ringPaint = Paint()
        ..color = (i.isEven ? const Color(0xFFFF2D7A) : const Color(0xFF00E5FF)).withOpacity(alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4;
      canvas.drawCircle(center, r, ringPaint);
    }

    // Dotted orbital ring
    final orbitPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 8; i++) {
      final angle = (radarProgress * math.pi * 2) + (i * math.pi / 4);
      final r = 104.0 + (i.isEven ? 16.0 : -8.0);
      final pos = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
      orbitPaint.color = (i.isEven ? Colors.pinkAccent : Colors.amberAccent).withOpacity(0.65);
      canvas.drawCircle(pos, i.isEven ? 4.0 : 2.8, orbitPaint);
    }

    // Sweeping radar cone
    final sweepPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 0.55,
        colors: [
          Colors.transparent,
          const Color(0xFFFF2D7A).withOpacity(0.28),
        ],
        transform: GradientRotation(radarProgress * math.pi * 2),
      ).createShader(Rect.fromCircle(center: center, radius: maxR));
    canvas.drawCircle(center, maxR, sweepPaint);
  }

  @override
  bool shouldRepaint(_MatchRadarPainter oldDelegate) =>
      oldDelegate.radarProgress != radarProgress || oldDelegate.pulse != pulse;
}
