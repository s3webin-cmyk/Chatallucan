import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class RoomYouTubePlayerWidget extends StatefulWidget {
  final String youtubeVideoId;
  final String? title;
  final bool isHost;
  final VoidCallback? onChangeVideo;

  const RoomYouTubePlayerWidget({
    Key? key,
    required this.youtubeVideoId,
    this.title,
    this.isHost = false,
    this.onChangeVideo,
  }) : super(key: key);

  @override
  State<RoomYouTubePlayerWidget> createState() => _RoomYouTubePlayerWidgetState();
}

class _RoomYouTubePlayerWidgetState extends State<RoomYouTubePlayerWidget> {
  InAppWebViewController? _webViewController;
  bool _isLoading = true;

  String _buildHtml(String videoId) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; background: #000; }
    html, body { width: 100%; height: 100%; overflow: hidden; background: #000; display: flex; align-items: center; justify-content: center; }
    .video-container { position: relative; width: 100%; height: 100%; background: #000; transform: translateZ(0); }
    iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: 0; }
  </style>
</head>
<body>
  <div class="video-container">
    <iframe
      id="ytplayer"
      type="text/html"
      src="https://www.youtube.com/embed/$videoId?autoplay=1&controls=1&rel=0&playsinline=1&modestbranding=1&fs=1&vq=hd720&enablejsapi=1"
      frameborder="0"
      allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
      allowfullscreen>
    </iframe>
  </div>
</body>
</html>
''';
  }

  @override
  void didUpdateWidget(covariant RoomYouTubePlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.youtubeVideoId != widget.youtubeVideoId) {
      setState(() => _isLoading = true);
      _webViewController?.loadData(
        data: _buildHtml(widget.youtubeVideoId),
        mimeType: 'text/html',
        encoding: 'utf-8',
        baseUrl: WebUri('https://www.youtube.com'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 220,
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: InAppWebView(
              key: ValueKey('yt_${widget.youtubeVideoId}'),
              initialData: InAppWebViewInitialData(
                data: _buildHtml(widget.youtubeVideoId),
                mimeType: 'text/html',
                encoding: 'utf-8',
                baseUrl: WebUri('https://www.youtube.com'),
              ),
              initialSettings: InAppWebViewSettings(
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                javaScriptEnabled: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                transparentBackground: false,
                useHybridComposition: true,
                hardwareAcceleration: true,
                cacheEnabled: true,
                cacheMode: CacheMode.LOAD_DEFAULT,
                supportZoom: false,
                builtInZoomControls: false,
                displayZoomControls: false,
                userAgent:
                    "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36",
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              onLoadStop: (controller, url) {
                if (mounted) setState(() => _isLoading = false);
              },
              onReceivedError: (controller, request, error) {
                if (mounted) setState(() => _isLoading = false);
              },
            ),
          ),

          // HD Video Tag bottom left
          Positioned(
            left: 8,
            bottom: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.65),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.hd_rounded, color: Colors.white, size: 12),
                  SizedBox(width: 3),
                  Text(
                    "YOUTUBE",
                    style: TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),

          // Refresh video button for instant buffer recovery
          Positioned(
            right: (widget.isHost && widget.onChangeVideo != null) ? 116 : 8,
            top: 8,
            child: GestureDetector(
              onTap: () {
                setState(() => _isLoading = true);
                _webViewController?.reload();
              },
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.6),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
                child: const Icon(Icons.refresh_rounded, color: Colors.white, size: 14),
              ),
            ),
          ),

          // Change Video Button top right (Host only)
          if (widget.isHost && widget.onChangeVideo != null)
            Positioned(
              right: 8,
              top: 8,
              child: GestureDetector(
                onTap: widget.onChangeVideo,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF0000), Color(0xFFC2185B)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFFFF0000).withOpacity(0.5), blurRadius: 8),
                    ],
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.smart_display_rounded, color: Colors.white, size: 13),
                      SizedBox(width: 4),
                      Text(
                        "Change Video",
                        style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.redAccent),
              ),
            ),
        ],
      ),
    );
  }
}
