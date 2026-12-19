import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import 'Colors.dart';

class BrandShimmer extends StatelessWidget {
  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  const BrandShimmer({
    Key? key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: baseColor ?? ThemeColor.shimmerBaseColor,
      highlightColor: highlightColor ?? ThemeColor.shimmerHighlight,
      period: const Duration(milliseconds: 1500),
      child: child,
    );
  }
}

/// A standard grid shimmer item to replace gray boxes globally
class BrandShimmerGridItem extends StatelessWidget {
  const BrandShimmerGridItem({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Expanded(
            flex: 4,
            child: Container(
              decoration: const BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [ThemeColor.shimmerBaseColor, ThemeColor.shimmerHighlight],
                ),
              ),
              child: const Center(
                child: Icon(Icons.person, color: Colors.black, size: 40),
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 10,
                    width: 70,
                    decoration: BoxDecoration(
                      color: ThemeColor.shimmerHighlight.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 8,
                    width: 40,
                    decoration: BoxDecoration(
                      color: ThemeColor.shimmerBaseColor.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
