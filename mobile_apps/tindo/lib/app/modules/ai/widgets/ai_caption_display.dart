import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

/// A widget that displays AI-generated caption at the bottom of a video post.
/// Only renders if isAICaptionActive is true AND a caption is provided.
class AICaptionDisplay extends StatefulWidget {
  final String? caption;

  const AICaptionDisplay({Key? key, this.caption}) : super(key: key);

  @override
  State<AICaptionDisplay> createState() => _AICaptionDisplayState();
}

class _AICaptionDisplayState extends State<AICaptionDisplay> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (!isAICaptionActive) return const SizedBox.shrink();
    final caption = widget.caption;
    if (caption == null || caption.isEmpty) return const SizedBox.shrink();

    final isLong = caption.length > 100;
    final displayText = isLong && !_expanded ? '${caption.substring(0, 100)}...' : caption;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.closed_caption, size: 14, color: Colors.cyanAccent),
              const SizedBox(width: 4),
              const Text(
                'AI Caption',
                style: TextStyle(color: Colors.cyanAccent, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            displayText,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
          if (isLong)
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Text(
                _expanded ? 'Show less' : 'Show more',
                style: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
