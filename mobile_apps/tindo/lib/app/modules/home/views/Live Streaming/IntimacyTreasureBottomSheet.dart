import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class IntimacyTreasureBottomSheet extends StatefulWidget {
  final bool isHost;
  final Function(String gift, int durationMinutes)? onStart;

  const IntimacyTreasureBottomSheet({
    Key? key,
    this.isHost = false,
    this.onStart,
  }) : super(key: key);

  @override
  State<IntimacyTreasureBottomSheet> createState() =>
      _IntimacyTreasureBottomSheetState();
}

class _IntimacyTreasureBottomSheetState
    extends State<IntimacyTreasureBottomSheet>
    with SingleTickerProviderStateMixin {
  String selectedGift = 'intimacy';
  int selectedDuration = 5;
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  final List<String> gifts = ['intimacy', 'rose', 'star', 'crown'];
  final List<int> durations = [5, 10];

  @override
  void initState() {
    super.initState();
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF2D0B6B), Color(0xFF4A0E8F), Color(0xFF1A0040)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Chest image area
          SizedBox(
            height: 170,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Glow ring behind chest
                AnimatedBuilder(
                  animation: _glowAnimation,
                  builder: (context, child) => Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFAA44FF)
                              .withOpacity(_glowAnimation.value * 0.5),
                          blurRadius: 40,
                          spreadRadius: 20,
                        ),
                      ],
                    ),
                  ),
                ),
                // Diamond decorations
                ..._buildDiamondDecorations(),
                // Chest icon (fallback if no asset)
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFFFFD700).withOpacity(0.3),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: AppMediaImage(
                    'Images/intimacy_chest.png',
                    width: 110,
                    height: 110,
                    fit: BoxFit.contain,
                    fallback: _buildFallbackChest(),
                  ),
                ),
                // Help button
                Positioned(
                  right: 15,
                  top: 20,
                  child: GestureDetector(
                    onTap: () => _showHelp(),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.15),
                        border: Border.all(color: Colors.white38),
                      ),
                      child: const Icon(Icons.question_mark,
                          color: Colors.white70, size: 18),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Title
          const Text(
            'Intimacy Bond',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontStyle: FontStyle.italic,
              shadows: [
                Shadow(
                  color: Color(0xFFCC88FF),
                  blurRadius: 12,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Description
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 25),
            child: Text(
              'Calculated by the intimacy gifts sent or received. All users in the room can participate.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.75),
                fontSize: 13.5,
                height: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Content (scrollable)
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Select gift section
                  const Text(
                    'Select gift',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    children: gifts.map((g) {
                      final bool isSelected = selectedGift == g;
                      return GestureDetector(
                        onTap: () => setState(() => selectedGift = g),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 10),
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(colors: [
                                    Color(0xFF8B44FF),
                                    Color(0xFFCC55FF)
                                  ])
                                : null,
                            color: isSelected
                                ? null
                                : Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFCC88FF)
                                  : Colors.white24,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            g,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // Select duration
                  const Text(
                    'Select duration(minutes)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: durations.map((d) {
                      final bool isSelected = selectedDuration == d;
                      return GestureDetector(
                        onTap: () => setState(() => selectedDuration = d),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.only(right: 12),
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            gradient: isSelected
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFFFFD700),
                                      Color(0xFFFFA500)
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isSelected
                                ? null
                                : Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFFFFD700)
                                  : Colors.white24,
                              width: 2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFFFD700)
                                          .withOpacity(0.4),
                                      blurRadius: 12,
                                      spreadRadius: 2,
                                    )
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '$d',
                              style: TextStyle(
                                color: isSelected
                                    ? Colors.black
                                    : Colors.white70,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),

          // Confirm button
          Padding(
            padding: EdgeInsets.fromLTRB(
                22, 0, 22, MediaQuery.of(context).padding.bottom + 20),
            child: GestureDetector(
              onTap: widget.isHost ? _handleConfirm : _handleUserParticipate,
              child: AnimatedBuilder(
                animation: _glowAnimation,
                builder: (context, child) => Container(
                  width: double.infinity,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8844EE), Color(0xFFBB66FF)],
                    ),
                    borderRadius: BorderRadius.circular(27),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF9955FF)
                            .withOpacity(_glowAnimation.value * 0.6),
                        blurRadius: 20,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Sparkle dots on button
                      ...List.generate(4, (i) {
                        return Positioned(
                          left: 30.0 + i * 60,
                          top: 10 + (i % 2) * 15.0,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.6),
                              shape: BoxShape.circle,
                            ),
                          ),
                        );
                      }),
                      Text(
                        widget.isHost ? 'Confirm' : 'Participate',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleConfirm() {
    Get.back();
    widget.onStart?.call(selectedGift, selectedDuration);
    Fluttertoast.showToast(
      msg: 'Intimacy Bond started! $selectedDuration minutes of $selectedGift gifts.',
      toastLength: Toast.LENGTH_LONG,
    );
  }

  void _handleUserParticipate() {
    Get.back();
    Fluttertoast.showToast(msg: 'You joined the Intimacy Bond event!');
  }

  void _showHelp() {
    Get.dialog(
      AlertDialog(
        backgroundColor: const Color(0xFF2D0B6B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Intimacy Bond',
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontStyle: FontStyle.italic)),
        content: const Text(
          'During Intimacy Bond, all gifts sent or received of the selected type count towards intimacy points. '
          'Users in the room compete to earn the most points within the selected time window.',
          style: TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Got it',
                style: TextStyle(color: Color(0xFFCC88FF))),
          )
        ],
      ),
    );
  }

  List<Widget> _buildDiamondDecorations() {
    final positions = [
      const Offset(-55, 15),
      const Offset(55, 15),
      const Offset(-40, 55),
      const Offset(40, 55),
      const Offset(0, -30),
    ];
    return positions.map((pos) {
      return Positioned(
        left: 70 + pos.dx,
        top: 50 + pos.dy,
        child: AnimatedBuilder(
          animation: _glowAnimation,
          builder: (context, child) => Opacity(
            opacity: _glowAnimation.value * 0.8,
            child: Icon(
              Icons.star,
              color: Colors.white,
              size: 10 + pos.dx.abs() / 20,
            ),
          ),
        ),
      );
    }).toList();
  }

  Widget _buildFallbackChest() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            const Color(0xFFFFD700).withOpacity(0.6),
            const Color(0xFFAA44FF).withOpacity(0.4),
          ],
        ),
      ),
      child: const Icon(Icons.inventory_2, color: Colors.white, size: 64),
    );
  }
}
