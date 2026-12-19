import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/API_Services/music_services.dart';

class MusicLibraryScreen extends StatefulWidget {
  const MusicLibraryScreen({Key? key}) : super(key: key);

  @override
  State<MusicLibraryScreen> createState() => _MusicLibraryScreenState();
}

class _MusicLibraryScreenState extends State<MusicLibraryScreen> {
  final MusicServices _musicServices = MusicServices();
  List<dynamic> _musicList = [];
  bool isLoading = true;
  bool isUploading = false;

  @override
  void initState() {
    super.initState();
    _fetchMusic();
  }

  Future<void> _fetchMusic() async {
    setState(() => isLoading = true);
    var list = await _musicServices.getMyMusic();
    setState(() {
      _musicList = list;
      isLoading = false;
    });
  }

  Future<void> _uploadMusic() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
    );
    if (result != null) {
      File file = File(result.files.single.path!);
      String fileName = result.files.single.name;
      
      setState(() => isUploading = true);
      bool success = await _musicServices.uploadMusic(file, fileName);
      if (success) {
        Get.snackbar("Success", "Music uploaded successfully", colorText: Colors.white, backgroundColor: Colors.green);
        _fetchMusic();
      } else {
        Get.snackbar("Error", "Failed to upload music", colorText: Colors.white, backgroundColor: Colors.red);
      }
      setState(() => isUploading = false);
    }
  }

  Future<void> _deleteMusic(String musicId) async {
    bool success = await _musicServices.deleteMusic(musicId);
    if (success) {
      Get.snackbar("Deleted", "Music removed from library", colorText: Colors.white, backgroundColor: Colors.green);
      _fetchMusic();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("My Music Library", style: TextStyle(fontFamily: 'abold')),
        actions: [
          if (isUploading)
            const Padding(padding: EdgeInsets.only(right: 15), child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: ThemeColor.pink, strokeWidth: 2))))
          else
            IconButton(icon: const Icon(Icons.cloud_upload_outlined, color: ThemeColor.pink), onPressed: _uploadMusic),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: ThemeColor.pink))
          : _musicList.isEmpty
              ? Center(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.music_note, size: 80, color: Colors.white24),
                    const SizedBox(height: 10),
                    const Text("No Music Found", style: TextStyle(color: Colors.white70, fontSize: 18)),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink),
                      onPressed: _uploadMusic, 
                      icon: const Icon(Icons.upload_file), 
                      label: const Text("Upload Music", style: TextStyle(color: Colors.white))
                    )
                  ],
                ))
              : ListView.builder(
                  padding: const EdgeInsets.all(15),
                  itemCount: _musicList.length,
                  itemBuilder: (context, index) {
                    var music = _musicList[index];
                    return Card(
                      color: const Color(0xFF1E293B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: const Icon(Icons.audiotrack, color: ThemeColor.pink),
                        title: Text(music["title"] ?? "Unknown", style: const TextStyle(color: Colors.white, fontFamily: 'abold'), maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: const Icon(Icons.delete_outline, color: Colors.redAccent), onPressed: () => _deleteMusic(music["_id"])),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink, padding: const EdgeInsets.symmetric(horizontal: 10)),
                              onPressed: () => Get.back(result: music["audioFile"]),
                              child: const Text("Use", style: TextStyle(color: Colors.white)),
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
