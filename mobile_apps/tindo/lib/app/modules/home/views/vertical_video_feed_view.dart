import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:video_player/video_player.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'dart:developer';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:like_button/like_button.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/CommentScreen.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/modules/home/views/VerificationTick.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LuxuryGiftSheet.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/ReelCameraCreatorView.dart';
import 'package:just_audio/just_audio.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class VerticalVideoFeedView extends StatefulWidget {
  final int initialIndex;
  const VerticalVideoFeedView({Key? key, this.initialIndex = 0}) : super(key: key);

  @override
  State<VerticalVideoFeedView> createState() => _VerticalVideoFeedViewState();
}

class _VerticalVideoFeedViewState extends State<VerticalVideoFeedView> {
  final ShowPostController controller = Get.isRegistered<ShowPostController>()
      ? Get.find<ShowPostController>()
      : Get.put(ShowPostController(), permanent: true);
  late PageController _pageController;
  late PageController _horizontalController;
  int _horizontalIndex = 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    _horizontalController = PageController(initialPage: 1);
    if (controller.getAllPostModel == null) {
      controller.getPost();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _horizontalController.dispose();
    super.dispose();
  }

  void _openCamera() {
    _horizontalController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _closeCamera() {
    _horizontalController.animateToPage(
      1,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView(
        controller: _horizontalController,
        physics: const ClampingScrollPhysics(),
        onPageChanged: (page) {
          setState(() {
            _horizontalIndex = page;
          });
        },
        children: [
          // Page 0: Camera / Reel Creator (opens when swiping right from reels)
          ReelCameraCreatorView(
            onClose: _closeCamera,
          ),
          // Page 1: Vertical Reels Feed
          _buildReelsFeed(),
        ],
      ),
    );
  }

  Widget _buildReelsFeed() {
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity != null && details.primaryVelocity! > 250) {
          _openCamera();
        }
      },
      child: Stack(
        children: [
          Obx(() {
            if (controller.isLoding.value) {
              return Center(child: CircularProgressIndicator(color: ThemeColor.pink));
            }
            if (controller.videoOnlyData.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AppMediaImage(AppImages.nodataImage, height: 200, width: 200),
                    const SizedBox(height: 20),
                    const Text("No videos found", style: TextStyle(color: ThemeColor.white, fontSize: 18)),
                  ],
                ),
              );
            }
            return PageView.builder(
              scrollDirection: Axis.vertical,
              controller: _pageController,
              itemCount: controller.videoOnlyData.length,
              itemBuilder: (context, index) {
                return VideoFeedItem(
                  index: index, 
                  controller: controller,
                  isPaused: _horizontalIndex == 0,
                  onOpenCam: _openCamera,
                );
              },
            );
          }),
          // Top Navigation Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                      ),
                    ),
                    const Text(
                      "Reels",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        shadows: [
                          Shadow(offset: Offset(0, 1), blurRadius: 4, color: Colors.black87),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _openCamera,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.4),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_outlined, color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VideoFeedItem extends StatefulWidget {
  final int index;
  final ShowPostController controller;
  final bool isPaused;
  final VoidCallback? onOpenCam;
  const VideoFeedItem({
    Key? key,
    required this.index,
    required this.controller,
    this.isPaused = false,
    this.onOpenCam,
  }) : super(key: key);

  @override
  State<VideoFeedItem> createState() => _VideoFeedItemState();
}

class _VideoFeedItemState extends State<VideoFeedItem> {
  VideoPlayerController? _videoController;
  AudioPlayer? _audioPlayer;
  bool _initialized = false;
  bool _errorLoading = false;
  bool _isPlayingAudio = false;

  static const List<Shadow> videoShadows = [
    Shadow(offset: Offset(0, 1), blurRadius: 2.0, color: Colors.black54),
    Shadow(offset: Offset(0, 2), blurRadius: 4.0, color: Colors.black38),
  ];

  String _resolveUrl(String? url) {
    if (url == null || url.isEmpty || url == "null" || url == "undefined") return "";
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  String _resolveImageForReel(String? url) {
    return _resolveUrl(url);
  }

  void _triggerViewIncrement() {
    try {
      String postID = widget.controller.videoOnlyData[widget.index]["_id"].toString();
      if (postID.isNotEmpty && !postID.startsWith("fake")) {
        widget.controller.incrementViews(postID, widget.index);
      }
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    final post = widget.controller.videoOnlyData[widget.index];
    String rawVideo = (post["video"] ?? "").toString().trim();
    String rawAudio = (post["audio"] ?? post["musicUrl"] ?? "").toString().trim();
    if (rawVideo == "null" || rawVideo == "undefined") rawVideo = "";
    if (rawAudio == "null" || rawAudio == "undefined") rawAudio = "";

    bool isVideo = rawVideo.isNotEmpty;

    if (isVideo) {
      String finalUrl = _resolveUrl(rawVideo);
      _videoController = VideoPlayerController.network(finalUrl)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _initialized = true;
            });
            if (!widget.isPaused) {
              _videoController?.play();
              _videoController?.setLooping(true);
            }
            _triggerViewIncrement();
          }
        }).catchError((error) {
          log("Reel video player error: $error");
          if (mounted) {
            setState(() {
              _initialized = false;
              _errorLoading = true;
            });
          }
        });
    } else if (rawAudio.isNotEmpty) {
      String finalAudioUrl = _resolveUrl(rawAudio);
      _audioPlayer = AudioPlayer();
      _audioPlayer!.setUrl(finalAudioUrl).then((_) {
        if (mounted) {
          setState(() {
            _initialized = true;
            _isPlayingAudio = !widget.isPaused;
          });
          _audioPlayer!.setLoopMode(LoopMode.one);
          if (!widget.isPaused) {
            _audioPlayer!.play();
          }
          _triggerViewIncrement();
        }
      }).catchError((error) {
        log("Reel audio player error: $error");
        if (mounted) {
          setState(() {
            _initialized = false;
            _errorLoading = true;
          });
        }
      });
    } else {
      _triggerViewIncrement();
    }
  }

  @override
  void didUpdateWidget(covariant VideoFeedItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPaused != oldWidget.isPaused) {
      if (widget.isPaused) {
        _videoController?.pause();
        _audioPlayer?.pause();
        setState(() => _isPlayingAudio = false);
      } else {
        _videoController?.play();
        _audioPlayer?.play();
        setState(() => _isPlayingAudio = true);
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    _audioPlayer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var post = widget.controller.videoOnlyData[widget.index];
    final bool isVideo = post["video"] != null && 
        post["video"].toString().isNotEmpty && 
        post["video"] != "null" && 
        post["video"] != "undefined";
    final String songName = post["songTitle"] ?? "Original Sound - Chat All U Can Music";

    return Stack(
      children: [
        isVideo && _initialized && _videoController != null
            ? GestureDetector(
                onTap: () {
                  if (_videoController!.value.isPlaying) {
                    _videoController!.pause();
                  } else {
                    _videoController!.play();
                  }
                },
                onDoubleTap: () {
                  widget.controller.sendLike(widget.index, post["_id"]);
                },
                child: SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _videoController!.value.size.width,
                      height: _videoController!.value.size.height,
                      child: VideoPlayer(_videoController!),
                    ),
                  ),
                ),
              )
            : GestureDetector(
                onTap: () {
                  if (_audioPlayer != null) {
                    if (_isPlayingAudio) {
                      _audioPlayer!.pause();
                      setState(() => _isPlayingAudio = false);
                      Fluttertoast.showToast(msg: "Music Paused");
                    } else {
                      _audioPlayer!.play();
                      setState(() => _isPlayingAudio = true);
                      Fluttertoast.showToast(msg: "Music Playing");
                    }
                  } else if (_videoController != null && _initialized) {
                    if (_videoController!.value.isPlaying) {
                      _videoController!.pause();
                      Fluttertoast.showToast(msg: "Paused");
                    } else {
                      _videoController!.play();
                      Fluttertoast.showToast(msg: "Playing");
                    }
                  }
                },
                onDoubleTap: () {
                  widget.controller.sendLike(widget.index, post["_id"]);
                },
                child: SizedBox.expand(
                  child: CachedNetworkImage(
                    imageUrl: _resolveImageForReel(post["postImage"] ?? post["coverImage"]),
                    fit: BoxFit.contain,
                    placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
                    errorWidget: (context, url, error) => const Center(child: Icon(Icons.image_not_supported, color: Colors.white, size: 50)),
                  ),
                ),
              ),

        // Bottom Overlays (Caption, Music, etc.)
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 35, left: 15, right: 80),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "@${post["name"] ?? "user"}",
                        style: const TextStyle(
                          color: ThemeColor.white, 
                          fontSize: 18, 
                          fontWeight: FontWeight.bold,
                          shadows: videoShadows,
                        ),
                      ),
                      VerificationTick(totalViews: post["totalViews"] ?? 0, size: 18),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post["description"] ?? "No caption available",
                    style: const TextStyle(
                      color: ThemeColor.white, 
                      fontSize: 15,
                      shadows: videoShadows,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.music_note, color: ThemeColor.white, size: 18, shadows: videoShadows),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          songName,
                          style: const TextStyle(
                            color: ThemeColor.white, 
                            fontSize: 14,
                            shadows: videoShadows,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),

        // Right Side Actions
        Positioned(
          bottom: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 100, right: 15),
              child: Column(
                children: [
                  // User Avatar with Follow
                  Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                       GestureDetector(
                        onTap: () {
                          if (post["userId"].toString() == userID) {
                            Get.to(() => const UserProfileView());
                          } else {
                            Get.to(() => SecondUserProfileView(userID: post["userId"].toString()));
                          }
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                          child: CircleAvatar(
                            radius: 25,
                            backgroundImage: CachedNetworkImageProvider(() {
                              String profImg = post["profileImage"] ?? "";
                              if (profImg.isNotEmpty && !profImg.startsWith("http")) {
                                String baseUrl = Constant.BASE_URL;
                                if (baseUrl.endsWith("/") && profImg.startsWith("/")) {
                                  return baseUrl.substring(0, baseUrl.length - 1) + profImg;
                                } else if (!baseUrl.endsWith("/") && !profImg.startsWith("/")) {
                                  return "$baseUrl/$profImg";
                                } else {
                                  return baseUrl + profImg;
                                }
                              }
                              return profImg;
                            }()),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        child: GestureDetector(
                          onTap: () {
                            widget.controller.followUser(widget.index, post["userId"] ?? "");
                          },
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(color: ThemeColor.pink, shape: BoxShape.circle),
                            child: const Icon(Icons.add, color: ThemeColor.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  // Like Button
                  LikeButton(
                    isLiked: post["isLike"] ?? false,
                    size: 35,
                    circleColor: CircleColor(start: ThemeColor.pink, end: ThemeColor.pinklight),
                    bubblesColor: BubblesColor(
                      dotPrimaryColor: ThemeColor.pink,
                      dotSecondaryColor: ThemeColor.pinklight,
                    ),
                    onTap: (isLiked) async {
                      widget.controller.sendLike(widget.index, post["_id"]);
                      return !isLiked;
                    },
                    likeBuilder: (isLiked) {
                      return Icon(
                        isLiked ? Icons.favorite : Icons.favorite,
                        color: isLiked ? ThemeColor.pink : Colors.white,
                        size: 35,
                        shadows: videoShadows,
                      );
                    },
                  ),
                  const SizedBox(height: 5),
                  const Text("Like", style: TextStyle(color: ThemeColor.white, fontSize: 12, shadows: videoShadows)),
                  const SizedBox(height: 20),

                  // Comment Button
                  IconButton(
                    icon: const Icon(Icons.comment, color: ThemeColor.white, size: 35, shadows: videoShadows),
                    onPressed: () {
                      Get.to(() => CommentScreen(
                            postID: post["_id"].toString(),
                            index: widget.index,
                            postScreenType: 0,
                          ));
                    },
                  ),
                  const Text("Comments", style: TextStyle(color: ThemeColor.white, fontSize: 12, shadows: videoShadows)),
                  const SizedBox(height: 20),

                  // Gift Button
                  IconButton(
                    icon: const Icon(Icons.card_giftcard, color: ThemeColor.white, size: 35, shadows: videoShadows),
                    onPressed: () {
                      Get.bottomSheet(
                        LuxuryGiftSheet(
                          hostName: post["name"]?.toString() ?? "Creator",
                          hostImage: post["userImage"]?.toString() ?? "",
                          hostId: post["userId"]?.toString() ?? "",
                          seats: const [],
                          onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                            int totalCost = gift.diamondPrice * multiplier;
                            if (userDiamond.value >= totalCost) {
                              userDiamond.value -= totalCost;
                              getstorage.write("UserDiamond", userDiamond.value);
                              widget.controller.sendGift(
                                giftId: gift.id,
                                postId: post["_id"].toString(),
                                index: widget.index,
                                coin: totalCost,
                              );
                              Get.back();
                              Fluttertoast.showToast(msg: "Sent ${gift.name} (x$multiplier) to ${post['name']}! 💎");
                            } else {
                              Fluttertoast.showToast(msg: "Insufficient Diamonds", backgroundColor: ThemeColor.pink, textColor: Colors.white);
                            }
                          },
                        ),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                  ),
                  const Text("Gifts", style: TextStyle(color: ThemeColor.white, fontSize: 12, shadows: videoShadows)),
                  const SizedBox(height: 20),

                  // Rotating Music Icon Placeholder
                  const CircleAvatar(
                    radius: 15,
                    backgroundColor: ThemeColor.black54,
                    child: Icon(Icons.music_video, color: ThemeColor.white, size: 20),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _giftsheet(int index) {
    return StatefulBuilder(
      builder: (context, setState1) => Container(
        decoration: BoxDecoration(
          color: ThemeColor.grayinsta.withOpacity(0.8),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(20),
            topLeft: Radius.circular(20),
          ),
        ),
        height: Get.height / 1.3,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              const SizedBox(height: 3),
              Container(
                height: 6,
                width: 50,
                decoration: BoxDecoration(color: ThemeColor.pink, borderRadius: const BorderRadius.all(Radius.circular(10))),
              ),
              const SizedBox(height: 6),
              Container(
                height: 40,
                width: Get.width,
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(50)),
                child: Padding(
                  padding: const EdgeInsets.only(left: 20, right: 20),
                  child: Row(
                    children: [
                      SizedBox(height: 18, width: 18, child: AppMediaImage(AppImages.coinImages)),
                      const SizedBox(width: 5),
                      Obx(() => Text("${userCoins.value}",
                          style: TextStyle(color: ThemeColor.white, fontSize: 16.5, fontFamily: 'amidum'))),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          Get.back();
                          // Navigate to wallet if needed
                        },
                        child: Container(
                          height: 27,
                          width: 94,
                          decoration: BoxDecoration(
                              border: Border.all(color: ThemeColor.pink, width: 1), borderRadius: BorderRadius.circular(100)),
                          alignment: Alignment.center,
                          child: const Text("+ Get Stars",
                              style: TextStyle(fontFamily: 'amidum', color: ThemeColor.white, fontSize: 12.5)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: NotificationListener<OverscrollIndicatorNotification>(
                  onNotification: (notification) {
                    notification.disallowIndicator();
                    return false;
                  },
                  child: SingleChildScrollView(
                    child: Obx(() => (widget.controller.giftLoading.value)
                        ? Center(child: CircularProgressIndicator(color: ThemeColor.pink))
                        : _sticker()),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(
                  left: 20, 
                  right: 20, 
                  bottom: MediaQuery.of(context).padding.bottom + 20
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(color: ThemeColor.pink),
                      ),
                      child: Row(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Obx(() => DropdownButton<int>(
                                  value: widget.controller.dropdownvalue.value,
                                  icon: const Icon(Icons.keyboard_arrow_down, color: ThemeColor.white, size: 20),
                                  underline: const SizedBox(),
                                  dropdownColor: Colors.black,
                                  items: widget.controller.items.map((int items) {
                                    return DropdownMenuItem(
                                      value: items,
                                      child: Text("x$items", style: const TextStyle(color: ThemeColor.white, fontSize: 16)),
                                    );
                                  }).toList(),
                                  onChanged: (int? newValue) {
                                    widget.controller.dropdownvalue.value = newValue!;
                                  },
                                )),
                          ),
                          GestureDetector(
                            onTap: () {
                              var selectedGift = widget.controller.getGiftList[widget.controller.selectedGiftIndex.value];
                              int totalCost = selectedGift.coin!.toInt() * widget.controller.dropdownvalue.value;
                              if (userCoins.value >= totalCost) {
                                userCoins.value -= totalCost;
                                widget.controller.sendGift(
                                  giftId: selectedGift.id.toString(),
                                  postId: widget.controller.postData[index]["_id"].toString(),
                                  index: index,
                                  coin: totalCost,
                                );
                                widget.controller.setGift();
                                Get.back();
                                Fluttertoast.showToast(msg: "Gift sent!");
                              } else {
                                Fluttertoast.showToast(msg: "Insufficient Stars");
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: ThemeColor.pink,
                                borderRadius: BorderRadius.only(topRight: Radius.circular(100), bottomRight: Radius.circular(100)),
                              ),
                              alignment: Alignment.center,
                              child: const Text("Send", style: TextStyle(color: ThemeColor.white, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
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
  }

  Widget _sticker() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(10),
      itemCount: widget.controller.getGiftList.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, i) {
        return Obx(() {
          bool isSelected = widget.controller.selectedGiftIndex.value == i;
          return GestureDetector(
            onTap: () => widget.controller.selectedGiftIndex.value = i,
            child: Container(
              decoration: BoxDecoration(
                color: isSelected ? ThemeColor.pink.withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isSelected ? ThemeColor.pink : Colors.transparent),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.network(
                    "${Constant.BASE_URL}${widget.controller.getGiftList[i].image}",
                    height: 40,
                    width: 40,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppMediaImage(AppImages.coinImages, height: 10, width: 10),
                      const SizedBox(width: 2),
                      Text("${widget.controller.getGiftList[i].coin}",
                          style: const TextStyle(color: ThemeColor.white, fontSize: 10)),
                    ],
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }
}
