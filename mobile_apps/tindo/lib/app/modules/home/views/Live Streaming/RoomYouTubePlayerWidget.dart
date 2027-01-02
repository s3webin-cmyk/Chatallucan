import 'dart:async';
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

  static final RegExp _videoIdRegExp = RegExp(r'^[a-zA-Z0-9_-]{11}$');

  static String sanitizeVideoId(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    if (_videoIdRegExp.hasMatch(s)) return s;

    final uri = Uri.tryParse(s);
    if (uri != null) {
      final vParam = uri.queryParameters['v']?.trim() ?? '';
      if (_videoIdRegExp.hasMatch(vParam)) {
        return vParam;
      }
      final host = uri.host.toLowerCase();
      if (host == 'youtu.be' || host.endsWith('.youtu.be')) {
        if (uri.pathSegments.isNotEmpty) {
          final seg = uri.pathSegments.first.trim();
          if (_videoIdRegExp.hasMatch(seg)) return seg;
        }
      }
      if (host.contains('youtube.com') || host.contains('youtube-nocookie.com')) {
        const markers = ['embed', 'v', 'shorts', 'live'];
        for (int i = 0; i < uri.pathSegments.length - 1; i++) {
          if (markers.contains(uri.pathSegments[i].toLowerCase())) {
            final candidate = uri.pathSegments[i + 1].trim();
            if (_videoIdRegExp.hasMatch(candidate)) {
              return candidate;
            }
          }
        }
      }
    }

    final match = RegExp(
      r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:.*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    ).firstMatch(s);
    if (match != null && match.groupCount >= 1) {
      return match.group(1)!;
    }
    return '';
  }

  @override
  State<RoomYouTubePlayerWidget> createState() => _RoomYouTubePlayerWidgetState();
}

class _RoomYouTubePlayerWidgetState extends State<RoomYouTubePlayerWidget> {
  InAppWebViewController? _webViewController;
  bool _isLoading = true;
  String _activeVideoId = '';
  Timer? _loadingSafetyTimer;

  String _sanitizeVideoId(String raw) => RoomYouTubePlayerWidget.sanitizeVideoId(raw);

  WebUri _buildWatchUrl(String videoId) {
    final clean = _sanitizeVideoId(videoId);
    return WebUri('https://m.youtube.com/watch?v=$clean');
  }

  @override
  void initState() {
    super.initState();
    _activeVideoId = _sanitizeVideoId(widget.youtubeVideoId);
    _armLoadingSafetyTimer();
  }

  void _armLoadingSafetyTimer() {
    _loadingSafetyTimer?.cancel();
    _loadingSafetyTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _isLoading) {
        setState(() => _isLoading = false);
      }
    });
  }

  Future<void> _loadVideo(String nextId) async {
    final cleanId = _sanitizeVideoId(nextId);
    if (cleanId.isEmpty) return;
    _activeVideoId = cleanId;
    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }
    _armLoadingSafetyTimer();
    await _webViewController?.loadUrl(
      urlRequest: URLRequest(url: _buildWatchUrl(cleanId)),
    );
  }

  Future<void> _applyCompactTheaterEnhancement(InAppWebViewController controller) async {
    const js = r'''
      (function() {
        try {
          if (!document.getElementById('cauc-yt-style')) {
            var st = document.createElement('style');
            st.id = 'cauc-yt-style';
            st.textContent = 'ytm-mobile-topbar-renderer, header.mobile-topbar-header, ytm-pivot-bar-renderer, .related-chips-slot-wrapper, ytm-item-section-renderer { display: none !important; } body, ytm-app { background: #000 !important; padding-top: 0 !important; margin-top: 0 !important; }';
            (document.head || document.documentElement).appendChild(st);
          }
          var v = document.querySelector('video');
          if (v) {
            v.playsInline = true;
            if (v.paused) {
              var p = v.play();
              if (p && typeof p.catch === 'function') { p.catch(function(){}); }
            }
          }
        } catch (_) {}
      })();
    ''';
    try {
      await controller.evaluateJavascript(source: js);
    } catch (_) {}
  }

  @override
  void didUpdateWidget(covariant RoomYouTubePlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newId = _sanitizeVideoId(widget.youtubeVideoId);
    if (newId.isNotEmpty && newId != _activeVideoId) {
      _loadVideo(newId);
    }
  }

  @override
  void dispose() {
    _loadingSafetyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cleanId = _activeVideoId.isNotEmpty ? _activeVideoId : _sanitizeVideoId(widget.youtubeVideoId);
    if (cleanId.isEmpty) {
      return Container(
        width: double.infinity,
        height: 220,
        color: Colors.black,
        child: const Center(
          child: Text(
            "Invalid or unavailable YouTube video",
            style: TextStyle(color: Colors.white70, fontSize: 13),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      height: 220,
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: InAppWebView(
              key: const ValueKey('yt_room_persistent_player'),
              initialUrlRequest: URLRequest(url: _buildWatchUrl(cleanId)),
              initialSettings: InAppWebViewSettings(
                mediaPlaybackRequiresUserGesture: false,
                allowsInlineMediaPlayback: true,
                javaScriptEnabled: true,
                domStorageEnabled: true,
                databaseEnabled: true,
                transparentBackground: false,
                useHybridComposition: false,
                hardwareAcceleration: true,
                cacheEnabled: true,
                cacheMode: CacheMode.LOAD_DEFAULT,
                supportZoom: false,
                builtInZoomControls: false,
                displayZoomControls: false,
                userAgent:
                    "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36",
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
              },
              shouldOverrideUrlLoading: (controller, navigationAction) async {
                final uri = navigationAction.request.url;
                if (uri == null) return NavigationActionPolicy.ALLOW;
                final host = uri.host.toLowerCase();
                if (host.contains('youtube.com') ||
                    host.contains('youtube-nocookie.com') ||
                    host.contains('youtu.be') ||
                    host.contains('googlevideo.com') ||
                    host.contains('ytimg.com') ||
                    host.contains('googleapis.com') ||
                    host.contains('gstatic.com') ||
                    host.contains('ggpht.com') ||
                    uri.toString() == 'about:blank') {
                  return NavigationActionPolicy.ALLOW;
                }
                return NavigationActionPolicy.CANCEL;
              },
              onProgressChanged: (controller, progress) {
                if (progress >= 65 && mounted && _isLoading) {
                  setState(() => _isLoading = false);
                }
              },
              onLoadStop: (controller, url) async {
                await _applyCompactTheaterEnhancement(controller);
                if (mounted && _isLoading) setState(() => _isLoading = false);
              },
              onReceivedError: (controller, request, error) {
                if (mounted && _isLoading) setState(() => _isLoading = false);
              },
            ),
          ),

          // HD Video Tag bottom left
          Positioned(
            left: 8,
            bottom: 8,
            child: IgnorePointer(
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
          ),

          // Refresh video button for instant buffer recovery
          Positioned(
            right: (widget.isHost && widget.onChangeVideo != null) ? 116 : 8,
            top: 8,
            child: GestureDetector(
              onTap: () => _loadVideo(cleanId),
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

          // Change Video Button top right (Host / Admin)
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
            IgnorePointer(
              child: Container(
                color: Colors.black54,
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.redAccent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
