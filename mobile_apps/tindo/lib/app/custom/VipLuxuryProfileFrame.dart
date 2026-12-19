import 'package:flutter/material.dart';

class VipLuxuryProfileFrame extends StatelessWidget {
  final Widget child;
  final bool isVip;
  final int vipLevel;

  const VipLuxuryProfileFrame({
    Key? key,
    required this.child,
    this.isVip = true,
    this.vipLevel = 1,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (!isVip && vipLevel <= 0) {
      return child;
    }

    return Stack(
      children: [
        child,

        // Top Ornate Golden Crest & Corner Borders (Matching Image 2)
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFFFD700).withOpacity(0.35),
                    Colors.transparent,
                  ],
                ),
                border: const Border(
                  top: BorderSide(color: Color(0xFFFFD700), width: 2.5),
                  left: BorderSide(color: Color(0xFFFFD700), width: 1.5),
                  right: BorderSide(color: Color(0xFFFFD700), width: 1.5),
                ),
              ),
            ),
          ),
        ),

        // Ornate VIP Badge at top right (Image 2: VIP 1 in golden metallic plaque)
        Positioned(
          top: 6,
          right: 8,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFDF00), Color(0xFFD4AF37), Color(0xFF996515)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(6),
                boxShadow: [
                  BoxShadow(
                    color: Colors.amber.withOpacity(0.6),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
                border: Border.all(color: Colors.white70, width: 0.8),
              ),
              child: Text(
                "VIP ${vipLevel > 0 ? vipLevel : 1}",
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),
        ),

        // Left and right metallic ribbon edges
        Positioned(
          top: 0,
          bottom: 0,
          left: 0,
          child: IgnorePointer(
            child: Container(
              width: 2.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFD700),
                    Color(0xFFFFA000),
                    Color(0xFFFFD700),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          child: IgnorePointer(
            child: Container(
              width: 2.5,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFFD700),
                    Color(0xFFFFA000),
                    Color(0xFFFFD700),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
