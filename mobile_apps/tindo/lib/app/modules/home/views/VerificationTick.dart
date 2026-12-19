import 'package:flutter/material.dart';

class VerificationTick extends StatelessWidget {
  final num totalViews;
  final double size;

  const VerificationTick({
    Key? key,
    required this.totalViews,
    this.size = 18,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (totalViews >= 100000) {
      // Gold Tick
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Icon(Icons.verified, color: Colors.amber, size: size),
      );
    } else if (totalViews >= 10000) {
      // Blue Tick
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Icon(Icons.verified, color: Colors.blue, size: size),
      );
    } else if (totalViews >= 1000) {
      // Ash (Grey) Tick
      return Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Icon(Icons.verified, color: Colors.grey, size: size),
      );
    }
    return const SizedBox.shrink();
  }
}
