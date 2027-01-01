import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';

class RoomMusicController extends GetxController {
  static RoomMusicController get to => Get.isRegistered<RoomMusicController>()
      ? Get.find<RoomMusicController>()
      : Get.put(RoomMusicController(), permanent: true);

  final AudioPlayer audioPlayer = AudioPlayer();
  final RxList<Map<String, dynamic>> playlist = <Map<String, dynamic>>[].obs;
  final RxInt currentPlayingIndex = (-1).obs;
  final RxBool isPlaying = false.obs;
  final RxBool isLooping = false.obs;
  final Rx<Duration> currentPosition = Duration.zero.obs;
  final Rx<Duration> totalDuration = Duration.zero.obs;
  final RxDouble volume = 1.0.obs;
  final RxString currentTrackTitle = "".obs;

  RtcEngine? _agoraEngine;
  String? _activeRoomId;
  dynamic _activeSocket;
  bool _usingAgoraMixing = false;
  StreamSubscription? _playerStateSub;
  StreamSubscription? _positionSub;
  StreamSubscription? _durationSub;

  void attachRoomContext({RtcEngine? engine, String? liveRoomId, dynamic socket}) {
    _agoraEngine = engine;
    _activeRoomId = liveRoomId;
    _activeSocket = socket;
  }

  void clearRoomContext() {
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        _agoraEngine!.stopAudioMixing();
      } catch (_) {}
    }
    _usingAgoraMixing = false;
    _agoraEngine = null;
    _activeRoomId = null;
    _activeSocket = null;
    isPlaying.value = false;
    currentPosition.value = Duration.zero;
    currentTrackTitle.value = "";
  }

  void _emitMusicState(String trackName, bool playing) {
    currentTrackTitle.value = trackName;
    if (_activeSocket != null && _activeRoomId != null && _activeRoomId!.isNotEmpty) {
      try {
        _activeSocket.emit("roomMusicState", {
          "liveRoom": _activeRoomId,
          "trackName": trackName,
          "isPlaying": playing,
        });
      } catch (_) {}
    }
  }

  @override
  void onInit() {
    super.onInit();
    _initAudioListeners();
  }

  @override
  void onClose() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _durationSub?.cancel();
    audioPlayer.dispose();
    super.onClose();
  }

  void _initAudioListeners() {
    _playerStateSub = audioPlayer.playerStateStream.listen((state) {
      isPlaying.value = state.playing && state.processingState != ProcessingState.completed;
      if (state.processingState == ProcessingState.completed) {
        if (!isLooping.value) {
          playNext();
        }
      }
    });

    _positionSub = audioPlayer.positionStream.listen((pos) {
      currentPosition.value = pos;
    });

    _durationSub = audioPlayer.durationStream.listen((dur) {
      if (dur != null) {
        totalDuration.value = dur;
      }
    });
  }

  Future<void> pickAndAddMusic() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['mp3', 'm4a', 'wav', 'aac', 'ogg'],
        allowMultiple: true,
      );

      if (result != null && result.files.isNotEmpty) {
        int addedCount = 0;
        for (var file in result.files) {
          if (file.path != null && File(file.path!).existsSync()) {
            bool alreadyExists = playlist.any((item) => item['path'] == file.path);
            if (!alreadyExists) {
              playlist.add({
                'name': file.name,
                'path': file.path!,
                'size': '${(file.size / (1024 * 1024)).toStringAsFixed(1)} MB',
              });
              addedCount++;
            }
          }
        }
        if (addedCount > 0) {
          Fluttertoast.showToast(msg: "Added $addedCount track(s) to room music!");
          if (currentPlayingIndex.value == -1 && playlist.isNotEmpty) {
            playTrack(0);
          }
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error selecting audio: $e");
    }
  }

  Future<void> playTrack(int index) async {
    if (index < 0 || index >= playlist.length) return;
    try {
      currentPlayingIndex.value = index;
      final String path = playlist[index]['path'];
      final String name = (playlist[index]['name'] ?? 'Audio Track').toString();
      await audioPlayer.stop();
      if (isAgoraEngineUsable(_agoraEngine)) {
        try {
          await _agoraEngine!.stopAudioMixing();
          await _agoraEngine!.startAudioMixing(
            filePath: path,
            loopback: false,
            cycle: isLooping.value ? -1 : 1,
          );
          await _agoraEngine!.adjustAudioMixingVolume((volume.value * 100).round());
          _usingAgoraMixing = true;
          isPlaying.value = true;
          _emitMusicState(name, true);
          Fluttertoast.showToast(msg: "Playing in room: $name");
          return;
        } catch (_) {
          _usingAgoraMixing = false;
        }
      }
      _usingAgoraMixing = false;
      await audioPlayer.setFilePath(path);
      await audioPlayer.setVolume(volume.value);
      await audioPlayer.setLoopMode(isLooping.value ? LoopMode.one : LoopMode.off);
      await audioPlayer.play();
      _emitMusicState(name, true);
      Fluttertoast.showToast(msg: "Playing: $name");
    } catch (e) {
      Fluttertoast.showToast(msg: "Failed to play audio: $e");
    }
  }

  Future<void> togglePlayPause() async {
    if (currentPlayingIndex.value == -1 && playlist.isNotEmpty) {
      playTrack(0);
      return;
    }
    final name = (currentPlayingIndex.value >= 0 && currentPlayingIndex.value < playlist.length)
        ? (playlist[currentPlayingIndex.value]['name'] ?? 'Audio Track').toString()
        : currentTrackTitle.value;
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        if (isPlaying.value) {
          await _agoraEngine!.pauseAudioMixing();
          isPlaying.value = false;
          _emitMusicState(name, false);
        } else {
          await _agoraEngine!.resumeAudioMixing();
          isPlaying.value = true;
          _emitMusicState(name, true);
        }
      } catch (_) {
        _usingAgoraMixing = false;
        isPlaying.value = false;
      }
      return;
    }
    if (audioPlayer.playing) {
      await audioPlayer.pause();
      _emitMusicState(name, false);
    } else {
      await audioPlayer.play();
      _emitMusicState(name, true);
    }
  }

  Future<void> stopMusic() async {
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        await _agoraEngine!.stopAudioMixing();
      } catch (_) {}
    }
    _usingAgoraMixing = false;
    try {
      await audioPlayer.stop();
    } catch (_) {}
    currentPosition.value = Duration.zero;
    isPlaying.value = false;
    _emitMusicState("", false);
  }

  Future<void> playNext() async {
    if (playlist.isEmpty) return;
    int nextIndex = (currentPlayingIndex.value + 1) % playlist.length;
    playTrack(nextIndex);
  }

  Future<void> playPrevious() async {
    if (playlist.isEmpty) return;
    int prevIndex = (currentPlayingIndex.value - 1 + playlist.length) % playlist.length;
    playTrack(prevIndex);
  }

  void toggleLoop() {
    isLooping.value = !isLooping.value;
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        final savedPos = currentPosition.value.inMilliseconds;
        final path = (currentPlayingIndex.value >= 0 && currentPlayingIndex.value < playlist.length)
            ? playlist[currentPlayingIndex.value]['path']?.toString()
            : null;
        if (path != null && path.isNotEmpty) {
          _agoraEngine!.stopAudioMixing();
          _agoraEngine!.startAudioMixing(
            filePath: path,
            loopback: false,
            cycle: isLooping.value ? -1 : 1,
          );
          if (savedPos > 0) {
            _agoraEngine!.setAudioMixingPosition(savedPos);
          }
          _agoraEngine!.adjustAudioMixingVolume((volume.value * 100).round());
        }
      } catch (_) {}
    } else {
      audioPlayer.setLoopMode(isLooping.value ? LoopMode.one : LoopMode.off);
    }
    Fluttertoast.showToast(msg: isLooping.value ? "Repeat Current: ON" : "Repeat Current: OFF");
  }

  void removeTrack(int index) {
    if (index < 0 || index >= playlist.length) return;
    if (index == currentPlayingIndex.value) {
      if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
        try {
          _agoraEngine!.stopAudioMixing();
        } catch (_) {}
      }
      _usingAgoraMixing = false;
      audioPlayer.stop();
      isPlaying.value = false;
      currentPosition.value = Duration.zero;
      currentPlayingIndex.value = -1;
      _emitMusicState("", false);
    } else if (index < currentPlayingIndex.value) {
      currentPlayingIndex.value--;
    }
    playlist.removeAt(index);
    Fluttertoast.showToast(msg: "Track removed");
  }

  void seek(Duration position) {
    currentPosition.value = position;
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        _agoraEngine!.setAudioMixingPosition(position.inMilliseconds);
      } catch (_) {}
    } else {
      audioPlayer.seek(position);
    }
  }

  void setVolume(double val) {
    volume.value = val.clamp(0.0, 1.0);
    if (_usingAgoraMixing && isAgoraEngineUsable(_agoraEngine)) {
      try {
        _agoraEngine!.adjustAudioMixingVolume((volume.value * 100).round());
      } catch (_) {}
    } else {
      audioPlayer.setVolume(volume.value);
    }
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "$twoDigitMinutes:$twoDigitSeconds";
  }
}

class RoomMusicBottomSheet extends StatelessWidget {
  const RoomMusicBottomSheet({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final controller = RoomMusicController.to;

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: const BoxDecoration(
        color: Color(0xFF181824),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Header handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header title & Upload button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.music_note_rounded, color: Colors.purpleAccent, size: 24),
                    SizedBox(width: 8),
                    Text(
                      "Room Music",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  onTap: () => controller.pickAndAddMusic(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8A2387), Color(0xFFE94057), Color(0xFFF27121)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE94057).withOpacity(0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_circle_outline, color: Colors.white, size: 16),
                        SizedBox(width: 6),
                        Text(
                          "Upload Music",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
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

          const Divider(color: Colors.white12, height: 1),

          // Playlist / Empty state
          Expanded(
            child: Obx(() {
              if (controller.playlist.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.library_music_rounded, color: Colors.white38, size: 48),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        "No music in the room yet",
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        "Tap 'Upload Music' to add and play songs in the room",
                        style: TextStyle(color: Colors.white54, fontSize: 12),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: () => controller.pickAndAddMusic(),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7B3AF5),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        icon: const Icon(Icons.cloud_upload_outlined, color: Colors.white),
                        label: const Text("Select From Device", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                itemCount: controller.playlist.length,
                itemBuilder: (context, index) {
                  final track = controller.playlist[index];
                  final isCurrent = controller.currentPlayingIndex.value == index;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: isCurrent ? const Color(0xFF7B3AF5).withOpacity(0.2) : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isCurrent ? const Color(0xFF7B3AF5) : Colors.white10,
                        width: isCurrent ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: isCurrent
                                ? const LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFFE94057)])
                                : const LinearGradient(colors: [Colors.white12, Colors.white10]),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Icon(
                              isCurrent && controller.isPlaying.value ? Icons.equalizer_rounded : Icons.music_note_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                track['name'] ?? 'Audio Track',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isCurrent ? Colors.purpleAccent : Colors.white,
                                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                track['size'] ?? '',
                                style: const TextStyle(color: Colors.white38, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isCurrent && controller.isPlaying.value ? Icons.pause_circle_filled : Icons.play_circle_fill,
                            color: isCurrent ? Colors.purpleAccent : Colors.white70,
                            size: 32,
                          ),
                          onPressed: () {
                            if (isCurrent) {
                              controller.togglePlayPause();
                            } else {
                              controller.playTrack(index);
                            }
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.white38, size: 20),
                          onPressed: () => controller.removeTrack(index),
                        ),
                      ],
                    ),
                  );
                },
              );
            }),
          ),

          // Bottom Active Player Bar
          Obx(() {
            if (controller.currentPlayingIndex.value == -1 || controller.playlist.isEmpty) {
              return const SizedBox.shrink();
            }

            final track = controller.playlist[controller.currentPlayingIndex.value];

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF101018),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.music_note, color: Colors.purpleAccent, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          track['name'] ?? 'Playing...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          controller.isLooping.value ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                          color: controller.isLooping.value ? Colors.purpleAccent : Colors.white38,
                          size: 20,
                        ),
                        onPressed: () => controller.toggleLoop(),
                      ),
                    ],
                  ),

                  // Progress Bar
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                      activeTrackColor: Colors.purpleAccent,
                      inactiveTrackColor: Colors.white12,
                      thumbColor: Colors.white,
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: controller.currentPosition.value.inSeconds.toDouble().clamp(
                            0.0,
                            (controller.totalDuration.value.inSeconds > 0
                                    ? controller.totalDuration.value.inSeconds
                                    : 1)
                                .toDouble(),
                          ),
                      max: (controller.totalDuration.value.inSeconds > 0
                              ? controller.totalDuration.value.inSeconds
                              : 1)
                          .toDouble(),
                      onChanged: (val) {
                        controller.seek(Duration(seconds: val.toInt()));
                      },
                    ),
                  ),

                  // Time indicators
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          controller.formatDuration(controller.currentPosition.value),
                          style: const TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                        Text(
                          controller.formatDuration(controller.totalDuration.value),
                          style: const TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ),
                  ),

                  // Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.skip_previous_rounded, color: Colors.white70, size: 28),
                        onPressed: () => controller.playPrevious(),
                      ),
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => controller.togglePlayPause(),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [Color(0xFF7B3AF5), Color(0xFFE94057)]),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            controller.isPlaying.value ? Icons.pause_rounded : Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 28),
                        onPressed: () => controller.playNext(),
                      ),
                      const SizedBox(width: 10),
                      IconButton(
                        icon: const Icon(Icons.stop_rounded, color: Colors.white38, size: 24),
                        onPressed: () => controller.stopMusic(),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
