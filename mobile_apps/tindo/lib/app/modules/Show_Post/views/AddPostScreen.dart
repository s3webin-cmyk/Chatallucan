import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chat_all_u_can/app/API_Services/create_post_services.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/UserPostController.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:video_player/video_player.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/VideoEditorScreen.dart';

import 'package:chat_all_u_can/app/modules/Show_Post/views/MusicSelectionSheet.dart';

class AddPostScreen extends StatefulWidget {
  final bool isVideo;
  const AddPostScreen({Key? key, this.isVideo = false}) : super(key: key);

  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
}

class _AddPostScreenState extends State<AddPostScreen> {
  File? selectedFile;
  final TextEditingController _descriptionController = TextEditingController();
  bool isCollection = false;
  bool isUploading = false;
  final UserPostController userPostController = Get.find<UserPostController>();
  final ShowPostController showPostController = Get.find<ShowPostController>();
  
  double? _trimStart;
  double? _trimEnd;
  String? _selectedMusicUrl;
  String? _selectedMusicTitle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pickContent();
    });
  }

  Future<void> _pickContent() async {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF1E293B),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Choose Source", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.indigoAccent),
              title: const Text("Camera", style: TextStyle(color: Colors.white)),
              onTap: () async {
                Get.back();
                await _pickMedia(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.pinkAccent),
              title: const Text("Gallery", style: TextStyle(color: Colors.white)),
              onTap: () async {
                Get.back();
                await _pickMedia(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _pickMedia(ImageSource source) async {
    final picker = ImagePicker();
    XFile? pickedFile;
    if (widget.isVideo) {
      pickedFile = await picker.pickVideo(source: source);
    } else {
      pickedFile = await picker.pickImage(source: source);
    }

    if (pickedFile != null) {
      if (widget.isVideo) {
        // Navigate to the Video Editor
        final dynamic result = await Get.to(() => VideoEditorScreen(videoFile: File(pickedFile!.path)));
        
        if (result != null && result is VideoEditorResult) {
            setState(() {
              selectedFile = result.videoFile;
              _trimStart = result.start;
              _trimEnd = result.end;
              _selectedMusicUrl = result.musicUrl;
            });
        }
      } else {
        setState(() {
          selectedFile = File(pickedFile!.path);
        });
      }
    } else if (selectedFile == null) {
      Get.back();
    }
  }

  Future<void> _handleUpload() async {
    if (selectedFile == null) return;

    setState(() => isUploading = true);
    
    try {
      final res = await CreatePostServices().createPostServices(
        _descriptionController.text,
        widget.isVideo ? null : selectedFile,
        widget.isVideo ? selectedFile : null,
        isCollection: isCollection,
        trimStart: _trimStart,
        trimEnd: _trimEnd,
        musicUrl: _selectedMusicUrl,
        songTitle: _selectedMusicTitle,
      );

      if (res != null && res.status == true) {
        userPostController.getPost();
        showPostController.getPost();
        Get.back();
        Get.snackbar(
          "Success", 
          "Post uploaded successfully!",
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withOpacity(0.8),
          colorText: Colors.white,
        );
      } else {
        Get.snackbar("Error", "Failed to upload post");
      }
    } catch (e) {
      Get.snackbar("Error", "Something went wrong: $e");
    } finally {
      setState(() => isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          widget.isVideo ? "Create Reel" : "New Feed",
          style: const TextStyle(fontFamily: 'abold', fontSize: 20),
        ),
        actions: [
          if (!isUploading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: ElevatedButton(
                onPressed: _handleUpload,
                style: ElevatedButton.styleFrom(
                  backgroundColor: ThemeColor.pink,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: const Text("Post", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Preview Area
                Container(
                  width: double.infinity,
                  height: 350,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: selectedFile != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: widget.isVideo
                              ? const Center(child: Icon(Icons.videocam, size: 80, color: Colors.blue))
                              : Image.file(selectedFile!, fit: BoxFit.cover),
                        )
                      : const Center(child: CircularProgressIndicator(color: ThemeColor.pink)),
                ),
                const SizedBox(height: 25),

                // Description Title
                const Text("Write a caption", style: TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold')),
                const SizedBox(height: 10),
                
                // Description Box
                TextField(
                  controller: _descriptionController,
                  maxLines: 4,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "What's on your mind?",
                    hintStyle: const TextStyle(color: Colors.white38),
                    fillColor: Colors.white.withOpacity(0.05),
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 25),

                // Music Selection Option
                GestureDetector(
                  onTap: () async {
                    final selected = await MusicSelectionSheet.show(context);
                    if (selected != null) {
                      setState(() {
                        _selectedMusicUrl = selected.audioUrl;
                        _selectedMusicTitle = selected.title;
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(15),
                      border: _selectedMusicUrl != null ? Border.all(color: ThemeColor.pink.withOpacity(0.5)) : null,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.music_note, color: ThemeColor.pink),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedMusicTitle != null && _selectedMusicTitle!.isNotEmpty
                                    ? _selectedMusicTitle!
                                    : "Add Background Music",
                                style: TextStyle(
                                  color: _selectedMusicTitle != null ? Colors.white : Colors.white70,
                                  fontSize: 15,
                                  fontWeight: _selectedMusicTitle != null ? FontWeight.bold : FontWeight.normal,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (_selectedMusicTitle != null)
                                const Text("Tap to change track", style: TextStyle(color: Colors.white38, fontSize: 11)),
                            ],
                          ),
                        ),
                        if (_selectedMusicUrl != null)
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white54, size: 18),
                            onPressed: () {
                              setState(() {
                                _selectedMusicUrl = null;
                                _selectedMusicTitle = null;
                              });
                            },
                          )
                        else
                          const Icon(Icons.chevron_right, color: Colors.white38),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // Options
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.collections_bookmark_outlined, color: Colors.indigoAccent),
                      const SizedBox(width: 15),
                      const Text("Add to Collection", style: TextStyle(color: Colors.white, fontSize: 15)),
                      const Spacer(),
                      Switch(
                        value: isCollection,
                        onChanged: (val) => setState(() => isCollection = val),
                        activeColor: ThemeColor.pink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isUploading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: ThemeColor.pink),
                    SizedBox(height: 20),
                    Text("Uploading your magic...", style: TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'amidum')),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
