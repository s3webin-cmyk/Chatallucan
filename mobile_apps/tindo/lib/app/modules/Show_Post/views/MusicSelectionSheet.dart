import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/music_services.dart';

class SelectedMusic {
  final String id;
  final String title;
  final String audioUrl;

  SelectedMusic({required this.id, required this.title, required this.audioUrl});
}

class MusicSelectionSheet extends StatefulWidget {
  const MusicSelectionSheet({Key? key}) : super(key: key);

  static Future<SelectedMusic?> show(BuildContext context) {
    return showModalBottomSheet<SelectedMusic>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const MusicSelectionSheet(),
    );
  }

  @override
  State<MusicSelectionSheet> createState() => _MusicSelectionSheetState();
}

class _MusicSelectionSheetState extends State<MusicSelectionSheet> {
  final MusicServices _musicServices = MusicServices();
  final AudioPlayer _audioPlayer = AudioPlayer();

  static final List<Map<String, dynamic>> _defaultMusicTracks = [
    {
      "_id": "default_track_1",
      "title": "Chill Vibes (Lofi Lounge)",
      "artist": "Chat All U Can Originals",
      "audioFile": "${Constant.BASE_URL}storage/music/chill_vibes.mp3",
      "duration": 180,
      "isDefault": true
    },
    {
      "_id": "default_track_2",
      "title": "Upbeat Pop Energy",
      "artist": "Chat All U Can Originals",
      "audioFile": "${Constant.BASE_URL}storage/music/upbeat_pop.mp3",
      "duration": 195,
      "isDefault": true
    },
    {
      "_id": "default_track_3",
      "title": "Midnight Lo-Fi Beats",
      "artist": "Chat All U Can Originals",
      "audioFile": "${Constant.BASE_URL}storage/music/lofi_beats.mp3",
      "duration": 170,
      "isDefault": true
    },
    {
      "_id": "default_track_4",
      "title": "Electronic Dance Pulse",
      "artist": "Chat All U Can Originals",
      "audioFile": "${Constant.BASE_URL}storage/music/electronic_dance.mp3",
      "duration": 210,
      "isDefault": true
    },
    {
      "_id": "default_track_5",
      "title": "Acoustic Sunrise Melody",
      "artist": "Chat All U Can Originals",
      "audioFile": "${Constant.BASE_URL}storage/music/acoustic_melody.mp3",
      "duration": 160,
      "isDefault": true
    }
  ];

  List<dynamic> _musicList = [];
  bool _isLoading = true;
  bool _isUploading = false;
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _fetchMusic();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _fetchMusic() async {
    setState(() => _isLoading = true);
    final list = await _musicServices.getMyMusic();
    if (mounted) {
      setState(() {
        if (list.isNotEmpty) {
          _musicList = list;
        } else {
          _musicList = List.from(_defaultMusicTracks);
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _togglePlay(String id, String url) async {
    try {
      if (_playingId == id) {
        await _audioPlayer.stop();
        if (mounted) setState(() => _playingId = null);
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.setUrl(url);
        await _audioPlayer.play();
        if (mounted) setState(() => _playingId = id);
      }
    } catch (e) {
      debugPrint("Audio preview error: $e");
    }
  }

  Future<void> _uploadMusic() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
      );
      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        String fileName = result.files.single.name;

        setState(() => _isUploading = true);
        bool success = await _musicServices.uploadMusic(file, fileName);
        if (mounted) {
          setState(() => _isUploading = false);
          if (success) {
            Get.snackbar("Success", "Music uploaded successfully",
                colorText: Colors.white, backgroundColor: Colors.green);
            await _fetchMusic();
          } else {
            Get.snackbar("Error", "Failed to upload music",
                colorText: Colors.white, backgroundColor: Colors.red);
          }
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isUploading = false);
      Get.snackbar("Error", "Failed to pick audio: $e",
          colorText: Colors.white, backgroundColor: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Color(0xFF14142B),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Title Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.music_note, color: ThemeColor.pink, size: 24),
                const SizedBox(width: 10),
                const Text(
                  "Select Music Track",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                if (_isUploading)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: ThemeColor.pink,
                    ),
                  )
                else
                  ElevatedButton.icon(
                    onPressed: _uploadMusic,
                    icon: const Icon(Icons.upload_file, size: 16, color: Colors.white),
                    label: const Text(
                      "Upload Audio",
                      style: TextStyle(fontSize: 12, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ThemeColor.pink,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(color: Colors.white12, thickness: 1),
          // Music List
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: ThemeColor.pink))
                : _musicList.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.music_off,
                                size: 50, color: Colors.white24),
                            const SizedBox(height: 12),
                            const Text(
                              "No music tracks found",
                              style: TextStyle(color: Colors.white54, fontSize: 15),
                            ),
                            const SizedBox(height: 15),
                            ElevatedButton.icon(
                              onPressed: _uploadMusic,
                              icon: const Icon(Icons.upload, color: Colors.white),
                              label: const Text("Upload from Device",
                                  style: TextStyle(color: Colors.white)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: ThemeColor.pink,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _musicList.length,
                        itemBuilder: (context, index) {
                          final item = _musicList[index];
                          final id = item["_id"]?.toString() ?? "";
                          final title = item["title"]?.toString() ?? "Audio track";
                          final audioUrl = item["audioFile"]?.toString() ?? "";
                          final isPlaying = _playingId == id;

                          return Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isPlaying
                                    ? ThemeColor.pink
                                    : Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: ListTile(
                              leading: IconButton(
                                icon: Icon(
                                  isPlaying
                                      ? Icons.stop_circle
                                      : Icons.play_circle_fill,
                                  color: ThemeColor.pink,
                                  size: 36,
                                ),
                                onPressed: () => _togglePlay(id, audioUrl),
                              ),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Row(
                                children: [
                                  Text(
                                    item["artist"]?.toString() ?? "Audio Track",
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (item["isDefault"] == true) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.pink.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: Colors.pink.withOpacity(0.5), width: 0.5),
                                      ),
                                      child: const Text("Default", style: TextStyle(color: Colors.pinkAccent, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: ElevatedButton(
                                onPressed: () async {
                                  await _audioPlayer.stop();
                                  Navigator.pop(
                                    context,
                                    SelectedMusic(
                                      id: id,
                                      title: title,
                                      audioUrl: audioUrl,
                                    ),
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: ThemeColor.pink,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: const Text(
                                  "Use",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12),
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
