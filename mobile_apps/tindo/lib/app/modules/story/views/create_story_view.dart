import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import '../controllers/story_controller.dart';

class CreateStoryView extends StatefulWidget {
  final File? initialFile;
  final bool initialIsVideo;
  const CreateStoryView({Key? key, this.initialFile, this.initialIsVideo = false}) : super(key: key);

  @override
  State<CreateStoryView> createState() => _CreateStoryViewState();
}

class _CreateStoryViewState extends State<CreateStoryView> {
  final StoryController _storyController = Get.isRegistered<StoryController>()
      ? Get.find<StoryController>()
      : Get.put(StoryController());
  File? _selectedMedia;
  bool _isVideo = false;
  final ImagePicker _picker = ImagePicker();
  VideoPlayerController? _videoPlayerController;
  final TextEditingController _captionController = TextEditingController();

  // Music Selection State
  String? _selectedMusicTitle;
  String? _selectedMusicUrl;
  String? _selectedCustomAudioPath;
  late AudioPlayer _previewPlayer;
  String? _currentlyPlayingPreviewUrl;
  bool _isPlayingPreview = false;

  final List<Map<String, String>> _defaultMusicList = [
    {
      "title": "Lofi Chill Sunset",
      "artist": "Chill Beats",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-1.mp3",
      "genre": "Lofi / Relax",
    },
    {
      "title": "Acoustic Melody",
      "artist": "Guitar Harmony",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-2.mp3",
      "genre": "Acoustic",
    },
    {
      "title": "Upbeat Pop Rhythm",
      "artist": "Summer Party",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-3.mp3",
      "genre": "Pop / Dance",
    },
    {
      "title": "Romantic Piano Dream",
      "artist": "Soft Classical",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-4.mp3",
      "genre": "Romantic",
    },
    {
      "title": "Dreamy Synthwave",
      "artist": "Retro Glow",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-8.mp3",
      "genre": "Electronic",
    },
    {
      "title": "Night City Groove",
      "artist": "Urban Chill",
      "url": "https://www.soundhelix.com/examples/mp3/SoundHelix-Song-9.mp3",
      "genre": "R&B / Soul",
    },
  ];

  @override
  void initState() {
    super.initState();
    _previewPlayer = AudioPlayer();
    _previewPlayer.playerStateStream.listen((state) {
      if (mounted) {
        setState(() {
          _isPlayingPreview = state.playing && state.processingState != ProcessingState.completed;
        });
      }
    });

    if (widget.initialFile != null) {
      _selectedMedia = widget.initialFile;
      _isVideo = widget.initialIsVideo;
      if (_isVideo) {
        _initVideoController(_selectedMedia!);
      }
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showPickOptionDialog();
      });
    }
  }

  void _initVideoController(File file) {
    _videoPlayerController?.dispose();
    _videoPlayerController = VideoPlayerController.file(file)
      ..initialize().then((_) {
        setState(() {});
        _videoPlayerController?.setLooping(true);
        _videoPlayerController?.play();
      });
  }

  @override
  void dispose() {
    _previewPlayer.dispose();
    _videoPlayerController?.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickFromCamera(bool isVideo) async {
    try {
      final XFile? file = isVideo
          ? await _picker.pickVideo(source: ImageSource.camera, maxDuration: const Duration(seconds: 30))
          : await _picker.pickImage(source: ImageSource.camera, imageQuality: 90);
      if (file != null) {
        setState(() {
          _selectedMedia = File(file.path);
          _isVideo = isVideo;
        });
        if (isVideo) {
          _initVideoController(_selectedMedia!);
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error opening camera: $e");
    }
  }

  Future<void> _pickFromGallery(bool isVideo) async {
    try {
      final XFile? file = isVideo
          ? await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 60))
          : await _picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
      if (file != null) {
        setState(() {
          _selectedMedia = File(file.path);
          _isVideo = isVideo;
        });
        if (isVideo) {
          _initVideoController(_selectedMedia!);
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error selecting media: $e");
    }
  }

  void _showPickOptionDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E1E1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                "Add to your Story",
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildPickerAction(
                    icon: Icons.camera_alt_rounded,
                    label: "Camera Photo",
                    gradient: const [Color(0xFFFF8A00), Color(0xFFE52E71)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickFromCamera(false);
                    },
                  ),
                  _buildPickerAction(
                    icon: Icons.videocam_rounded,
                    label: "Camera Video",
                    gradient: const [Color(0xFF833AB4), Color(0xFFFD1D1D)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickFromCamera(true);
                    },
                  ),
                  _buildPickerAction(
                    icon: Icons.photo_library_rounded,
                    label: "Gallery Photo",
                    gradient: const [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickFromGallery(false);
                    },
                  ),
                  _buildPickerAction(
                    icon: Icons.video_library_rounded,
                    label: "Gallery Video",
                    gradient: const [Color(0xFF10B981), Color(0xFF047857)],
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickFromGallery(true);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  void _showMusicSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF181824),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.72,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: const [
                        Icon(Icons.music_note_rounded, color: Color(0xFFFF2A6D), size: 24),
                        SizedBox(width: 8),
                        Text(
                          "Story Music & BGM",
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white54),
                      onPressed: () {
                        _previewPlayer.stop();
                        Navigator.pop(ctx);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Upload Custom Audio Button
                GestureDetector(
                  onTap: () async {
                    _previewPlayer.stop();
                    try {
                      FilePickerResult? result = await FilePicker.platform.pickFiles(
                        type: FileType.audio,
                        allowMultiple: false,
                      );
                      if (result != null && result.files.single.path != null) {
                        final path = result.files.single.path!;
                        final name = result.files.single.name;
                        setState(() {
                          _selectedCustomAudioPath = path;
                          _selectedMusicUrl = null;
                          _selectedMusicTitle = name.replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '');
                        });
                        Navigator.pop(ctx);
                        Fluttertoast.showToast(msg: "Custom track selected: $_selectedMusicTitle");
                      }
                    } catch (e) {
                      Fluttertoast.showToast(msg: "Could not pick audio: $e");
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6B48FF), Color(0xFF9C27B0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFF6B48FF).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3)),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Icon(Icons.upload_file_rounded, color: Colors.white, size: 22),
                        SizedBox(width: 10),
                        Text(
                          "Upload Audio from Device",
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),
                const Text(
                  "Popular Featured Sounds",
                  style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 10),

                // List of Default Musics
                Expanded(
                  child: ListView.separated(
                    itemCount: _defaultMusicList.length,
                    separatorBuilder: (_, __) => const Divider(color: Colors.white10, height: 1),
                    itemBuilder: (context, index) {
                      final item = _defaultMusicList[index];
                      final isSelected = _selectedMusicTitle == item["title"];
                      final isPreviewing = _currentlyPlayingPreviewUrl == item["url"] && _isPlayingPreview;

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        leading: GestureDetector(
                          onTap: () async {
                            if (isPreviewing) {
                              await _previewPlayer.pause();
                              setSheetState(() {});
                            } else {
                              _currentlyPlayingPreviewUrl = item["url"];
                              await _previewPlayer.setUrl(item["url"]!);
                              await _previewPlayer.play();
                              setSheetState(() {});
                            }
                          },
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: isPreviewing
                                    ? [const Color(0xFF00F2FE), const Color(0xFF4FACFE)]
                                    : [const Color(0xFF2C2D3E), const Color(0xFF1E1E2E)],
                              ),
                            ),
                            child: Icon(
                              isPreviewing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                              color: isPreviewing ? Colors.black : Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                        title: Text(
                          item["title"] ?? "",
                          style: TextStyle(
                            color: isSelected ? const Color(0xFFFF2A6D) : Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          "${item["artist"]} • ${item["genre"]}",
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
                        ),
                        trailing: ElevatedButton(
                          onPressed: () {
                            _previewPlayer.stop();
                            setState(() {
                              _selectedMusicTitle = item["title"];
                              _selectedMusicUrl = item["url"];
                              _selectedCustomAudioPath = null;
                            });
                            Navigator.pop(ctx);
                            Fluttertoast.showToast(msg: "Music selected: ${item["title"]}");
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isSelected ? const Color(0xFFFF2A6D) : Colors.white12,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          ),
                          child: Text(
                            isSelected ? "Selected" : "Use",
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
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
        },
      ),
    ).then((_) {
      _previewPlayer.stop();
    });
  }

  Widget _buildPickerAction({
    required IconData icon,
    required String label,
    required List<Color> gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
              boxShadow: [
                BoxShadow(color: gradient.first.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _handleUpload() async {
    if (_selectedMedia == null) {
      Fluttertoast.showToast(msg: "Please select an image or video first");
      return;
    }
    bool success = await _storyController.uploadStory(
      _selectedMedia!.path,
      _isVideo,
      musicTitle: _selectedMusicTitle,
      musicUrl: _selectedMusicUrl,
      audioPath: _selectedCustomAudioPath,
    );
    if (success) {
      Fluttertoast.showToast(msg: "Story published successfully! 🎉");
      Get.back();
    } else {
      Fluttertoast.showToast(msg: "Failed to upload story. Please try again.");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Media Preview
          if (_selectedMedia != null)
            Positioned.fill(
              child: _isVideo
                  ? (_videoPlayerController != null && _videoPlayerController!.value.isInitialized
                      ? Center(
                          child: AspectRatio(
                            aspectRatio: _videoPlayerController!.value.aspectRatio,
                            child: VideoPlayer(_videoPlayerController!),
                          ),
                        )
                      : const Center(child: CircularProgressIndicator(color: Colors.white)))
                  : Image.file(_selectedMedia!, fit: BoxFit.cover),
            )
          else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_rounded, size: 80, color: Colors.white.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  const Text(
                    "No media selected",
                    style: TextStyle(color: Colors.white54, fontSize: 16),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: _showPickOptionDialog,
                    icon: const Icon(Icons.add_a_photo, color: Colors.white),
                    label: const Text("Select Media", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE1306C),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                  ),
                ],
              ),
            ),

          // Gradient Top Shadow
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 130,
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

          // Selected Music Sticker Banner
          if (_selectedMusicTitle != null && _selectedMusicTitle!.isNotEmpty)
            Positioned(
              top: MediaQuery.of(context).padding.top + 58,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFF2A6D).withOpacity(0.5)),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFFFF2A6D).withOpacity(0.2), blurRadius: 10),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(Icons.music_note_rounded, color: Color(0xFFFF2A6D), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedMusicTitle!,
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedMusicTitle = null;
                          _selectedMusicUrl = null;
                          _selectedCustomAudioPath = null;
                        });
                      },
                      child: const Icon(Icons.cancel_rounded, color: Colors.white70, size: 18),
                    ),
                  ],
                ),
              ),
            ),

          // Top Header Action Bar
          Positioned(
            top: MediaQuery.of(context).padding.top + 8,
            left: 12,
            right: 12,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30),
                  onPressed: () => Get.back(),
                ),
                Row(
                  children: [
                    // Music Button
                    GestureDetector(
                      onTap: _showMusicSelectionSheet,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _selectedMusicTitle != null
                              ? const Color(0xFFFF2A6D)
                              : Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Row(
                          children: const [
                            Icon(Icons.music_note_rounded, color: Colors.white, size: 18),
                            SizedBox(width: 4),
                            Text(
                              "Music",
                              style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.refresh_rounded, color: Colors.white, size: 26),
                      onPressed: _showPickOptionDialog,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Bottom Share Bar
          if (_selectedMedia != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.of(context).padding.bottom + 16,
              child: Obx(
                () => _storyController.isLoading.value
                    ? Container(
                        height: 54,
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: const Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                              ),
                              SizedBox(width: 14),
                              Text("Publishing Story...", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: _handleUpload,
                              child: Container(
                                height: 52,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCAF45)],
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                  ),
                                  borderRadius: BorderRadius.circular(26),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFFD1D1D).withOpacity(0.4),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.send_rounded, color: Colors.white, size: 20),
                                      SizedBox(width: 8),
                                      Text(
                                        "Share to Your Story",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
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
              ),
            ),
        ],
      ),
    );
  }
}
