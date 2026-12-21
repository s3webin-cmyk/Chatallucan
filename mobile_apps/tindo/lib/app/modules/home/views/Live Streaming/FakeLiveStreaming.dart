import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/fake_giftsend_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/FakeData.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:video_player/video_player.dart';
import '../../../User_Profile/views/Refill_coin.dart';

import '../../../../data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class FakeLiveStreaming extends StatefulWidget {
  final String username;
  final String videourl;
  final String profileImage;
  final String userCoin;
  final String userId;
  const FakeLiveStreaming(
      {Key? key,
      required this.username,
      required this.videourl,
      required this.profileImage,
      required this.userCoin,
      required this.userId})
      : super(key: key);

  @override
  State<FakeLiveStreaming> createState() => _FakeLiveStreamingState();
}

class _FakeLiveStreamingState extends State<FakeLiveStreaming> {
  VideoPlayerController? _controller;
  final ScrollController scrollController1 = ScrollController();
  TextEditingController textEditingController = TextEditingController();
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());
  MyAppController myAppController = Get.put(MyAppController());
  final math.Random _random = math.Random();

  Timer? _commentTimer;
  Timer? _viewerTimer;
  int _viewerCount = 0;
  bool showGift = false;
  bool isLiked = false;
  String gift = "";
  String senderUserName = "";
  String giftCount = "";
  bool _isFirstFrameReceived = false;

  void addItems() {
    hostCommentList.shuffle();
    if (mounted) {
      setState(() {
        dummyCommentList1.add(hostCommentList.first);
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scrollController1.hasClients) {
          scrollController1.animateTo(
              scrollController1.position.maxScrollExtent,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut);
        }
      });
    }
  }

  void _startCommentTimer() {
    int delay = 2 + _random.nextInt(3);
    _commentTimer = Timer(Duration(seconds: delay), () {
      addItems();
      _startCommentTimer();
    });
  }

  void _startViewerTimer() {
    _viewerCount = 800 + _random.nextInt(1500);
    _viewerTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      if (!mounted) return;
      setState(() {
        int delta = _random.nextInt(41) - 20;
        _viewerCount = (_viewerCount + delta).clamp(100, 10000);
      });
    });
  }

  @override
  void initState() {
    super.initState();
    dummyCommentList1.clear();

    String finalUrl = widget.videourl;
    if (finalUrl.isNotEmpty) {
      if (!finalUrl.startsWith('http')) {
        finalUrl = "${Constant.BASE_URL}$finalUrl";
      }
      
      _controller = VideoPlayerController.network(finalUrl)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _controller?.play();
              _controller?.setLooping(true);
            });
            // Stabilization delay (1200ms) to ensure video buffer is fully ready
            Future.delayed(const Duration(milliseconds: 1200), () {
              if (mounted) {
                setState(() {
                  _isFirstFrameReceived = true;
                });
              }
            });
          }
        }).catchError((e) {
          log("Fake video initialization error: $e");
        });
    }

    _startCommentTimer();
    _startViewerTimer();
  }

  @override
  void dispose() {
    _commentTimer?.cancel();
    _viewerTimer?.cancel();
    _controller?.pause();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Get.offAll(const MyApp());
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            _controller != null && _controller!.value.isInitialized
                ? SizedBox.expand(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                         width: _controller!.value.size.width,
                         height: _controller!.value.size.height,
                         child: VideoPlayer(_controller!),
                      ),
                    ),
                  )
                : const SizedBox.shrink(),

            if (!_isFirstFrameReceived)
              Container(
                color: Colors.black,
                child: const Center(
                  child: CircularProgressIndicator(color: ThemeColor.pink),
                ),
              ),
            
            // ── TIKTOK STYLE OVERLAY LAYER ──
            Positioned.fill(
              child: SafeArea(
                child: Stack(
                  children: [
                    // 1. TOP HEADER (Stats) - Top Left
                    Positioned(
                      top: 10,
                      left: 15,
                      child: renderHeader(),
                    ),

                    // 2. EXIT BUTTON - Top Right
                    Positioned(
                      top: 10,
                      right: 15,
                      child: _exitButton(),
                    ),

                    // 3. ACTION COLUMN - Right Side
                    Positioned(
                      right: 10,
                      bottom: 120,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _hostAvatarWithFollow(),
                          const SizedBox(height: 20),
                          
                          _sideActionButton(
                            iconData: isLiked ? Icons.favorite : Icons.favorite_outline,
                            label: "Like",
                            iconColor: isLiked ? Colors.red : Colors.white,
                            onTap: () {
                              setState(() {
                                isLiked = !isLiked;
                                if (isLiked) {
                                  dummyCommentList1.add(HostComment1(
                                    message: "Liked ❤️",
                                    user: "You",
                                    image: userProfile.value,
                                  ));
                                }
                              });
                            },
                          ),
                          const SizedBox(height: 20),

                          _sideActionButton(
                            iconData: Icons.card_giftcard,
                            label: "Gift",
                            color: ThemeColor.pink,
                            onTap: () {
                               Get.bottomSheet(barrierColor: Colors.transparent, isScrollControlled: true, giftsheet());
                            },
                          ),
                          const SizedBox(height: 20),

                          _sideActionButton(
                            iconData: Icons.share, 
                            label: "Share", 
                            onTap: () {
                              Share.share("Check out this live on Chat All U Can! Download now: https://chatallucan.com");
                            }
                          ),
                        ],
                      ),
                    ),

                    // 4. LIVE CHAT OVERLAY - Bottom Left
                    Positioned(
                      left: 15,
                      bottom: 80,
                      width: Get.width * 0.7,
                      child: commentList(),
                    ),

                    // 5. INPUT FIELD - Bottom Bar
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: renderInputBar(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (showGift) renderGiftOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _exitButton() {
    return GestureDetector(
      onTap: () => Get.offAll(const MyApp()),
      child: Container(
        height: 36, width: 36,
        decoration: BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
        child: const Icon(Icons.close, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _hostAvatarWithFollow() {
    return GestureDetector(
      onTap: () => Get.to(() => SecondUserProfileView(userID: widget.userId)),
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(1.5),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 22, 
              backgroundImage: widget.profileImage.isNotEmpty
                  ? CachedNetworkImageProvider(() {
                      String profImg = widget.profileImage;
                      if (!profImg.startsWith("http")) {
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
                    }())
                  : null,
              child: widget.profileImage.isEmpty
                  ? const Icon(Icons.person, color: Colors.white70)
                  : null,
            ),
          ),
          Positioned(
            bottom: -8,
            child: Container(
              height: 18, width: 18,
              decoration: const BoxDecoration(color: ThemeColor.pink, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: Colors.white, size: 14),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideActionButton({IconData? iconData, String? iconAsset, required String label, required VoidCallback onTap, Color? color, Color? iconColor}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 48, width: 48,
            decoration: BoxDecoration(
              color: color ?? Colors.black26,
              shape: BoxShape.circle,
            ),
            padding: iconAsset != null ? const EdgeInsets.all(10) : EdgeInsets.zero,
            child: iconAsset != null 
              ? Image.asset(iconAsset, color: iconColor ?? Colors.white)
              : Icon(iconData, color: iconColor ?? Colors.white, size: 24),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
        ],
      ),
    );
  }

  Widget renderHeader() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(25),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "ID: ${widget.userId.substring(math.max(0, widget.userId.length - 6))}",
                style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Container(height: 12, width: 1, color: Colors.white24),
              const SizedBox(width: 8),
              const Icon(Icons.remove_red_eye_rounded, color: Colors.white, size: 12),
              const SizedBox(width: 4),
              Text(
                "$_viewerCount",
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget renderInputBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: TextField(
                    controller: textEditingController,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: const InputDecoration(
                      hintText: "Add comment...",
                      hintStyle: TextStyle(color: Colors.white70, fontSize: 14),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (val) {
                      if (val.trim().isNotEmpty) {
                        setState(() {
                          dummyCommentList1.add(HostComment1(
                            message: val.trim(),
                            user: "You",
                            image: userProfile.value,
                          ));
                        });
                        textEditingController.clear();
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () {
               if (textEditingController.text.trim().isNotEmpty) {
                  setState(() {
                    dummyCommentList1.add(HostComment1(
                      message: textEditingController.text.trim(),
                      user: "You",
                      image: userProfile.value,
                    ));
                  });
                  textEditingController.clear();
                }
            },
            child: const CircleAvatar(
              radius: 20,
              backgroundColor: ThemeColor.pink,
              child: Icon(Icons.send, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget commentList() {
    return ShaderMask(
      shaderCallback: (ui.Rect bounds) {
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black],
          stops: [0.0, 0.2],
        ).createShader(bounds);
      },
      blendMode: BlendMode.dstIn,
      child: SizedBox(
        height: 220,
        child: ListView.builder(
          controller: scrollController1,
          reverse: false, // Changed to false for consistency with addItems animation
          padding: const EdgeInsets.only(top: 40),
          itemCount: dummyCommentList1.length,
          itemBuilder: (context, index) {
            var comment = dummyCommentList1[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: ThemeColor.white10),
                        ),
                        child: RichText(
                          text: TextSpan(children: [
                            TextSpan(
                                text: "${comment.user}: ",
                                style: const TextStyle(
                                    color: ThemeColor.pink,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13)),
                            TextSpan(
                                text: comment.message,
                                style: const TextStyle(color: ThemeColor.white, fontSize: 13)),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget renderGiftOverlay() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 500),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: Colors.pinkAccent.withOpacity(0.35 * value), blurRadius: 40 * value, spreadRadius: 10 * value),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CachedNetworkImage(imageUrl: gift, height: 160, placeholder: (c, u) => const SizedBox()),
                    const SizedBox(height: 10),
                    Text(
                      "x$giftCount",
                      style: const TextStyle(
                          color: ThemeColor.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          shadows: [Shadow(color: Colors.pink, blurRadius: 10)]),
                    ),
                    Text(
                      senderUserName,
                      style: const TextStyle(
                          color: ThemeColor.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(color: ThemeColor.black87, blurRadius: 5)]),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget giftsheet() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: Get.height * 0.55,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
            border: Border.all(color: ThemeColor.white10),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(height: 5, width: 45, decoration: BoxDecoration(color: ThemeColor.white24, borderRadius: BorderRadius.circular(5))),
              Container(
                height: 40,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Obx(() => Row(
                          children: [
                            AppMediaImage(AppImages.coinImages, height: 22),
                            const SizedBox(width: 8),
                            Text(
                              "${userCoins.value} Coins",
                              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                          ],
                        )),
                    const Spacer(),
                    GestureDetector(
                      onTap: () {
                        Get.to(() => const RefillCoin());
                      },
                      child: Container(
                        height: 28,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                            border: Border.all(color: ThemeColor.pink, width: 1.2),
                            borderRadius: BorderRadius.circular(100)),
                        alignment: Alignment.center,
                        child: const Text(
                          "+ Recharge",
                          style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Divider(color: ThemeColor.white10, thickness: 1),
              ),
              Expanded(
                child: Obx(() => GridView.builder(
                      padding: const EdgeInsets.all(20),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: liveStreamingController.getGiftList.length,
                      itemBuilder: (context, index) {
                        var giftItem = liveStreamingController.getGiftList[index];
                        return GestureDetector(
                          onTap: () {
                            if (userCoins.value >= giftItem.coin!) {
                              // Perform fake gift send
                              userCoins.value -= giftItem.coin!.toInt();
                              getstorage.write("UserCoins", userCoins.value);
                              
                              setState(() {
                                gift = Constant.resolveImage(giftItem.image);
                                senderUserName = "You";
                                giftCount = "1";
                                showGift = true;
                              });

                              Get.back();
                              Timer(const Duration(seconds: 4), () {
                                if (mounted) setState(() => showGift = false);
                              });
                              
                              FakeGiftSend().fakeGiftSend(
                                giftId: giftItem.id!,
                                receiverId: widget.userId
                              );
                              Fluttertoast.showToast(msg: "Gift sent Successfully!");
                            } else {
                              Fluttertoast.showToast(msg: "Insufficient coins");
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: ThemeColor.white10),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CachedNetworkImage(imageUrl: Constant.resolveImage(giftItem.image), height: 50),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppMediaImage(AppImages.coinImages, height: 12),
                                    const SizedBox(width: 4),
                                    Text("${giftItem.coin}", style: const TextStyle(color: Colors.white, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    )),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
