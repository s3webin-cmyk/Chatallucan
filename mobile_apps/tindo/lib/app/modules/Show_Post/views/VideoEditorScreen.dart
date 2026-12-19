import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/MusicLibraryScreen.dart';

class VideoEditorResult {
  final File videoFile;
  final double start;
  final double end;
  final String? musicUrl;

  VideoEditorResult({required this.videoFile, required this.start, required this.end, this.musicUrl});
}

class VideoEditorScreen extends StatefulWidget {
  final File videoFile;

  const VideoEditorScreen({Key? key, required this.videoFile}) : super(key: key);

  @override
  State<VideoEditorScreen> createState() => _VideoEditorScreenState();
}

class _VideoEditorScreenState extends State<VideoEditorScreen> {
  late VideoPlayerController _controller;
  double _startValue = 0.0;
  double _endValue = 1.0;
  double _duration = 1.0;
  String? _selectedMusicUrl;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.file(widget.videoFile)
      ..initialize().then((_) {
        setState(() {
          _duration = _controller.value.duration.inMilliseconds.toDouble() / 1000.0;
          _endValue = _duration > 60.0 ? 60.0 : _duration;
          _isInitialized = true;
        });
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSave() {
    Get.back(result: VideoEditorResult(
      videoFile: widget.videoFile,
      start: _startValue,
      end: _endValue,
      musicUrl: _selectedMusicUrl,
    ));
  }

  Future<void> _pickMusic() async {
    final result = await Get.to(() => const MusicLibraryScreen());
    if (result != null && result is String) {
      setState(() {
        _selectedMusicUrl = result;
      });
      Get.snackbar("Music Selected", "Selected track will be merged on the server.", backgroundColor: Colors.green, colorText: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Edit Reel", style: TextStyle(fontFamily: 'abold')),
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.check, color: ThemeColor.pink, size: 30),
            onPressed: _onSave,
          )
        ],
      ),
      body: !_isInitialized 
          ? const Center(child: CircularProgressIndicator(color: ThemeColor.pink))
          : Column(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: _controller.value.aspectRatio,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          VideoPlayer(_controller),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _controller.value.isPlaying ? _controller.pause() : _controller.play();
                              });
                            },
                            child: Icon(
                              _controller.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline,
                              size: 70,
                              color: Colors.white.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.only(left: 20, right: 20, top: 30, bottom: 20),
                    color: const Color(0xFF1E293B),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.timer_outlined, color: Colors.white70, size: 16),
                            const SizedBox(width: 10),
                            Text(
                              "Trim: ${_startValue.toStringAsFixed(1)}s - ${_endValue.toStringAsFixed(1)}s",
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            Text(
                              "Max 60s",
                              style: TextStyle(color: (_endValue - _startValue) > 61 ? Colors.red : Colors.white38, fontSize: 12),
                            ),
                          ],
                        ),
                        RangeSlider(
                          values: RangeValues(_startValue, _endValue),
                          min: 0.0,
                          max: _duration,
                          activeColor: ThemeColor.pink,
                          inactiveColor: Colors.white10,
                          onChanged: (values) {
                            if (values.end - values.start <= 60.1) {
                              setState(() {
                                _startValue = values.start;
                                _endValue = values.end;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ThemeColor.pink,
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                              ),
                              icon: const Icon(Icons.music_note, color: Colors.white),
                              label: Text(_selectedMusicUrl != null ? "Change Music" : "Add Music", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              onPressed: _pickMusic,
                            ),
                          ],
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
