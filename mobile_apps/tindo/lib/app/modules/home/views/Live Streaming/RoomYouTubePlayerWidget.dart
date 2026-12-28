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

  @override
  State<RoomYouTubePlayerWidget> createState() => _RoomYouTubePlayerWidgetState();
}

class _RoomYouTubePlayerWidgetState extends State<RoomYouTubePlayerWidget> {
  InAppWebViewController? _webViewController;
  bool _isLoading = true;
  bool _playerApiReady = false;
  bool _useWatchFallback = false;
  String _activeVideoId = '';
  Timer? _loadingSafetyTimer;

  String _sanitizeVideoId(String raw) {
    final s = raw.trim();
    final match = RegExp(r'([a-zA-Z0-9_-]{11})').firstMatch(s);
    return match?.group(1) ?? s;
  }

  String _buildPlayerHtml(String videoId) {
    final safeId = _sanitizeVideoId(videoId);
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    * { margin: 0; padding: 0; box-sizing: border-box; background: #000; }
    html, body { width: 100%; height: 100%; overflow: hidden; background: #000; }
    #player-wrap { position: relative; width: 100%; height: 100%; background: #000; }
    #ytplayer, iframe { position: absolute; top: 0; left: 0; width: 100%; height: 100%; border: 0; }
  </style>
</head>
<body>
  <div id="player-wrap">
    <div id="ytplayer"></div>
  </div>
  <script>
    var ytPlayer = null;
    var currentVid = "$safeId";
    var userPaused = false;
    var lastPlayStartedAt = 0;

    function createYtPlayer(vid) {
      currentVid = vid;
      userPaused = false;
      ytPlayer = new YT.Player('ytplayer', {
        width: '100%',
        height: '100%',
        videoId: vid,
        host: 'https://www.youtube.com',
        playerVars: {
          autoplay: 1,
          controls: 1,
          rel: 0,
          playsinline: 1,
          modestbranding: 1,
          fs: 1,
          iv_load_policy: 3,
          enablejsapi: 1,
          origin: 'https://www.youtube.com'
        },
        events: {
          onReady: function(e) {
            try {
              lastPlayStartedAt = Date.now();
              e.target.playVideo();
            } catch (_) {}
            if (window.flutter_inappwebview) {
              window.flutter_inappwebview.callHandler('onYtReady');
            }
          },
          onStateChange: function(e) {
            if (e.data === YT.PlayerState.PLAYING) {
              userPaused = false;
              lastPlayStartedAt = Date.now();
              if (window.flutter_inappwebview) {
                window.flutter_inappwebview.callHandler('onYtReady');
              }
            } else if (e.data === YT.PlayerState.PAUSED) {
              // Recover automatically if Agora/Android audio focus briefly pauses playback right after load
              if (Date.now() - lastPlayStartedAt < 6500 && !userPaused) {
                setTimeout(function() {
                  try {
                    if (ytPlayer && !userPaused && ytPlayer.getPlayerState() === YT.PlayerState.PAUSED) {
                      ytPlayer.playVideo();
                    }
                  } catch (_) {}
                }, 450);
              }
            } else if (e.data === YT.PlayerState.ENDED) {
              try { e.target.playVideo(); } catch (_) {}
            }
          },
          onError: function(e) {
            if (window.flutter_inappwebview) {
              window.flutter_inappwebview.callHandler('onYtError', e.data);
            }
          }
        }
      });
    }

    function onYouTubeIframeAPIReady() {
      createYtPlayer(currentVid);
    }

    window.loadRoomVideo = function(vid) {
      currentVid = vid;
      userPaused = false;
      lastPlayStartedAt = Date.now();
      if (ytPlayer && typeof ytPlayer.loadVideoById === 'function') {
        try {
          ytPlayer.loadVideoById(vid);
          ytPlayer.playVideo();
          return true;
        } catch (_) {}
      }
      return false;
    };

    var tag = document.createElement('script');
    tag.src = "https://www.youtube.com/iframe_api";
    var firstScriptTag = document.getElementsByTagName('script')[0];
    firstScriptTag.parentNode.insertBefore(tag, firstScriptTag);
  </script>
</body>
</html>
''';
  }

  @override
  void initState() {
    super.initState();
    _activeVideoId = _sanitizeVideoId(widget.youtubeVideoId);
    _armLoadingSafetyTimer();
  }

  void _armLoadingSafetyTimer() {
    _loadingSafetyTimer?.cancel();
    _loadingSafetyTimer = Timer(const Duration(seconds: 6), () {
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
        _useWatchFallback = false;
      });
    }
    _armLoadingSafetyTimer();

    if (_webViewController != null && _playerApiReady) {
      try {
        final ok = await _webViewController!.evaluateJavascript(
          source: 'window.loadRoomVideo("$cleanId");',
        );
        if (ok == true || ok == 'true') {
          if (mounted) setState(() => _isLoading = false);
          return;
        }
      } catch (_) {}
    }

    _playerApiReady = false;
    await _webViewController?.loadData(
      data: _buildPlayerHtml(cleanId),
      mimeType: 'text/html',
      encoding: 'utf-8',
      baseUrl: WebUri('https://www.youtube.com'),
    );
  }

  void _switchToWatchFallback() {
    if (!mounted || _useWatchFallback) return;
    final cleanId = _activeVideoId.isNotEmpty ? _activeVideoId : _sanitizeVideoId(widget.youtubeVideoId);
    if (cleanId.isEmpty) return;
    setState(() {
      _useWatchFallback = true;
      _playerApiReady = false;
      _isLoading = true;
    });
    _armLoadingSafetyTimer();
    _webViewController?.loadUrl(
      urlRequest: URLRequest(
        url: WebUri('https://m.youtube.com/watch?v=$cleanId'),
      ),
    );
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
              initialData: InAppWebViewInitialData(
                data: _buildPlayerHtml(cleanId),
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
                    "Mozilla/5.0 (Linux; Android 13; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36",
              ),
              onWebViewCreated: (controller) {
                _webViewController = controller;
                controller.addJavaScriptHandler(
                  handlerName: 'onYtReady',
                  callback: (_) {
                    _playerApiReady = true;
                    if (mounted && _isLoading) {
                      setState(() => _isLoading = false);
                    }
                  },
                );
                controller.addJavaScriptHandler(
                  handlerName: 'onYtError',
                  callback: (args) {
                    // YouTube embed error codes 100 / 101 / 150 / 153 -> fallback to m.youtube.com
                    _switchToWatchFallback();
                  },
                );
              },
              shouldOverrideUrlLoading: (controller, navigationAction) async {
                final uri = navigationAction.request.url;
                if (uri == null) return NavigationActionPolicy.ALLOW;
                final host = uri.host.toLowerCase();
                if (host.contains('youtube.com') ||
                    host.contains('youtube-nocookie.com') ||
                    host.contains('youtu.be') ||
                    host.contains('googlevideo.com') ||
                    uri.toString() == 'about:blank') {
                  return NavigationActionPolicy.ALLOW;
                }
                return NavigationActionPolicy.CANCEL;
              },
              onLoadStop: (controller, url) {
                if (mounted) setState(() => _isLoading = false);
              },
              onReceivedHttpError: (controller, request, errorResponse) {
                final reqUrl = request.url.toString();
                if ((errorResponse.statusCode ?? 0) >= 400 &&
                    reqUrl.contains('youtube.com/embed') &&
                    !_useWatchFallback) {
                  _switchToWatchFallback();
                }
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
                _useWatchFallback = false;
                _playerApiReady = false;
                _loadVideo(cleanId);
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
