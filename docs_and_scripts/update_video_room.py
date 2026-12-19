import re

content = """import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:agora_rtc_engine/rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:alive_dream/app/data/Colors.dart';
import 'package:alive_dream/app/data/AppImages.dart';
import 'package:alive_dream/app/API_Services/app_url.dart';
import 'package:alive_dream/app/data/APP_variables/AppVariable.dart';
import 'package:alive_dream/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:alive_dream/app/modules/My_App/views/my_app_view.dart';
import 'package:alive_dream/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:alive_dream/app/modules/User_Profile/views/Refill_coin.dart';
import 'package:alive_dream/app/data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'dart:ui' as ui;
import 'TruthDareAudioScreen.dart';
import 'BlindDateListScreen.dart';
import 'GraphicalGameIcon.dart';

class VideoRoomScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final String liveHostId;
  final String liveRoomId;
  final ClientRole clientRole;
  final String mongoID;

  const VideoRoomScreen({
    Key? key,
    required this.token,
    required this.liveRoomId,
    required this.clientRole,
    required this.channelName,
    required this.liveHostId,
    required this.mongoID,
  }) : super(key: key);

  @override
  State<VideoRoomScreen> createState() => _VideoRoomScreenState();
}

class _VideoRoomScreenState extends State<VideoRoomScreen> {
  late RtcEngine _engine;
  late io.Socket liveSocket;
  final _users = <int>[];
  bool _isEngineInitialized = false;
  bool muted = false;
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());
  TextEditingController commentController = TextEditingController();

  VideoPlayerController? _videoPlayerController;
  bool _isVideoPaused = false;
  String _currentVideoUrl = "https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4";
  
  // 10 Seats arranged as 2 rows of 5 matching Image 3
  List seats = List.generate(10, (index) => {
    "userId": null, 
    "name": null, 
    "isMuted": false, 
    "isLocked": (index == 2 || index == 7), // Seats 3 and 8 are locked in Image 3
    "profileImage": null
  });

  final List<ReactionItem> _reactions = [];

  @override
  void initState() {
    super.initState();
    _initAgora();
    _initSocket();
    
    // Play default video
    _initVideoPlayer(_currentVideoUrl);
    
    // Add welcome message
    dummyCommentList.add(HostComment(
      message: "@john , welcome to the room! Don't hesitate to grab the mic and follow us!",
      user: "System",
      image: "https://cdn.pixabay.com/photo/2015/10/05/22/37/blank-profile-picture-973460_1280.png",
      userID: "system",
    ));
  }

  void _initVideoPlayer(String url, {bool isLocal = false}) {
    if (_videoPlayerController != null) {
      _videoPlayerController!.dispose();
    }
    _currentVideoUrl = url;
    
    if (isLocal) {
      _videoPlayerController = VideoPlayerController.file(File(url))
        ..initialize().then((_) {
          if (mounted) setState(() {});
          _videoPlayerController!.setLooping(true);
          _videoPlayerController!.play();
          _isVideoPaused = false;
        });
    } else {
      _videoPlayerController = VideoPlayerController.networkUrl(Uri.parse(url))
        ..initialize().then((_) {
          if (mounted) setState(() {});
          _videoPlayerController!.setLooping(true);
          _videoPlayerController!.play();
          _isVideoPaused = false;
        });
    }
  }

  void _changeVideoUrlDialog() {
    if (widget.clientRole != ClientRole.Broadcaster) return;
    final urlController = TextEditingController();
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF1E1B2E),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Play Internet Video",
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Enter a video URL (MP4, WebM, stream link) to play in the room:",
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: urlController,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: "https://example.com/video.mp4",
                hintStyle: const TextStyle(color: Colors.white38),
                filled: true,
                fillColor: Colors.white.withOpacity(0.08),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final url = urlController.text.trim();
                      if (url.isNotEmpty) {
                        _initVideoPlayer(url);
                        Get.back();
                        Fluttertoast.showToast(msg: "Playing internet video!");
                      }
                    },
                    icon: const Icon(Icons.play_arrow, color: Colors.white),
                    label: const Text("Play URL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6B48FF),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton.icon(
                  onPressed: () {
                    Get.back();
                    _pickVideo();
                  },
                  icon: const Icon(Icons.folder_open, color: Colors.white),
                  label: const Text("Local File", style: TextStyle(color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white24,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Text("Or choose popular video clips:", style: TextStyle(color: Colors.white54, fontSize: 11)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: const Text("Maa Song", style: TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: const Color(0xFF6B48FF).withOpacity(0.3),
                  onPressed: () {
                    _initVideoPlayer("https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4");
                    Get.back();
                  },
                ),
                ActionChip(
                  label: const Text("Live Concert", style: TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: const Color(0xFF6B48FF).withOpacity(0.3),
                  onPressed: () {
                    _initVideoPlayer("https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4");
                    Get.back();
                  },
                ),
                ActionChip(
                  label: const Text("Gaming", style: TextStyle(color: Colors.white, fontSize: 11)),
                  backgroundColor: const Color(0xFF6B48FF).withOpacity(0.3),
                  onPressed: () {
                    _initVideoPlayer("https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4");
                    Get.back();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickVideo() async {
    if (widget.clientRole != ClientRole.Broadcaster) return;
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.video,
    );
    if (result != null) {
      String? path = result.files.single.path;
      if (path != null) {
        _initVideoPlayer(path, isLocal: true);
      }
    }
  }

  Future<void> _initAgora() async {
    _engine = await RtcEngine.create(appId);
    await _engine.enableAudio();
    await _engine.setChannelProfile(ChannelProfile.LiveBroadcasting);
    await _engine.setClientRole(widget.clientRole);
    await _engine.joinChannel(widget.token, widget.channelName, null, 0);
    setState(() => _isEngineInitialized = true);
  }

  void _initSocket() {
    var obj = json.encode({
      "liveUserRoom": widget.liveHostId,
      "liveRoom": widget.liveRoomId,
    });
    liveSocket = io.io(Constant.BASE_URL, io.OptionBuilder().setTransports(['websocket']).setQuery({"obj": obj}).build());
    liveSocket.connect();
    
    liveSocket.on("seatUpdate", (data) {
      if (mounted) setState(() => seats = data);
    });

    liveSocket.on("comment", (data) {
      if (mounted && data["liveStreamingId"] == widget.liveRoomId) {
        setState(() {
          dummyCommentList.add(HostComment(
            message: data["message"],
            user: data["user"],
            image: data["image"],
            userID: data["userID"],
          ));
        });
      }
    });

    liveSocket.on("reaction", (data) {
      if (mounted && (data["liveRoom"] == widget.liveRoomId || data["liveStreamingId"] == widget.liveRoomId)) {
        setState(() {
          _reactions.add(ReactionItem(
            emoji: data["emoji"] ?? "❤️",
            onComplete: () {
              if (mounted) {
                setState(() {
                  _reactions.removeWhere((item) => item.key == null);
                });
              }
            },
          ));
        });
      }
    });
  }

  void _takeSeat(int index) {
    if (seats[index]["isLocked"] == true) {
      Fluttertoast.showToast(msg: "Seat ${index + 1} is locked by host");
      return;
    }
    if (seats[index]["userId"] != null) {
      Fluttertoast.showToast(msg: "Seat is already occupied");
      return;
    }
    setState(() {
      seats[index]["userId"] = userID;
      seats[index]["name"] = userName.isNotEmpty ? userName : "User";
      seats[index]["profileImage"] = userProfile.value;
    });
    liveSocket.emit("seatUpdate", seats);
    Fluttertoast.showToast(msg: "You took seat ${index + 1}");
  }

  void _leaveSeat(int index) {
    if (seats[index]["userId"] == userID || widget.clientRole == ClientRole.Broadcaster) {
      setState(() {
        seats[index]["userId"] = null;
        seats[index]["name"] = null;
        seats[index]["profileImage"] = null;
      });
      liveSocket.emit("seatUpdate", seats);
      Fluttertoast.showToast(msg: "Left seat ${index + 1}");
    }
  }

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _users.clear();
    _engine.leaveChannel();
    _engine.destroy();
    liveSocket.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _onExitPressed();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF140205),
        body: Stack(
          children: [
            // Background - Rich Theater Red Curtain Gradient matching Image 3
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF5A0208), // Rich Dark Crimson Top
                      Color(0xFF220104), // Dark Maroon Center
                      Color(0xFF0D0002), // Deep Velvet Bottom
                    ],
                  ),
                ),
              ),
            ),
            
            SafeArea(
              child: Column(
                children: [
                  // 1. Top Header matches Image 3
                  _buildTopHeader(),
                  
                  // 2. Video Player Area with play/pause and internet controls
                  _buildVideoArea(),
                    
                  // 3. Audio Seats (10 Cinema Armchairs arranged 2 rows of 5)
                  Expanded(
                    child: Stack(
                      children: [
                        // 10 Seats Grid
                        Padding(
                          padding: const EdgeInsets.only(left: 8, right: 60, top: 12),
                          child: GridView.builder(
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 6,
                              mainAxisSpacing: 8,
                            ),
                            itemCount: 10,
                            itemBuilder: (context, index) {
                              return _buildRedChairSeat(index);
                            },
                          ),
                        ),
                        
                        // Right Side Action Buttons matching Image 3 & 4
                        _buildRightSideOverlays(),
                      ],
                    ),
                  ),
                  
                  // 4. Notifications & Chat Section matching Image 3
                  _buildNotifications(),
                  
                  // 5. Bottom Bar matching Image 3 & 4
                  _buildBottomBar()
                ],
              ),
            ),

            // Floating reactions
            ..._reactions,
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              // Host Avatar + ID
              GestureDetector(
                onTap: () {},
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: CircleAvatar(
                        radius: 17,
                        backgroundColor: Colors.black45,
                        backgroundImage: userProfile.value.isNotEmpty
                            ? CachedNetworkImageProvider(
                                userProfile.value.contains("http") 
                                ? userProfile.value 
                                : Constant.resolveImage(userProfile.value)
                              )
                            : AssetImage(AppImages.profileImagePlaceHolder) as ImageProvider,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName.isNotEmpty ? userName : "Host",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                        Text(
                          "ID:${userID.isNotEmpty ? userID.substring(0, math.min(8, userID.length)) : '70420702'}",
                          style: const TextStyle(color: Colors.white70, fontSize: 9),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Winged Golden Treasure Center Banner matching Image 3
              Expanded(
                child: Container(
                  height: 38,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B25E2), Color(0xFF5B11A8), Color(0xFFD4AF37)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withOpacity(0.3),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "1. million !! ID:704207029",
                              style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              "Open treasure",
                              style: TextStyle(color: Colors.yellow.shade200, fontSize: 8, fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: Image.asset("Images/icon_chest_3d.jpg", fit: BoxFit.cover),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Power / Exit Button matching Image 3 (red/white)
              GestureDetector(
                onTap: _onExitPressed,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white38, width: 1),
                  ),
                  child: const Icon(Icons.power_settings_new, color: Colors.white, size: 20),
                ),
              ),
            ],
          ),

          const SizedBox(height: 6),

          // Sub-row: Star Score Badge + Follow the Room + Viewers
          Row(
            children: [
              // Star score pill badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.greenAccent, size: 12),
                    const SizedBox(width: 3),
                    Text(
                      "${userTotalViews.value > 0 ? userTotalViews.value : '833'}/5,250",
                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Purple "Follow the room" button matching Image 3
              GestureDetector(
                onTap: () {
                  Fluttertoast.showToast(msg: "You are following this room!");
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF821CED),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF821CED).withOpacity(0.4),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    "Follow the room",
                    style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const Spacer(),

              // Viewers avatar cluster matching Image 3
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundImage: NetworkImage("https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=100"),
                  ),
                  const SizedBox(width: 3),
                  CircleAvatar(
                    radius: 12,
                    backgroundImage: NetworkImage("https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=100"),
                  ),
                  const SizedBox(width: 3),
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: Colors.red.shade900.withOpacity(0.8),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text("4", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVideoArea() {
    return GestureDetector(
      onTap: () {
        if (_videoPlayerController != null) {
          setState(() {
            _isVideoPaused = !_isVideoPaused;
            _isVideoPaused ? _videoPlayerController!.pause() : _videoPlayerController!.play();
          });
        }
      },
      child: Container(
        width: double.infinity,
        height: 220,
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (_videoPlayerController != null && _videoPlayerController!.value.isInitialized)
              AspectRatio(
                aspectRatio: _videoPlayerController!.value.aspectRatio,
                child: VideoPlayer(_videoPlayerController!),
              )
            else
              const Center(child: CircularProgressIndicator(color: ThemeColor.pink)),
              
            // Paused Banner matching Image 3
            if (_isVideoPaused)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.play_circle_fill, color: Colors.white, size: 22),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 10,
                      backgroundImage: userProfile.value.isNotEmpty
                          ? CachedNetworkImageProvider(
                              userProfile.value.contains("http") 
                              ? userProfile.value 
                              : Constant.resolveImage(userProfile.value)
                            )
                          : AssetImage(AppImages.profileImagePlaceHolder) as ImageProvider,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "${userName.isNotEmpty ? userName : 'Host'} ... paused the video play",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ],
                ),
              ),
              
            // Video Source Switcher (Host only) - Paste URL or Pick from Internet
            if (widget.clientRole == ClientRole.Broadcaster)
              Positioned(
                top: 8,
                right: 8,
                child: GestureDetector(
                  onTap: _changeVideoUrlDialog,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B48FF).withOpacity(0.85),
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.4),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.video_library_rounded, color: Colors.white, size: 14),
                        SizedBox(width: 4),
                        Text("Change Video", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
              
            Positioned(
              bottom: 6,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text("HD VIDEO", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 9)),
              ),
            ),

            // Video progress bar line
            if (_videoPlayerController != null && _videoPlayerController!.value.isInitialized)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: VideoProgressIndicator(
                  _videoPlayerController!,
                  allowScrubbing: widget.clientRole == ClientRole.Broadcaster,
                  colors: const VideoProgressColors(
                    playedColor: Colors.redAccent,
                    bufferedColor: Colors.white38,
                    backgroundColor: Colors.black54,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRedChairSeat(int index) {
    var seat = seats[index];
    bool isLocked = seat["isLocked"] == true;
    bool isEmpty = seat["userId"] == null;
    
    return GestureDetector(
      onTap: () {
        if (isEmpty) {
          _takeSeat(index);
        } else {
          _leaveSeat(index);
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 3D Red Cinema Armchair matching Image 3
          Container(
            height: 54,
            width: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFEE2222), // Vibrant Red Top
                  Color(0xFF880008), // Deep Velvet Dark Red Bottom
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  spreadRadius: 1,
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
              border: Border.all(color: const Color(0xFFFF4444), width: 1),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Inner seat backrest cushion
                Container(
                  width: 32,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B0005),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isLocked 
                        ? const Icon(Icons.lock, color: Colors.white70, size: 18)
                        : (isEmpty
                            ? const Icon(Icons.mic, color: Colors.white70, size: 20)
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: CachedNetworkImage(
                                  imageUrl: seat["profileImage"] ?? "",
                                  fit: BoxFit.cover,
                                  width: 32,
                                  height: 38,
                                  errorWidget: (context, url, error) => const Icon(Icons.person, color: Colors.white),
                                ),
                              )),
                  ),
                ),
                // Decorative armrest wings
                Positioned(
                  left: 2,
                  top: 14,
                  bottom: 14,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5555),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 14,
                  bottom: 14,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5555),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          // Seat number with indicators ◂ 1 ▸
          Text(
            isEmpty ? "◂ ${index + 1} ▸" : (seat["name"] ?? ""),
            style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.bold),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildRightSideOverlays() {
    return Positioned(
      right: 8,
      top: 10,
      bottom: 10,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Blue Chat Bubble Button
          _actionCircle(
            icon: Icons.chat_bubble,
            color: const Color(0xFF1E88E5),
            onTap: () {
              // Open quick chat input
              commentController.clear();
            },
          ),
          const SizedBox(height: 10),
          
          // 3D Gift with 21s countdown timer matching Image 3
          GestureDetector(
            onTap: giftsheet,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withOpacity(0.4),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset("Images/icon_bond_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                Positioned(
                  bottom: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6B48FF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 0.8),
                    ),
                    child: const Text("21s", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          
          // Purple Armchair "Take Mic" circle matching Image 3
          GestureDetector(
            onTap: () {
              // Find first empty seat and take it
              int emptyIndex = seats.indexWhere((s) => s["userId"] == null && s["isLocked"] != true);
              if (emptyIndex != -1) {
                _takeSeat(emptyIndex);
              } else {
                Fluttertoast.showToast(msg: "All seats are occupied or locked");
              }
            },
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFF821CED),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.event_seat, color: Colors.white, size: 22),
                ),
                const SizedBox(height: 2),
                const Text("Take Mic", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Up chevron expand icon
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black45,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _actionCircle({required IconData icon, required Color color, required VoidCallback onTap, String? label}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 2)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          if (label != null) ...[
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
          ]
        ],
      ),
    );
  }

  Widget _buildNotifications() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Purple prompt card matching Image 3: "Follow the room to receive party news! [Follow]"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF821CED),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    "Follow the room to receive party news!",
                    style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    Fluttertoast.showToast(msg: "Following room notifications enabled!");
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "Follow",
                      style: TextStyle(color: Color(0xFF821CED), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Chat comment stream matching Image 3
          SizedBox(
            height: 65,
            child: ListView.builder(
              reverse: true,
              itemCount: dummyCommentList.length,
              itemBuilder: (context, index) {
                var comment = dummyCommentList[dummyCommentList.length - 1 - index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundImage: NetworkImage(comment.image ?? "https://i.pravatar.cc/100"),
                      ),
                      const SizedBox(width: 6),
                      // Level tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.blueAccent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("Lv.14", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          comment.message ?? "",
                          style: const TextStyle(color: Colors.white, fontSize: 10),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Speaker toggle
          _bottomCircleIcon(
            icon: muted ? Icons.volume_off : Icons.volume_up,
            onTap: () {
              setState(() {
                muted = !muted;
                _videoPlayerController?.setVolume(muted ? 0.0 : 1.0);
              });
              _engine.muteLocalAudioStream(muted);
            },
          ),
          
          // Emoji reaction
          _bottomCircleIcon(
            icon: Icons.emoji_emotions_outlined,
            onTap: _showEmojiPicker,
          ),
          
          // Chat bubble input
          _bottomCircleIcon(
            icon: Icons.chat_bubble_outline,
            onTap: () {
              Get.bottomSheet(
                Container(
                  padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                  color: Colors.black.withOpacity(0.9),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Material(
                            color: Colors.transparent,
                            child: TextField(
                              controller: commentController,
                              autofocus: true,
                              style: const TextStyle(color: Colors.white),
                              decoration: InputDecoration(
                                hintText: "Say something...",
                                hintStyle: const TextStyle(color: Colors.white54),
                                filled: true,
                                fillColor: Colors.white.withOpacity(0.1),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                                contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.send, color: ThemeColor.pink),
                          onPressed: () {
                            if (commentController.text.isNotEmpty) {
                              liveSocket.emit("comment", {
                                "liveStreamingId": widget.liveRoomId,
                                "message": commentController.text,
                                "user": userName,
                                "image": userProfile.value,
                                'userID': userID,
                              });
                              commentController.clear();
                              Get.back();
                            }
                          },
                        )
                      ],
                    ),
                  ),
                ),
                isScrollControlled: false,
                backgroundColor: Colors.transparent,
              );
            },
          ),

          // 3D Luxury Recharge Bonus Button matching Image 3 & 4
          GestureDetector(
            onTap: () {
              Get.to(() => const RefillCoin());
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.amber.withOpacity(0.35),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Image.asset("Images/icon_recharge_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 2),
                const Text("Recharge Bonus",
                    style: TextStyle(color: Colors.amber, fontSize: 8, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomCircleIcon({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withOpacity(0.55),
          border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: Icon(icon, color: Colors.white, size: 22)),
      ),
    );
  }

  void _onExitPressed() {
    if (widget.clientRole == ClientRole.Broadcaster) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF1E1B2E),
          title: const Text("Exit Live", style: TextStyle(color: Colors.white)),
          content: const Text("Are you sure you want to end this live session?", style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text("Cancel", style: TextStyle(color: Colors.white54))),
            TextButton(
              onPressed: () async {
                try {
                  await liveStreamingController.closeLive(widget.liveRoomId);
                } catch (e) {
                  debugPrint("Error closing live: $e");
                }
                globalRoomManager.closeRoom();
                // Return directly to homepage, eliminate "Live show ended" screen
                Get.offAll(() => const MyApp());
              },
              child: const Text("End Live", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } else {
      globalRoomManager.closeRoom();
      Get.offAll(() => const MyApp());
    }
  }

  void _showEmojiPicker() {
    final List<String> emojis = ["❤️", "🔥", "👏", "😂", "🚀", "👑", "🌹", "💎", "💯", "🎉", "🎈", "✨"];
    Get.bottomSheet(
      barrierColor: Colors.transparent,
      Container(
        height: 250,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(25), topRight: Radius.circular(25)),
        ),
        child: Column(
          children: [
            Container(height: 5, width: 40, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 20),
            const Text("Quick Emojis", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, mainAxisSpacing: 10, crossAxisSpacing: 10),
                itemCount: emojis.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      liveSocket.emit("reaction", {
                        "liveRoom": widget.liveRoomId,
                        "liveStreamingId": widget.liveRoomId,
                        "emoji": emojis[index],
                        'userID': userID,
                      });
                      Get.back();
                    },
                    child: Center(child: Text(emojis[index], style: const TextStyle(fontSize: 30))),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void giftsheet() {
    Get.bottomSheet(
      ClipRRect(
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            height: Get.height * 0.55,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.85),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: Colors.white38, borderRadius: BorderRadius.circular(2)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Send Gift",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      GestureDetector(
                        onTap: () {
                          Get.back();
                          Get.to(() => const RefillCoin());
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Colors.amber, Colors.orangeAccent]),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Row(
                            children: const [
                              Icon(Icons.monetization_on, color: Colors.white, size: 16),
                              SizedBox(width: 4),
                              Text("Recharge", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      "Gifts will be sent to the room host and guests!",
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

class ReactionItem extends StatefulWidget {
  final String emoji;
  final VoidCallback onComplete;

  const ReactionItem({Key? key, required this.emoji, required this.onComplete}) : super(key: key);

  @override
  State<ReactionItem> createState() => _ReactionItemState();
}

class _ReactionItemState extends State<ReactionItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;
  late Animation<double> _opacityAnimation;
  final double startX = 20 + (math.Random().nextDouble() * 40);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2500));

    _positionAnimation = Tween<double>(begin: 0, end: 500).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 60),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 30),
    ]).animate(_controller);

    _controller.forward().then((_) {
      widget.onComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Positioned(
          bottom: 100 + _positionAnimation.value,
          right: startX + (math.sin(_controller.value * math.pi * 4) * 30),
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Text(widget.emoji, style: const TextStyle(fontSize: 32)),
          ),
        );
      },
    );
  }
}
"""

with open("tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart", "w") as f:
    f.write(content)

print("VideoRoomScreen.dart updated successfully!")
