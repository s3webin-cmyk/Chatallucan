import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/create_post_services.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/MusicSelectionSheet.dart';
import 'package:fluttertoast/fluttertoast.dart';

class FilterItem {
  final String name;
  final String icon;
  final List<double>? matrix;

  const FilterItem({
    required this.name,
    required this.icon,
    this.matrix,
  });
}

class ReelCameraCreatorView extends StatefulWidget {
  final VoidCallback? onClose;
  const ReelCameraCreatorView({Key? key, this.onClose}) : super(key: key);

  @override
  State<ReelCameraCreatorView> createState() => _ReelCameraCreatorViewState();
}

class _ReelCameraCreatorViewState extends State<ReelCameraCreatorView> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _cameraController;
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;
  bool _isCapturing = false;

  // Video recording
  bool _isRecordingVideo = false;
  int _recordingDuration = 0;
  Timer? _recordingTimer;
  VideoPlayerController? _videoPlayerController;

  // Mode: 0 = Photo, 1 = Video
  int _captureMode = 1; // Default to video for reels

  // Filter selection (6 preset filters)
  int _selectedFilterIndex = 0;
  static const List<FilterItem> _filters = [
    FilterItem(name: "Normal", icon: "✨", matrix: null),
    FilterItem(
      name: "Warm Glow",
      icon: "🌅",
      matrix: [
        1.2, 0, 0, 0, 10,
        0, 1.05, 0, 0, 5,
        0, 0, 0.85, 0, -10,
        0, 0, 0, 1, 0,
      ],
    ),
    FilterItem(
      name: "Cool Cyber",
      icon: "🌌",
      matrix: [
        0.85, 0, 0, 0, -10,
        0, 1.1, 0, 0, 10,
        0, 0, 1.3, 0, 20,
        0, 0, 0, 1, 0,
      ],
    ),
    FilterItem(
      name: "Vintage Sepia",
      icon: "🎞️",
      matrix: [
        0.393, 0.769, 0.189, 0, 0,
        0.349, 0.686, 0.168, 0, 0,
        0.272, 0.534, 0.131, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    FilterItem(
      name: "Mono B&W",
      icon: "🖤",
      matrix: [
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0, 0, 0, 1, 0,
      ],
    ),
    FilterItem(
      name: "Rosy Glow",
      icon: "🌸",
      matrix: [
        1.2, 0, 0, 0, 15,
        0, 0.95, 0, 0, 0,
        0, 0, 1.05, 0, 10,
        0, 0, 0, 1, 0,
      ],
    ),
  ];

  // Selected media for post creation
  File? _capturedFile;
  bool _isVideo = false;
  SelectedMusic? _selectedMusic;
  final TextEditingController _captionController = TextEditingController();
  bool _isUploading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCameras();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordingTimer?.cancel();
    _cameraController?.dispose();
    _videoPlayerController?.dispose();
    _captionController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCameraController(_selectedCameraIndex);
    }
  }

  Future<void> _initCameras() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isNotEmpty) {
        _selectedCameraIndex = 0;
        await _initCameraController(_selectedCameraIndex);
      }
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  Future<void> _initCameraController(int index) async {
    if (_cameras.isEmpty) return;
    final previousController = _cameraController;
    
    final newController = CameraController(
      _cameras[index],
      ResolutionPreset.high,
      enableAudio: true,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await previousController?.dispose();

    if (mounted) {
      setState(() {
        _cameraController = newController;
        _isCameraInitialized = false;
      });
    }

    try {
      await newController.initialize();
      if (mounted) {
        setState(() {
          _isCameraInitialized = true;
          _selectedCameraIndex = index;
        });
      }
    } catch (e) {
      debugPrint("Camera controller init error: $e");
    }
  }

  void _switchCamera() {
    if (_cameras.length < 2 || _isRecordingVideo) return;
    final nextIndex = (_selectedCameraIndex + 1) % _cameras.length;
    _initCameraController(nextIndex);
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) return;
    try {
      if (_isFlashOn) {
        await _cameraController!.setFlashMode(FlashMode.off);
        if (mounted) setState(() => _isFlashOn = false);
      } else {
        await _cameraController!.setFlashMode(FlashMode.torch);
        if (mounted) setState(() => _isFlashOn = true);
      }
    } catch (e) {
      debugPrint("Flash toggle error: $e");
    }
  }

  Future<void> _takePhoto() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized || _isCapturing || _isRecordingVideo) return;

    try {
      setState(() => _isCapturing = true);
      final xFile = await _cameraController!.takePicture();
      if (mounted) {
        setState(() {
          _capturedFile = File(xFile.path);
          _isVideo = false;
          _isCapturing = false;
        });
      }
    } catch (e) {
      debugPrint("Take picture error: $e");
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _startVideoRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized || _isRecordingVideo) return;
    try {
      await _cameraController!.startVideoRecording();
      setState(() {
        _isRecordingVideo = true;
        _recordingDuration = 0;
      });
      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          _recordingDuration++;
        });
        if (_recordingDuration >= 60) {
          _stopVideoRecording();
        }
      });
    } catch (e) {
      debugPrint("Start video recording error: $e");
    }
  }

  Future<void> _stopVideoRecording() async {
    if (_cameraController == null || !_isRecordingVideo) return;
    try {
      _recordingTimer?.cancel();
      final xFile = await _cameraController!.stopVideoRecording();
      if (mounted) {
        setState(() {
          _isRecordingVideo = false;
          _capturedFile = File(xFile.path);
          _isVideo = true;
        });
        _initVideoPreview(File(xFile.path));
      }
    } catch (e) {
      debugPrint("Stop video recording error: $e");
      if (mounted) setState(() => _isRecordingVideo = false);
    }
  }

  void _initVideoPreview(File videoFile) {
    _videoPlayerController?.dispose();
    _videoPlayerController = VideoPlayerController.file(videoFile)
      ..initialize().then((_) {
        if (mounted) {
          setState(() {});
          _videoPlayerController?.setLooping(true);
          _videoPlayerController?.play();
        }
      });
  }

  Future<void> _pickFromGallery() async {
    final picker = ImagePicker();
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
        decoration: const BoxDecoration(
          color: Color(0xFF1A1A2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: ThemeColor.pink.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.video_library_rounded, color: ThemeColor.pink, size: 24),
              ),
              title: const Text("Select Video from Gallery", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: const Text("Upload high quality video reel", style: TextStyle(color: Colors.white60, fontSize: 12)),
              onTap: () async {
                Get.back();
                final picked = await picker.pickVideo(source: ImageSource.gallery);
                if (picked != null) {
                  setState(() {
                    _capturedFile = File(picked.path);
                    _isVideo = true;
                  });
                  _initVideoPreview(File(picked.path));
                }
              },
            ),
            const Divider(color: Colors.white12),
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blueAccent.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.photo_library_rounded, color: Colors.blueAccent, size: 24),
              ),
              title: const Text("Select Photo from Gallery", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: const Text("Upload photo with music & filters", style: TextStyle(color: Colors.white60, fontSize: 12)),
              onTap: () async {
                Get.back();
                final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
                if (picked != null) {
                  setState(() {
                    _capturedFile = File(picked.path);
                    _isVideo = false;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMusicSelector() async {
    final selected = await MusicSelectionSheet.show(context);
    if (selected != null && mounted) {
      setState(() {
        _selectedMusic = selected;
      });
    }
  }

  Future<void> _publishPost() async {
    if (_capturedFile == null) return;
    setState(() => _isUploading = true);

    try {
      final res = await CreatePostServices().createPostServices(
        _captionController.text.trim(),
        _isVideo ? null : _capturedFile,
        _isVideo ? _capturedFile : null,
        musicUrl: _selectedMusic?.audioUrl,
      );

      if (res != null && res.status == true) {
        Fluttertoast.showToast(msg: "Reel posted successfully!");
        try {
          final showPostController = Get.find<ShowPostController>();
          showPostController.getPost();
        } catch (_) {}

        // Reset state
        setState(() {
          _capturedFile = null;
          _captionController.clear();
          _selectedMusic = null;
        });
        _videoPlayerController?.dispose();
        _videoPlayerController = null;

        widget.onClose?.call();
      } else {
        Fluttertoast.showToast(msg: "Failed to upload post. Please try again.");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Upload error: $e");
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _discardCaptured() {
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    setState(() {
      _capturedFile = null;
      _captionController.clear();
    });
  }

  Widget _applyFilter(Widget child) {
    final matrix = _filters[_selectedFilterIndex].matrix;
    if (matrix == null) return child;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(matrix),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _capturedFile != null ? _buildPreviewScreen() : _buildCameraScreen(),
      ),
    );
  }

  // 1. Live Camera Screen
  Widget _buildCameraScreen() {
    return Stack(
      children: [
        // Camera Preview with Filter
        if (_isCameraInitialized && _cameraController != null)
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: _cameraController!.value.aspectRatio,
                child: _applyFilter(CameraPreview(_cameraController!)),
              ),
            ),
          )
        else
          const Center(
            child: CircularProgressIndicator(color: ThemeColor.pink),
          ),

        // Recording Timer Overlay
        if (_isRecordingVideo)
          Positioned(
            top: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.85),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.redAccent.withOpacity(0.4), blurRadius: 10),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "00:${_recordingDuration.toString().padLeft(2, '0')} / 01:00",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Top Control Overlay
        if (!_isRecordingVideo)
          Positioned(
            top: 10,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Close / Back button
                GestureDetector(
                  onTap: () => widget.onClose?.call(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close, color: Colors.white, size: 24),
                  ),
                ),

                // Music Selector Pill
                GestureDetector(
                  onTap: _openMusicSelector,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _selectedMusic != null ? ThemeColor.pink : Colors.white24,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.music_note,
                          color: _selectedMusic != null ? ThemeColor.pink : Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 130),
                          child: Text(
                            _selectedMusic != null ? _selectedMusic!.title : "Add Music",
                            style: TextStyle(
                              color: _selectedMusic != null ? Colors.white : Colors.white70,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_selectedMusic != null) ...[
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => setState(() => _selectedMusic = null),
                            child: const Icon(Icons.close, color: Colors.white54, size: 14),
                          )
                        ],
                      ],
                    ),
                  ),
                ),

                // Flash Toggle
                GestureDetector(
                  onTap: _toggleFlash,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _isFlashOn ? Icons.flash_on : Icons.flash_off,
                      color: _isFlashOn ? Colors.amber : Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Filter Selection Bar (Above Bottom Controls)
        Positioned(
          bottom: 125,
          left: 0,
          right: 0,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              itemBuilder: (context, index) {
                final filter = _filters[index];
                final isSelected = _selectedFilterIndex == index;
                return GestureDetector(
                  onTap: () => setState(() => _selectedFilterIndex = index),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? ThemeColor.pink : Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected ? Colors.white : Colors.white24,
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(filter.icon, style: const TextStyle(fontSize: 14)),
                        const SizedBox(width: 6),
                        Text(
                          filter.name,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),

        // Mode Switch (Photo / Video)
        if (!_isRecordingVideo)
          Positioned(
            bottom: 95,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: () => setState(() => _captureMode = 0),
                  child: Text(
                    "PHOTO",
                    style: TextStyle(
                      color: _captureMode == 0 ? Colors.amberAccent : Colors.white60,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                GestureDetector(
                  onTap: () => setState(() => _captureMode = 1),
                  child: Text(
                    "VIDEO",
                    style: TextStyle(
                      color: _captureMode == 1 ? ThemeColor.pink : Colors.white60,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Bottom Capture Controls
        Positioned(
          bottom: 20,
          left: 0,
          right: 0,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Gallery Button
              GestureDetector(
                onTap: _pickFromGallery,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 2),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 26),
                ),
              ),

              // Capture / Record Button
              GestureDetector(
                onTap: () {
                  if (_captureMode == 0) {
                    _takePhoto();
                  } else {
                    if (_isRecordingVideo) {
                      _stopVideoRecording();
                    } else {
                      _startVideoRecording();
                    }
                  }
                },
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _isRecordingVideo ? Colors.redAccent : Colors.white,
                      width: 4,
                    ),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(
                      color: _captureMode == 0
                          ? Colors.white
                          : (_isRecordingVideo ? Colors.redAccent : ThemeColor.pink),
                      borderRadius: BorderRadius.circular(_isRecordingVideo ? 8 : 40),
                    ),
                    child: _isRecordingVideo
                        ? const Center(child: Icon(Icons.stop_rounded, color: Colors.white, size: 36))
                        : null,
                  ),
                ),
              ),

              // Switch Lens Button
              GestureDetector(
                onTap: _switchCamera,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 2),
                  ),
                  child: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 26),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // 2. Post Preview & Caption Screen
  Widget _buildPreviewScreen() {
    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              // Top Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: _discardCaptured,
                    ),
                    Text(
                      _isVideo ? "New Video Reel" : "New Photo Reel",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    if (_isUploading)
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: ThemeColor.pink,
                        ),
                      )
                    else
                      ElevatedButton(
                        onPressed: _publishPost,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ThemeColor.pink,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        ),
                        child: const Text(
                          "Post",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Preview Image / Video Box
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.6),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  clipBehavior: Clip.hardEdge,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _applyFilter(
                        _isVideo && _videoPlayerController != null && _videoPlayerController!.value.isInitialized
                            ? AspectRatio(
                                aspectRatio: _videoPlayerController!.value.aspectRatio,
                                child: VideoPlayer(_videoPlayerController!),
                              )
                            : Image.file(
                                _capturedFile!,
                                fit: BoxFit.cover,
                              ),
                      ),

                      // Music tag overlay on media if selected
                      if (_selectedMusic != null)
                        Positioned(
                          top: 16,
                          left: 16,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.65),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: ThemeColor.pink.withOpacity(0.6)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.music_note, color: ThemeColor.pink, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  _selectedMusic!.title,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Bottom Compose Area
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    // Music Selection Button Row
                    GestureDetector(
                      onTap: _openMusicSelector,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: _selectedMusic != null ? ThemeColor.pink : Colors.white12,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.music_note,
                              color: _selectedMusic != null ? ThemeColor.pink : Colors.white70,
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedMusic != null
                                    ? "Sound: ${_selectedMusic!.title}"
                                    : "Add background music to reel",
                                style: TextStyle(
                                  color: _selectedMusic != null ? Colors.white : Colors.white60,
                                  fontSize: 14,
                                  fontWeight: _selectedMusic != null ? FontWeight.w600 : FontWeight.normal,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_selectedMusic != null)
                              GestureDetector(
                                onTap: () => setState(() => _selectedMusic = null),
                                child: const Icon(Icons.close, color: Colors.white54, size: 18),
                              )
                            else
                              const Icon(Icons.chevron_right, color: Colors.white54, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Caption input
                    TextField(
                      controller: _captionController,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      maxLines: 2,
                      decoration: InputDecoration(
                        hintText: "Write a caption for your reel...",
                        hintStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.08),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Uploading blocker overlay
        if (_isUploading)
          Positioned.fill(
            child: Container(
              color: Colors.black87,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: ThemeColor.pink),
                    SizedBox(height: 16),
                    Text(
                      "Publishing your reel...",
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
