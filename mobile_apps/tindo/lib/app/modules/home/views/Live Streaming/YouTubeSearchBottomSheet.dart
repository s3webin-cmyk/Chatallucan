import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';

class YouTubeSearchBottomSheet extends StatefulWidget {
  final Function(String videoUrl, String? youtubeVideoId, String title, String? thumbnail) onVideoSelected;
  final VoidCallback? onPickLocalFile;

  const YouTubeSearchBottomSheet({
    Key? key,
    required this.onVideoSelected,
    this.onPickLocalFile,
  }) : super(key: key);

  static void show(
    BuildContext context, {
    required Function(String videoUrl, String? youtubeVideoId, String title, String? thumbnail) onVideoSelected,
    VoidCallback? onPickLocalFile,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => YouTubeSearchBottomSheet(
        onVideoSelected: onVideoSelected,
        onPickLocalFile: onPickLocalFile,
      ),
    );
  }

  @override
  State<YouTubeSearchBottomSheet> createState() => _YouTubeSearchBottomSheetState();
}

class _YouTubeSearchBottomSheetState extends State<YouTubeSearchBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isLoading = false;
  String _selectedCategory = "Trending";

  final List<String> _quickCategories = [
    "Trending",
    "Bollywood Hits",
    "Party DJ Mix",
    "English Songs",
    "Gaming",
    "Live Concert",
    "Chill Lo-Fi",
    "Funny Videos",
  ];

  @override
  void initState() {
    super.initState();
    _fetchYouTubeResults("popular trending music songs 2026");
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<dynamic>> _fetchInvidiousFallback(String query) async {
    const instances = [
      "https://invidious.jing.rocks",
      "https://invidious.nerdvpn.de",
    ];
    for (final host in instances) {
      try {
        final fallbackUrl = Uri.parse(
          "$host/api/v1/search?q=${Uri.encodeComponent(query)}&type=video",
        );
        final fbRes = await http.get(fallbackUrl).timeout(const Duration(seconds: 7));
        if (fbRes.statusCode == 200) {
          final List fbData = json.decode(fbRes.body);
          final parsed = fbData
              .where((item) => (item['videoId'] ?? '').toString().isNotEmpty)
              .map((item) {
            final vId = item['videoId'].toString();
            final secs = (item['lengthSeconds'] is int)
                ? item['lengthSeconds'] as int
                : int.tryParse('${item['lengthSeconds'] ?? 0}') ?? 0;
            return {
              "videoId": vId,
              "title": item['title'] ?? 'YouTube Video',
              "channelTitle": item['author'] ?? 'Channel',
              "duration": "${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}",
              "views": "${item['viewCount'] ?? ''} views",
              "thumbnail": "https://i.ytimg.com/vi/$vId/hqdefault.jpg",
              "videoUrl": "https://www.youtube.com/watch?v=$vId",
            };
          }).toList();
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {}
    }
    return [];
  }

  Future<void> _fetchYouTubeResults(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || !mounted) return;
    setState(() {
      _isLoading = true;
    });

    List<dynamic> results = [];

    try {
      final url = Uri.parse(
        "${Constant.BASE_URL}youtube/search?q=${Uri.encodeComponent(trimmed)}",
      );
      final res = await http
          .get(url, headers: AuthHeaders.headers(json: true))
          .timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data["status"] == true && data["results"] is List) {
          results = List<dynamic>.from(data["results"]);
        }
      }
    } catch (_) {}

    if (results.isEmpty && mounted) {
      results = await _fetchInvidiousFallback(trimmed);
    }

    if (!mounted) return;
    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  String? _extractYouTubeVideoId(String url) {
    final s = url.trim();
    if (s.isEmpty) return null;
    final regExp = RegExp(
      r'(?:youtube(?:-nocookie)?\.com\/(?:watch\?(?:.*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(s);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    if (s.length == 11 && RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(s)) {
      return s;
    }
    return null;
  }

  void _handleDirectUrlOrSearch(String text) {
    final query = text.trim();
    if (query.isEmpty) return;

    final ytId = _extractYouTubeVideoId(query);
    if (ytId != null) {
      // It is a direct YouTube link!
      Navigator.of(context).pop();
      widget.onVideoSelected(
        "https://www.youtube.com/watch?v=$ytId",
        ytId,
        "YouTube Video ($ytId)",
        "https://i.ytimg.com/vi/$ytId/hqdefault.jpg",
      );
      Fluttertoast.showToast(msg: "Playing YouTube video in room! 🎬");
      return;
    }

    if (query.startsWith("http://") || query.startsWith("https://")) {
      // Direct internet MP4/stream URL
      Navigator.of(context).pop();
      widget.onVideoSelected(query, null, "Internet Video", null);
      Fluttertoast.showToast(msg: "Playing video stream! 🎬");
      return;
    }

    // Otherwise, perform YouTube search
    _fetchYouTubeResults(query);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Color(0xFF141324),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(color: Colors.black54, blurRadius: 20, spreadRadius: 5),
        ],
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10, bottom: 6),
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF0000).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.play_circle_filled_rounded, color: Color(0xFFFF0000), size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Search & Play YouTube",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "Watch synced videos with everyone in the room",
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (widget.onPickLocalFile != null)
                  IconButton(
                    icon: const Icon(Icons.folder_open_rounded, color: Colors.white70),
                    tooltip: "Local File",
                    onPressed: () {
                      Navigator.of(context).pop();
                      widget.onPickLocalFile!();
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF221F38),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF6B48FF).withOpacity(0.3)),
              ),
              child: TextField(
                controller: _searchController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                onSubmitted: _handleDirectUrlOrSearch,
                decoration: InputDecoration(
                  hintText: "Search songs, videos or paste YouTube link...",
                  hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFFFF0000)),
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_searchController.text.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                      GestureDetector(
                        onTap: () => _handleDirectUrlOrSearch(_searchController.text),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF0000), Color(0xFFD32F2F)],
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            "Search",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                ),
              ),
            ),
          ),

          // Quick Category Chips
          Container(
            height: 38,
            margin: const EdgeInsets.only(top: 8, bottom: 4),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: _quickCategories.length,
              itemBuilder: (context, index) {
                final cat = _quickCategories[index];
                final isSelected = _selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(cat),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : Colors.white70,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    selected: isSelected,
                    selectedColor: const Color(0xFFFF0000).withOpacity(0.85),
                    backgroundColor: const Color(0xFF221F38),
                    checkmarkColor: Colors.white,
                    showCheckmark: false,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isSelected ? const Color(0xFFFF0000) : Colors.white12,
                      ),
                    ),
                    onSelected: (val) {
                      setState(() {
                        _selectedCategory = cat;
                        _searchController.text = cat;
                      });
                      _fetchYouTubeResults(cat);
                    },
                  ),
                );
              },
            ),
          ),

          const Divider(color: Colors.white12, height: 12),

          // Results / Loading List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: Color(0xFFFF0000)),
                        SizedBox(height: 12),
                        Text("Searching YouTube...", style: TextStyle(color: Colors.white70, fontSize: 13)),
                      ],
                    ),
                  )
                : _searchResults.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.video_library_outlined, color: Colors.white24, size: 48),
                            const SizedBox(height: 10),
                            const Text(
                              "No YouTube videos found",
                              style: TextStyle(color: Colors.white54, fontSize: 14),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              "Try searching for songs, artists, or paste a video link",
                              style: TextStyle(color: Colors.white30, fontSize: 11),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.only(
                          left: 14,
                          right: 14,
                          top: 4,
                          bottom: bottomInset + 20,
                        ),
                        itemCount: _searchResults.length,
                        itemBuilder: (context, index) {
                          final item = _searchResults[index];
                          final videoId = item['videoId']?.toString() ?? '';
                          final title = item['title']?.toString() ?? 'YouTube Video';
                          final channel = item['channelTitle']?.toString() ?? '';
                          final duration = item['duration']?.toString() ?? '';
                          final views = item['views']?.toString() ?? '';
                          final rawThumb = item['thumbnail']?.toString() ?? '';
                          final thumb = rawThumb.isEmpty
                              ? 'https://i.ytimg.com/vi/$videoId/hqdefault.jpg'
                              : (rawThumb.startsWith('//') ? 'https:$rawThumb' : rawThumb);
                          final vUrl = item['videoUrl']?.toString() ?? 'https://www.youtube.com/watch?v=$videoId';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1B2E),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white.withOpacity(0.06)),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.of(context).pop();
                                widget.onVideoSelected(vUrl, videoId, title, thumb);
                                Fluttertoast.showToast(msg: "▶ Playing: $title");
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // 16:9 Thumbnail with Duration Badge
                                    Stack(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: CachedNetworkImage(
                                            imageUrl: thumb,
                                            width: 110,
                                            height: 66,
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) => Container(
                                              width: 110,
                                              height: 66,
                                              color: Colors.black38,
                                              child: const Center(child: Icon(Icons.movie, color: Colors.white30)),
                                            ),
                                            errorWidget: (_, __, ___) => Container(
                                              width: 110,
                                              height: 66,
                                              color: Colors.black38,
                                              child: const Center(child: Icon(Icons.broken_image, color: Colors.white30)),
                                            ),
                                          ),
                                        ),
                                        if (duration.isNotEmpty)
                                          Positioned(
                                            bottom: 4,
                                            right: 4,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                              decoration: BoxDecoration(
                                                color: Colors.black.withOpacity(0.8),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                duration,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(width: 10),
                                    // Title & Channel info
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.bold,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  channel,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    color: Colors.white70,
                                                    fontSize: 11,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (views.isNotEmpty)
                                            Text(
                                              views,
                                              style: const TextStyle(
                                                color: Colors.white38,
                                                fontSize: 10,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    // Play Button
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [Color(0xFFFF0000), Color(0xFFC2185B)],
                                        ),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: const [
                                          Icon(Icons.play_arrow_rounded, color: Colors.white, size: 14),
                                          SizedBox(width: 2),
                                          Text(
                                            "Play",
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
