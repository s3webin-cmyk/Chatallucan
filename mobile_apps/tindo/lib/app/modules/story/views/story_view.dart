import 'dart:async';
import 'dart:convert';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:just_audio/just_audio.dart';
import 'package:chat_all_u_can/app/API_Models/story_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:http/http.dart' as http;
import '../controllers/story_controller.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class StoryView extends StatefulWidget {
  final UserStory userStory;
  final List<UserStory>? allUserStories;
  final int initialUserIndex;

  const StoryView({
    Key? key,
    required this.userStory,
    this.allUserStories,
    this.initialUserIndex = 0,
  }) : super(key: key);

  @override
  State<StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<StoryView> with SingleTickerProviderStateMixin {
  final StoryController _storyController = Get.isRegistered<StoryController>()
      ? Get.find<StoryController>()
      : Get.put(StoryController());

  late List<UserStory> _userStoriesList;
  late int _currentUserIndex;
  int _currentStoryIndex = 0;

  late AnimationController _animController;
  VideoPlayerController? _videoController;
  AudioPlayer? _bgMusicPlayer;
  bool _isPaused = false;
  final TextEditingController _replyController = TextEditingController();

  String _resolveImage(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  @override
  void initState() {
    super.initState();
    _userStoriesList = widget.allUserStories ?? [widget.userStory];
    _currentUserIndex = widget.initialUserIndex.clamp(0, _userStoriesList.length - 1);

    _animController = AnimationController(vsync: this);
    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _onStoryFinished();
      }
    });

    _loadStory(0);
  }

  UserStory get _currentUserStory => _userStoriesList[_currentUserIndex];
  List<StoryItem> get _stories => _currentUserStory.stories ?? [];
  StoryItem? get _currentStoryItem =>
      (_stories.isNotEmpty && _currentStoryIndex < _stories.length)
          ? _stories[_currentStoryIndex]
          : null;

  void _loadStory(int storyIndex) {
    _animController.stop();
    _animController.reset();
    _videoController?.dispose();
    _videoController = null;
    _bgMusicPlayer?.dispose();
    _bgMusicPlayer = null;

    if (_stories.isEmpty || storyIndex >= _stories.length) {
      _moveToNextUser();
      return;
    }

    setState(() {
      _currentStoryIndex = storyIndex;
      _isPaused = false;
    });

    final story = _stories[_currentStoryIndex];
    if (story.sId != null) {
      _storyController.viewStory(story.sId!);
    }

    // Play Background Music if present
    if (story.musicUrl != null && story.musicUrl!.isNotEmpty) {
      final musicAudioUrl = _resolveImage(story.musicUrl);
      _bgMusicPlayer = AudioPlayer();
      _bgMusicPlayer!.setUrl(musicAudioUrl).then((_) {
        if (mounted && !_isPaused) {
          _bgMusicPlayer?.setLoopMode(LoopMode.one);
          _bgMusicPlayer?.play();
        }
      }).catchError((e) {
        debugPrint("Story music playback error: $e");
      });
    }

    if (story.video != null && story.video!.isNotEmpty) {
      final videoUrl = _resolveImage(story.video);
      _videoController = VideoPlayerController.network(videoUrl)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            final duration = _videoController!.value.duration;
            _animController.duration = duration > Duration.zero ? duration : const Duration(seconds: 7);
            _videoController!.play();
            _animController.forward();
          }
        }).catchError((e) {
          // Fallback to 5 seconds on video error
          if (mounted) {
            _animController.duration = const Duration(seconds: 5);
            _animController.forward();
          }
        });
    } else {
      _animController.duration = const Duration(seconds: 5);
      _animController.forward();
    }
  }

  void _onStoryFinished() {
    if (_currentStoryIndex < _stories.length - 1) {
      _loadStory(_currentStoryIndex + 1);
    } else {
      _moveToNextUser();
    }
  }

  void _moveToNextUser() {
    if (_currentUserIndex < _userStoriesList.length - 1) {
      setState(() {
        _currentUserIndex++;
        _currentStoryIndex = 0;
      });
      _loadStory(0);
    } else {
      Get.back();
    }
  }

  void _moveToPreviousUser() {
    if (_currentUserIndex > 0) {
      setState(() {
        _currentUserIndex--;
        _currentStoryIndex = 0;
      });
      _loadStory(0);
    } else {
      _loadStory(0);
    }
  }

  void _onTapScreen(TapUpDetails details) {
    final screenWidth = MediaQuery.of(context).size.width;
    final dx = details.globalPosition.dx;

    if (dx < screenWidth * 0.3) {
      // Tap left: previous story or previous user
      if (_currentStoryIndex > 0) {
        _loadStory(_currentStoryIndex - 1);
      } else {
        _moveToPreviousUser();
      }
    } else {
      // Tap right: next story
      if (_currentStoryIndex < _stories.length - 1) {
        _loadStory(_currentStoryIndex + 1);
      } else {
        _moveToNextUser();
      }
    }
  }

  void _pause() {
    if (!_isPaused) {
      _isPaused = true;
      _animController.stop();
      _videoController?.pause();
      _bgMusicPlayer?.pause();
    }
  }

  void _resume() {
    if (_isPaused) {
      _isPaused = false;
      _animController.forward();
      _videoController?.play();
      _bgMusicPlayer?.play();
    }
  }

  String _getTimeAgo(String? dateStr) {
    if (dateStr == null) return "Just now";
    try {
      final dt = DateTime.parse(dateStr);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return "Just now";
      if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
      if (diff.inHours < 24) return "${diff.inHours}h ago";
      return "${diff.inDays}d ago";
    } catch (_) {
      return "Recent";
    }
  }

  Future<void> _sendQuickReaction(String emoji) async {
    Fluttertoast.showToast(msg: "Sent $emoji to ${_currentUserStory.name ?? 'User'}");
  }

  Future<void> _deleteCurrentStory() async {
    final story = _currentStoryItem;
    if (story == null || story.sId == null) return;
    
    _pause();
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF222222),
        title: const Text("Delete Story?", style: TextStyle(color: Colors.white)),
        content: const Text("Are you sure you want to delete this story?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel", style: TextStyle(color: Colors.white60)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final response = await http.delete(
          Uri.parse("${Constant.BASE_URL}story?storyId=${story.sId}"),
          headers: AuthHeaders.headers(),
        );
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data is Map && data["status"] == true) {
            _storyController.fetchStories();
            Fluttertoast.showToast(msg: "Story deleted");
            Get.back();
            return;
          }
          Fluttertoast.showToast(
            msg: (data is Map ? data["message"] : null)?.toString() ?? "Failed to delete story",
          );
        } else {
          Fluttertoast.showToast(msg: "Failed to delete story (${response.statusCode})");
        }
        _resume();
      } catch (e) {
        Fluttertoast.showToast(msg: "Failed to delete: $e");
        _resume();
      }
    } else {
      _resume();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    _videoController?.dispose();
    _bgMusicPlayer?.dispose();
    _replyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentStory = _currentStoryItem;
    final isMyStory = _currentUserStory.sId == userID;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapUp: _onTapScreen,
        onLongPressStart: (_) => _pause(),
        onLongPressEnd: (_) => _resume(),
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity != null && details.primaryVelocity! > 300) {
            Get.back();
          }
        },
        child: Stack(
          children: [
            // Media Content
            if (currentStory != null)
              Positioned.fill(
                child: currentStory.video != null && currentStory.video!.isNotEmpty
                    ? (_videoController != null && _videoController!.value.isInitialized
                        ? Center(
                            child: AspectRatio(
                              aspectRatio: _videoController!.value.aspectRatio,
                              child: VideoPlayer(_videoController!),
                            ),
                          )
                        : const Center(child: CircularProgressIndicator(color: Colors.white)))
                    : AppAnimatedAwareNetworkImage(
                        imageUrl: _resolveImage(currentStory.image),
                        fit: BoxFit.contain,
                        placeholder: const Center(
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        errorWidget: const Center(
                          child: Icon(Icons.broken_image_rounded, color: Colors.white38, size: 60),
                        ),
                      ),
              )
            else
              const Center(
                child: Text("No story available", style: TextStyle(color: Colors.white)),
              ),

            // Top Gradient
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 140,
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black87, Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),

            // Segmented Progress Bars
            Positioned(
              top: MediaQuery.of(context).padding.top + 8,
              left: 10,
              right: 10,
              child: AnimatedBuilder(
                animation: _animController,
                builder: (context, child) {
                  return Row(
                    children: List.generate(_stories.length, (idx) {
                      double progress;
                      if (idx < _currentStoryIndex) {
                        progress = 1.0;
                      } else if (idx == _currentStoryIndex) {
                        progress = _animController.value;
                      } else {
                        progress = 0.0;
                      }

                      return Expanded(
                        child: Container(
                          height: 2.5,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.35),
                            borderRadius: BorderRadius.circular(2),
                          ),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ),

            // Top User Info Header
            Positioned(
              top: MediaQuery.of(context).padding.top + 18,
              left: 12,
              right: 12,
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                    ),
                    clipBehavior: Clip.hardEdge,
                    child: (_currentUserStory.profileImage == null ||
                            _currentUserStory.profileImage!.isEmpty ||
                            _currentUserStory.profileImage == "null")
                        ? CircleAvatar(
                            backgroundColor: Colors.grey.shade800,
                            backgroundImage: AssetImage(AppImages.maleUser),
                          )
                        : CachedNetworkImage(
                            imageUrl: _resolveImage(_currentUserStory.profileImage),
                            fit: BoxFit.cover,
                            placeholder: (c, u) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                            errorWidget: (c, u, e) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _currentUserStory.name ?? "User",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (currentStory != null) ...[
                          Row(
                            children: [
                              Text(
                                _getTimeAgo(currentStory.createdAt),
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 10.5,
                                  shadows: const [Shadow(color: Colors.black, blurRadius: 4)],
                                ),
                              ),
                              if (currentStory.musicTitle != null && currentStory.musicTitle!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black45,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.music_note, color: Color(0xFFFF2A6D), size: 11),
                                      const SizedBox(width: 3),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 120),
                                        child: Text(
                                          currentStory.musicTitle!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (isMyStory)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 22),
                      onPressed: _deleteCurrentStory,
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
            ),

            // Bottom Quick Reply & Reactions Bar (if not my story)
            if (!isMyStory)
              Positioned(
                bottom: MediaQuery.of(context).padding.bottom + 12,
                left: 12,
                right: 12,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Quick Emojis
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: ['❤️', '🔥', '👏', '😂', '😍', '🎉'].map((em) {
                        return GestureDetector(
                          onTap: () => _sendQuickReaction(em),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.4),
                              shape: BoxShape.circle,
                            ),
                            child: Text(em, style: const TextStyle(fontSize: 22)),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    // Reply Box
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _replyController,
                                    style: const TextStyle(color: Colors.white, fontSize: 13),
                                    decoration: const InputDecoration(
                                      hintText: "Send message...",
                                      hintStyle: TextStyle(color: Colors.white70, fontSize: 13),
                                      border: InputBorder.none,
                                      isDense: true,
                                    ),
                                    onTap: _pause,
                                    onSubmitted: (text) {
                                      if (text.trim().isNotEmpty) {
                                        Fluttertoast.showToast(msg: "Sent message: $text");
                                        _replyController.clear();
                                      }
                                      _resume();
                                    },
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    if (_replyController.text.trim().isNotEmpty) {
                                      Fluttertoast.showToast(msg: "Sent message: ${_replyController.text}");
                                      _replyController.clear();
                                    }
                                    _resume();
                                  },
                                  child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: () => _sendQuickReaction('❤️'),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white30, width: 1),
                            ),
                            child: const Center(
                              child: Icon(Icons.favorite_rounded, color: Color(0xFFFF2D55), size: 24),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
