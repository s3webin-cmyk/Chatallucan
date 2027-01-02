import "package:http/http.dart" as http;
import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'dart:ui' as ui;
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../../data/Model/CenterTab_Model/HostComment_Model.dart';
import '../../../My_App/controllers/my_app_controller.dart';
import '../../../My_App/views/UserliveProfileDailog.dart';
import '../../../User_Profile/views/second_user_profile.dart';
import '../../controllers/LiveStreaming_controller.dart';
import '../VerificationTick.dart';
import 'package:chat_all_u_can/app/routes/app_pages.dart';
import '../../../pkBattle/views/pk_battle_overlay.dart';
import '../../../pkBattle/controllers/pk_battle_controller.dart';
import 'AudioStreamingScreen.dart';
import 'GiftAnimationOverlay.dart';
import 'package:lottie/lottie.dart';
import '../../../User_Profile/views/LevelBadge.dart';
import '../../../User_Profile/views/SVIP_Pendant_Widget.dart';
import '../../../User_Profile/views/Refill_coin.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class LiveStreamingScreen extends StatefulWidget {
  final String token;
  final String liveUserId;
  final String channelName;
  final ClientRoleType clientRole;
  final String liveStreamingId;
  final String liveUserName;
  final String liveUserImage;
  final String mongoId;
  final String userCoin;
  final String followStatus;
  final bool isMultiLive;
  final bool isAudioLive;

  const LiveStreamingScreen(
      {super.key,
      required this.token,
      required this.channelName,
      required this.liveUserId,
      required this.clientRole,
      required this.liveStreamingId,
      required this.liveUserName,
      required this.liveUserImage,
      required this.mongoId,
      required this.userCoin,
      required this.followStatus,
      required this.isMultiLive,
      this.isAudioLive = false});

  @override
  State<LiveStreamingScreen> createState() => _LiveStreamingScreenState();
}

class _LiveStreamingScreenState extends State<LiveStreamingScreen>
    with SingleTickerProviderStateMixin {
  ///----------- For Gift --------------
  String gift = "";
  String senderUserName = "";
  String giftCount = "";
  bool showGift = false;
  Widget? _activeGiftAnimation;
  int _pendingGiftCoinDeduction = 0;
  RxString liveUserCoin = "".obs;
  bool _isLiked = false; // New: track like state
  bool _leaveSent = false;

  Future<void> _exitLiveRoom() async {
    if (_leaveSent) return;
    _leaveSent = true;
    try {
      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
        await liveStreamingController.closeLive(widget.liveStreamingId);
      } else {
        final s = _mySocket;
        if (s != null) {
          final mySeatIdx = seats.indexWhere((st) => st is Map && st['userId']?.toString() == userID);
          if (mySeatIdx != -1) {
            s.emit("leaveSeat", {
              "mongoId": widget.mongoId,
              "liveStreamingId": widget.liveStreamingId,
              "userId": userID,
              "seatIndex": mySeatIdx,
            });
          }
          s.emit("lessView", {
            "userId": userID,
            "name": userName,
            "profileImage": userProfile.value,
            "liveStreamingId": widget.liveStreamingId,
            "mongoId": widget.mongoId,
          });
        }
      }
    } catch (_) {}
    if (mounted) {
      Get.back();
    }
  }

  ///---------------------------------------------
  late PersistentBottomSheetController bottomSheetController;
  final _users = <int>[];
  List seats = [
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
    {
      "userId": null,
      "agoraUID": null,
      "name": null,
      "profileImage": null,
      "isMuted": false,
      "isVideoMuted": false
    },
  ];
  int view = 0;
  final infoString = <String>[];
  late RtcEngine _engine;
  bool _hasCreatedEngine = false;
  io.Socket? _mySocket;

  RtcEngine? get _usableEngine =>
      (_hasCreatedEngine && isAgoraEngineUsable(_engine)) ? _engine : null;
  bool isUserJoin = false;
  bool _isFirstFrameReceived = false;
  Timer? _connectionTimeoutTimer;
  Timer? _fallbackTimer;
  final ScrollController scrollController1 = ScrollController();
  MyAppController myAppController = Get.put(MyAppController());
  LiveStreamingController liveStreamingController =
      Get.put(LiveStreamingController());
  BranchIOController branchIOController = Get.put(BranchIOController());
  TextEditingController textEditingController = TextEditingController();
  bool _isBeautyEnabled = false;
  final List<Widget> _reactions = [];

  // --- Reward for 1-hour streaming ---
  Timer? _rewardTimer;
  bool _canClaimReward = false;
  bool _rewardClaimed = false;
  int _secondsStreaming = 0;
  bool _isEngineInitialized = false;
  bool muted = false;

  // --- Private Stream Restriction ---
  bool _isAccessGranted = false;
  bool _isJoinRequestSent = false;

  void _showReaction(String emoji) {
    if (!mounted) return;
    setState(() {
      _reactions.insert(0, ReactionItem(emoji: emoji, key: UniqueKey()));
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted)
        setState(() {
          _reactions.removeLast();
        });
    });
  }

  void connect() {
    var obj = json.encode({
      "liveUserRoom": widget.liveUserId,
      "liveRoom": widget.liveStreamingId,
      "showUserRoom": userID,
    }.map((key, value) => MapEntry(key, value.toString())));

    try {
      _mySocket?.clearListeners();
      _mySocket?.disconnect();
      _mySocket?.dispose();
    } catch (_) {}

    final authToken = (getstorage.read("authToken") ?? "").toString().trim();
    final socketBuilder = io.OptionBuilder()
        .setTransports(['websocket'])
        .enableForceNew()
        .setQuery({"obj": obj});
    if (authToken.isNotEmpty) {
      socketBuilder
          .setAuth({'token': authToken})
          .setExtraHeaders({'Authorization': 'Bearer $authToken'});
    }
    final s = io.io(Constant.BASE_URL, socketBuilder.build());
    _mySocket = s;
    liveStreamingSocket = s;

    for (final ev in [
      "receivePKChallenge",
      "pkChallengeAccepted",
      "pkChallengeDeclined",
      "view",
      "comment",
      "reaction",
      "gift",
      "liveGift",
      "giftRejected",
      "seatUpdate",
      "acceptSeat",
      "inviteSeat",
      "requestSeat",
      "declineSeat",
      "updateSeatVideo",
    ]) {
      s.off(ev);
    }

    s.on("giftRejected", (data) {
      if (!mounted) return;
      if (data is Map) {
        if (data["coin"] != null) {
          userCoins.value = num.tryParse(data["coin"].toString())?.toInt() ?? userCoins.value;
          getstorage.write("UserCoins", userCoins.value);
        } else if (_pendingGiftCoinDeduction > 0) {
          userCoins.value += _pendingGiftCoinDeduction;
          getstorage.write("UserCoins", userCoins.value);
        }
        _pendingGiftCoinDeduction = 0;
        if (data["diamond"] != null) {
          userDiamond.value = num.tryParse(data["diamond"].toString())?.toInt() ?? userDiamond.value;
          getstorage.write("UserDiamond", userDiamond.value);
        }
        if (data["vipCoinBalance"] != null) {
          userVipCoins.value = num.tryParse(data["vipCoinBalance"].toString())?.toInt() ?? userVipCoins.value;
        }
        if (data["starBalance"] != null) {
          userVipStars.value = num.tryParse(data["starBalance"].toString())?.toInt() ?? userVipStars.value;
        }
        Fluttertoast.showToast(
          msg: (data["message"] ?? "Gift could not be sent").toString(),
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      } else if (_pendingGiftCoinDeduction > 0) {
        userCoins.value += _pendingGiftCoinDeduction;
        getstorage.write("UserCoins", userCoins.value);
        _pendingGiftCoinDeduction = 0;
      }
    });

    s.onConnect((data1) {
      s.emit("addView", {
        "userId": userID,
        "name": userName,
        "profileImage": userProfile.value,
        "liveStreamingId": widget.liveStreamingId,
        "mongoId": widget.mongoId,
        "level": userLevel.value,
      });
      s.emit("comment", {
        "liveStreamingId": widget.liveStreamingId,
        "message": "$userName joined",
        "user": userName,
        "image": userProfile.value,
      });
    });

    s.on("receivePKChallenge", (data) {
      if (data is Map && data['hostBId'] == widget.mongoId) {
        Get.defaultDialog(
          title: "PK Challenge",
          middleText: "You have a PK challenge request!",
          confirm: ElevatedButton(
            onPressed: () {
              s.emit("acceptPKChallenge", data);
              Get.back();
            },
            style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink),
            child: const Text("Accept"),
          ),
          cancel: TextButton(
            onPressed: () {
              s.emit("declinePKChallenge", data);
              Get.back();
            },
            child:
                const Text("Decline", style: TextStyle(color: Colors.white)),
          ),
          backgroundColor: const Color(0xFF13132B),
          titleStyle: const TextStyle(color: Colors.white),
          middleTextStyle: const TextStyle(color: Colors.white70),
        );
      }
    });

    s.on("pkChallengeAccepted", (data) {
      Get.snackbar("PK Battle", "Challenge Accepted! Battle is starting.",
          backgroundColor: ThemeColor.pink, colorText: Colors.white);
    });

    s.on("pkChallengeDeclined", (data) {
      if (data is Map && data['hostAId'] == widget.mongoId) {
        Get.snackbar("PK Battle", "Challenge was declined.",
            backgroundColor: Colors.red, colorText: Colors.white);
      }
    });

    s.on("view", (data) {
      if (mounted && data is List) {
        // SORT BY LEVEL/SVIP (Highest first)
        data.sort((a, b) {
          int lvlA = int.tryParse((a is Map ? (a["level"] ?? 0) : 0).toString()) ?? 0;
          int lvlB = int.tryParse((b is Map ? (b["level"] ?? 0) : 0).toString()) ?? 0;
          return lvlB.compareTo(lvlA);
        });

        setState(() {
          log("Total view count user :: ${data.length}");
          view = data.length;
        });
        liveStreamingController.viewerList.assignAll(data);

        // ENTRANCE EFFECT for SVIP3+ (Level 71+)
        if (data.isNotEmpty && data.last is Map) {
          final lastJoined = data.last as Map;
          int level = int.tryParse((lastJoined["level"] ?? 0).toString()) ?? 0;
          if (level >= 71 && lastJoined["userId"]?.toString() != userID) {
            _showEntranceEffect((lastJoined["name"] ?? "User").toString(), level);
          }
        }
      }
    });

    s.on("comment", (data) {
      if (mounted && data is Map) {
        setState(() {
          dummyCommentList.add(HostComment(
            message: (data["message"] ?? "").toString(),
            user: (data["user"] ?? "User").toString(),
            image: (data["image"] ?? "").toString(),
            userID: (data["userID"] ?? "").toString(),
            totalViews: int.tryParse((data["totalViews"] ?? 0).toString()) ?? 0,
            level: data["level"] ?? 0,
          ));
        });
      }
    });

    s.on("reaction", (data) {
      if (mounted && data is Map) {
        _showReaction((data["emoji"] ?? "❤️").toString());
      }
    });

    void handleIncomingGift(dynamic data) {
      if (!mounted) return;
      if (data is List && data.isNotEmpty && data[0] == null) {
        if (_pendingGiftCoinDeduction > 0) {
          userCoins.value += _pendingGiftCoinDeduction;
          getstorage.write("UserCoins", userCoins.value);
          _pendingGiftCoinDeduction = 0;
        }
        final errMsg = (data.length > 1 ? data[1] : "Gift could not be sent").toString();
        Fluttertoast.showToast(msg: errMsg, backgroundColor: Colors.redAccent, textColor: Colors.white);
        return;
      }
      Map<String, dynamic> giftPayload = {};
      Map<String, dynamic> senderPayload = {};
      Map<String, dynamic> receiverPayload = {};
      if (data is List && data.isNotEmpty) {
        if (data[0] is Map) giftPayload = Map<String, dynamic>.from(data[0] as Map);
        if (data.length > 1 && data[1] is Map) senderPayload = Map<String, dynamic>.from(data[1] as Map);
        if (data.length > 2 && data[2] is Map) receiverPayload = Map<String, dynamic>.from(data[2] as Map);
      } else if (data is Map) {
        giftPayload = Map<String, dynamic>.from(data);
      }
      if (giftPayload.isEmpty && senderPayload.isEmpty) return;

      final giftObj = giftPayload["gift"] is Map ? giftPayload["gift"] as Map : const {};
      final int parsedCount = int.tryParse((giftPayload["count"] ?? 1).toString()) ?? 1;
      final int parsedCoin = int.tryParse((giftPayload["coin"] ?? 0).toString()) ?? 0;
      final String img = (giftObj["image"] ?? giftPayload["giftImage"] ?? "").toString();
      final String sId = (giftPayload["senderUserId"] ?? senderPayload["_id"] ?? "").toString();
      final String sName = (giftPayload["senderUserName"] ?? senderPayload["name"] ?? "User").toString();
      final String sImage = (giftPayload["senderUserImage"] ?? senderPayload["profileImage"] ?? "").toString();
      final String rName = (giftPayload["receiverUserName"] ?? receiverPayload["name"] ?? widget.liveUserName).toString();
      final String gName = (giftObj["name"] ?? "Gift").toString();
      final String gAnim = (giftObj["animation"] ?? "").toString();
      final String gAnimType = (giftObj["animationType"] ?? "none").toString();
      final String gAnimStyle = (giftObj["animationStyle"] ?? "pulse_aura").toString();

      if (sId == userID) {
        _pendingGiftCoinDeduction = 0;
      }

      setState(() {
        liveUserCoin.value = (receiverPayload["coin"] ?? liveUserCoin.value).toString();
        gift = img.isNotEmpty ? Constant.resolveImage(img) : "";
        senderUserName = sName;
        giftCount = parsedCount.toString();

        _activeGiftAnimation = GiftAnimationOverlay(
          senderName: sName,
          senderImage: sImage,
          recipientName: rName,
          giftName: gName,
          giftImage: img,
          animationUrl: gAnim,
          animationType: gAnimType,
          animationStyle: gAnimStyle,
          isAsset: img.startsWith("Images/") || img.startsWith("assets/"),
          multiplier: parsedCount,
          onDismiss: () {
            if (mounted) setState(() => _activeGiftAnimation = null);
          },
        );

        // New: Add to chat list
        final int totalDiamonds = parsedCount * parsedCoin;
        dummyCommentList.add(HostComment(
          message:
              "Sent $giftCount gift - $totalDiamonds coins received 💎",
          user: senderUserName,
          image: img,
          userID: sId,
          totalViews: 0,
        ));
      });
    }

    s.on("gift", handleIncomingGift);
    s.on("liveGift", handleIncomingGift);

    s.on("seatUpdate", (data) {
      if (mounted && data is List) {
        setState(() {
          seats = data;
        });
      }
    });

    s.on("acceptSeat", (data) async {
      if (data is Map && data['userId']?.toString() == userID) {
        log("[Socket] Access granted / call accepted!");
        Fluttertoast.showToast(msg: "Call accepted! Connecting to stage...", backgroundColor: ThemeColor.pink);
        if (mounted) {
          setState(() {
            _isAccessGranted = true;
          });
        }
        if (!_isEngineInitialized || _usableEngine == null) {
          await initialize();
        }
        final eng = _usableEngine;
        if (eng != null) {
          await eng.enableAudio();
          await eng.enableVideo();
          await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
          await enableAgoraSpeakerphone(eng);
          await eng.startPreview();
          await eng.muteLocalAudioStream(false);
          await eng.muteLocalVideoStream(false);
          await eng.joinChannel(
              token: widget.token == "null" ? "" : widget.token,
              channelId: widget.channelName,
              uid: 0,
              options: const ChannelMediaOptions());
        }

        int seatIdx = int.tryParse((data['seatIndex'] ?? 1).toString()) ?? 1;
        s.emit("joinSeat", {
          "mongoId": widget.mongoId,
          "liveRoom": widget.liveStreamingId,
          "liveStreamingId": widget.liveStreamingId,
          "userId": userID,
          "agoraUID": 0,
          "name": userName,
          "profileImage": userProfile.value,
          "seatIndex": seatIdx,
        });
      }
    });

    s.on("inviteSeat", (data) {
      if (data is Map && data['userId']?.toString() == userID) {
        Get.defaultDialog(
          title: "Stage Invitation",
          content:
              Text("Host ${data['name']} has invited you to join the stage!"),
          backgroundColor: const Color(0xFF16162A),
          titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          middleTextStyle: const TextStyle(color: Colors.white70),
          textConfirm: "Accept",
          textCancel: "Decline",
          confirmTextColor: Colors.white,
          cancelTextColor: Colors.white70,
          buttonColor: ThemeColor.pink,
          onConfirm: () async {
            int emptyIndex =
                seats.indexWhere((element) => element['userId'] == null);
            if (emptyIndex != -1) {
              log("[Socket] Accepted invitation to stage!");
              if (mounted) {
                setState(() {
                  _isAccessGranted = true;
                });
              }
              if (!_isEngineInitialized || _usableEngine == null) {
                await initialize();
              }
              final eng = _usableEngine;
              if (eng != null) {
                await eng.enableAudio();
                await eng.enableVideo();
                await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
                await enableAgoraSpeakerphone(eng);
                await eng.startPreview();
                await eng.muteLocalAudioStream(false);
                await eng.muteLocalVideoStream(false);
                await eng.joinChannel(
                    token: widget.token == "null" ? "" : widget.token,
                    channelId: widget.channelName,
                    uid: 0,
                    options: const ChannelMediaOptions());
              }

              s.emit("joinSeat", {
                "mongoId": widget.mongoId,
                "liveRoom": widget.liveStreamingId,
                "liveStreamingId": widget.liveStreamingId,
                "userId": userID,
                "agoraUID": 0,
                "name": userName,
                "profileImage": userProfile.value,
                "seatIndex": emptyIndex,
              });
            } else {
              Fluttertoast.showToast(msg: "No empty seats available");
            }
            Get.back();
          },
          onCancel: () {
            s.emit("declineSeat", {
              "userId": userID,
              "liveRoom": widget.liveStreamingId,
              "liveStreamingId": widget.liveStreamingId,
            });
            Get.back();
          },
        );
      }
    });

    s.on("requestSeat", (data) {
      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && data is Map) {
        Get.defaultDialog(
          title: "Call Request",
          content: Text("${data['name'] ?? 'A viewer'} wants to join the video chat"),
          backgroundColor: const Color(0xFF16162A),
          titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          middleTextStyle: const TextStyle(color: Colors.white70),
          textConfirm: "Approve",
          textCancel: "Decline",
          confirmTextColor: Colors.white,
          cancelTextColor: Colors.white70,
          buttonColor: ThemeColor.pink,
          onConfirm: () {
            int emptyIndex =
                seats.indexWhere((element) => element['userId'] == null);
            if (emptyIndex != -1) {
              s.emit("acceptSeat", {
                "userId": data['userId'],
                "seatIndex": emptyIndex,
                "liveRoom": widget.liveStreamingId,
                "liveStreamingId": widget.liveStreamingId,
              });
              Fluttertoast.showToast(msg: "Approved call request for ${data['name']}");
            } else {
              Fluttertoast.showToast(msg: "All seats are full");
            }
            Get.back();
          },
          onCancel: () {
            s.emit("declineSeat", {
              "userId": data['userId'],
              "liveRoom": widget.liveStreamingId,
              "liveStreamingId": widget.liveStreamingId,
            });
            Get.back();
          },
        );
      }
    });

    s.on("declineSeat", (data) {
      if (data is Map && data['userId']?.toString() == userID) {
        log("[Socket] Join request declined by host.");
        if (mounted) {
          setState(() {
            _isJoinRequestSent = false;
          });
        }
        Fluttertoast.showToast(
            msg: "Join request was declined by the host.",
            backgroundColor: Colors.redAccent);
      }
    });

    s.on("updateSeatVideo", (data) {
      if (mounted && data is Map) {
        setState(() {
          int index = int.tryParse((data['seatIndex'] ?? -1).toString()) ?? -1;
          if (index >= 0 && index < seats.length) {
            seats[index]['isVideoMuted'] = data['isVideoMuted'];
          }
        });
      }
    });

    s.connect();
  }

  void _showEntranceEffect(String name, int level) {
    if (!mounted) return;
    String tier = "SVIP 3";
    if (level >= 91)
      tier = "SVIP 5";
    else if (level >= 81) tier = "SVIP 4";

    setState(() {
      dummyCommentList.add(HostComment(
        message: "$tier joined with a Premium Entrance! ✨",
        user: name,
        image: "Images/vip_star.png",
        userID: "SVIP_SYSTEM",
        totalViews: 0,
      ));
    });
  }

  @override
  void initState() {
    liveUserCoin.value = widget.userCoin;
    dummyCommentList.clear();
    initialize();
    connect();
    super.initState();
    _startConnectionTimeout();

    // Start reward timer only for host
    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
      _startRewardTimer();
    }
  }

  void _startRewardTimer() {
    _rewardTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _secondsStreaming++;
      // 3600 seconds = 1 hour
      if (_secondsStreaming >= 3600 && !_canClaimReward && !_rewardClaimed) {
        setState(() {
          _canClaimReward = true;
        });
        timer.cancel();
      }
    });
  }

  void _startConnectionTimeout() {
    _connectionTimeoutTimer?.cancel();
    _connectionTimeoutTimer = Timer(const Duration(seconds: 20), () {
      if (mounted && !_isFirstFrameReceived) {
        setState(() {
          _isFirstFrameReceived = true;
        });
      }
    });
  }

  Future<void> initialize() async {
    // Safety fallback so UI never gets stuck on Initializing Stream indefinitely
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && !_isEngineInitialized) {
        log("[LiveStreamingScreen] Agora init safety timer triggered");
        setState(() => _isEngineInitialized = true);
      }
    });

    if (appId.isEmpty) {
      appId = getstorage.read("agoraKey") ?? "1157aaab348246c98c316680d6e8ebac";
    }

    try {
      if (appId.isNotEmpty) {
        _engine = await createAndInitAgoraEngine(appId);
        _hasCreatedEngine = true;

        // NATIVE FORCING: Ensures the Agora C++ renderer defaults to black instead of "ash-gray"
        // This prevents the native-level buffer flash during channel joining.
        try {
          await _engine.setParameters("{\"che.video.renderer.background_color\":0}");
        } catch (_) {}

        await _engine.enableAudio();
        await _engine.enableVideo();
        await _engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await enableAgoraSpeakerphone(_engine);
        await _engine.setClientRole(role: widget.clientRole);

        // Beauty (Broadcaster only — calling setBeautyEffectOptions on an Audience role
        // triggers internal Agora pipeline errors that delay video startup, causing gray screen)
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          try {
            await _engine.setBeautyEffectOptions(
                enabled: true,
                options: const BeautyOptions(
                  lighteningContrastLevel: LighteningContrastLevel.lighteningContrastNormal,
                  lighteningLevel: 0.7,
                  smoothnessLevel: 0.5,
                  rednessLevel: 0.1,
                ));
          } catch (e) {
            log("Optional beauty effect unavailable: $e");
          }
        }

        if (widget.clientRole == ClientRoleType.clientRoleAudience) {
          await _engine.muteLocalAudioStream(true);
          await _engine.muteLocalVideoStream(true);
        }
        addAgoraEventHandlers();
        const VideoEncoderConfiguration configuration = VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 1280, height: 720),
        );
        await _engine.setVideoEncoderConfiguration(configuration);

        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          log("[Agora] Starting camera preview before joinChannel...");
          await _engine.startPreview();
        }
        await _engine.joinChannel(
          token: widget.token == "null" ? "" : widget.token,
          channelId: widget.channelName,
          uid: 0,
          options: const ChannelMediaOptions(),
        );
        await enableAgoraSpeakerphone(_engine);
      }
    } catch (e) {
      log("Error initializing Agora in LiveStreamingScreen: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
        });
      }
    }
  }

  void addAgoraEventHandlers() {
    final eng = _usableEngine;
    if (eng == null) return;
    eng.registerEventHandler(RtcEngineEventHandler(
      onError: (err, msg) {
        log("Agora ERROR: $err $msg");
        if (err == ErrorCodeType.errJoinChannelRejected ||
            err.toString().contains("1010")) {
          Fluttertoast.showToast(
              msg: "Could not join live stream. Please try again.",
              backgroundColor: ThemeColor.red);
        }
      },
      onJoinChannelSuccess: (connection, elapsed) {
        final uid = connection.localUid ?? 0;
        log("[Agora] joinChannelSuccess uid=$uid");
        _fallbackTimer?.cancel();
        _fallbackTimer = Timer(const Duration(seconds: 3), () {
          if (mounted && !_isFirstFrameReceived) {
            log("[FallbackTimer] First-frame event not received after 3s — forcing overlay clear.");
            setState(() {
              _isFirstFrameReceived = true;
            });
          }
        });
      },
      onUserJoined: (connection, uid, elapsed) {
        if (mounted) {
          setState(() {
            _users.add(uid);
          });
        }
      },
      onUserOffline: (connection, uid, reason) {
        if (mounted) {
          setState(() {
            _users.remove(uid);
          });
        }
      },
      onFirstRemoteVideoFrame: (connection, uid, width, height, elapsed) {
        log("[Agora] firstRemoteVideoFrame uid=$uid ${width}x$height");
        _fallbackTimer?.cancel();
        if (mounted && !_isFirstFrameReceived) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              setState(() {
                _isFirstFrameReceived = true;
              });
            }
          });
        }
      },
      onFirstLocalVideoFrame: (source, width, height, elapsed) {
        log("[Agora] firstLocalVideoFrame ${width}x$height");
        _fallbackTimer?.cancel();
        if (mounted && !_isFirstFrameReceived) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) {
              setState(() {
                _isFirstFrameReceived = true;
              });
            }
          });
        }
      },
    ));
  }

  @override
  void dispose() {
    _connectionTimeoutTimer?.cancel();
    _fallbackTimer?.cancel();
    _rewardTimer?.cancel();
    scrollController1.dispose();
    textEditingController.dispose();
    final s = _mySocket;
    if (s != null) {
      try {
        if (!_leaveSent) {
          _leaveSent = true;
          final mySeatIdx = seats.indexWhere((st) => st is Map && st['userId']?.toString() == userID);
          if (mySeatIdx != -1) {
            s.emit("leaveSeat", {
              "mongoId": widget.mongoId,
              "liveStreamingId": widget.liveStreamingId,
              "userId": userID,
              "seatIndex": mySeatIdx,
            });
          }
          s.emit("lessView", {
            "userId": userID,
            "name": userName,
            "profileImage": userProfile.value,
            "liveStreamingId": widget.liveStreamingId,
            "mongoId": widget.mongoId,
          });
        }
      } catch (_) {}
      try {
        s.clearListeners();
        s.disconnect();
        s.dispose();
      } catch (_) {}
      _mySocket = null;
    }
    if (_hasCreatedEngine) {
      releaseAgoraEngineSafely(_engine);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isEngineInitialized) return placeholderLoader();
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Background Video (Full Screen Video Stream)
          SizedBox.expand(
            child: widget.clientRole == ClientRoleType.clientRoleBroadcaster
                ? agoraLocalVideoView(engine: _engine)
                : (_users.isNotEmpty
                    ? agoraRemoteVideoView(
                        engine: _engine,
                        uid: _users[0],
                        channelId: widget.channelName,
                      )
                    : Container(color: Colors.black)),
          ),

          // Blurred Background Placeholder (Only shown for Audience when connecting)
          if (widget.clientRole == ClientRoleType.clientRoleAudience && _users.isEmpty)
            Positioned.fill(
              child: Stack(
                children: [
                  Constant.resolveImage(widget.liveUserImage).isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: Constant.resolveImage(widget.liveUserImage),
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                          errorWidget: (context, url, error) =>
                              Container(color: Colors.black),
                        )
                      : Container(color: Colors.black),
                  BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                    child: Container(color: Colors.black.withOpacity(0.6)),
                  ),
                ],
              ),
            ),

          // 2. AnimatedOpacity black overlay
          AnimatedOpacity(
            opacity: _isFirstFrameReceived ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 400),
            child: placeholderLoader(),
          ),

          // 3. Emoji Reaction Overlay
          ..._reactions,

          // ── TIKTOK STYLE OVERLAY LAYER ──
          Positioned.fill(
            child: SafeArea(
              child: Stack(
                children: [
                  // 1. TOP HEADER (Host Info & Viewers) - Top Left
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

                  // Floating Video Tile for Caller on Stage (if audience is on stage)
                  if (seats.any((s) => s['userId'] != null && s['userId'].toString() == userID))
                    Positioned(
                      top: 65,
                      right: 15,
                      width: 110,
                      height: 150,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ThemeColor.pink, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4))
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: agoraLocalVideoView(engine: _engine),
                              ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    userName,
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Floating Video Tile for Caller (Host viewing remote caller)
                  if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && _users.isNotEmpty)
                    Positioned(
                      top: 65,
                      right: 15,
                      width: 110,
                      height: 150,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: ThemeColor.pink, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black54, blurRadius: 10, offset: Offset(0, 4))
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: agoraRemoteVideoView(
                            engine: _engine,
                            uid: _users.first,
                            channelId: widget.channelName,
                          ),
                        ),
                      ),
                    ),

                  // 3. ACTION COLUMN (Follow, Like, Gift, More) - Right Side
                  Positioned(
                    right: 10,
                    bottom: 120, // Elevated to stay above text input if present
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Host Avatar with '+' follow (Standard TikTok style)
                        _hostAvatarWithFollow(),
                        const SizedBox(height: 20),
                        // Like Button with count
                        _sideActionButton(
                          iconAsset: "Images/Post_Screen/love.png",
                          label: "Like",
                          color: _isLiked ? Colors.redAccent : Colors.black26,
                          onTap: () {
                            setState(() => _isLiked = true);
                            liveStreamingSocket.emit("reaction", {
                              "liveStreamingId": widget.liveStreamingId,
                              "emoji": "❤️",
                              "userId": userID,
                            });
                          },
                        ),
                        const SizedBox(height: 20),

                        // Gift Button
                        _sideActionButton(
                          iconAsset: "Images/Center_Tab/gift.png",
                          label: "Gift",
                          color: ThemeColor.pink,
                          onTap: () {
                            Get.bottomSheet(
                                barrierColor: Colors.transparent,
                                isScrollControlled: true,
                                giftsheet());
                          },
                        ),
                        const SizedBox(height: 20),

                        // Call / Stage Button for Audience
                        if (widget.clientRole != ClientRoleType.clientRoleBroadcaster) ...[
                          _sideActionButton(
                            iconData: seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                                ? Icons.call_end
                                : Icons.videocam,
                            label: seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                                ? "Leave"
                                : "Call",
                            color: seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                                ? Colors.redAccent
                                : ThemeColor.pink,
                            onTap: () {
                              bool isOnStage = seats.any((s) => s['userId'] != null && s['userId'].toString() == userID);
                              if (isOnStage) {
                                Get.defaultDialog(
                                  title: "Leave Stage",
                                  content: const Text("Are you sure you want to end the video call and leave the stage?"),
                                  textConfirm: "Leave",
                                  textCancel: "Cancel",
                                  confirmTextColor: Colors.white,
                                  buttonColor: Colors.redAccent,
                                  onConfirm: () {
                                    int myIndex = seats.indexWhere((s) => s['userId'] != null && s['userId'].toString() == userID);
                                    if (myIndex != -1) {
                                      liveStreamingSocket.emit("leaveSeat", {
                                        "mongoId": widget.mongoId,
                                        "seatIndex": myIndex,
                                        "userId": userID,
                                        "liveRoom": widget.liveStreamingId,
                                        "liveStreamingId": widget.liveStreamingId,
                                      });
                                    }
                                    _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
                                    Get.back();
                                    Fluttertoast.showToast(msg: "Left stage");
                                  },
                                  onCancel: () => Get.back(),
                                );
                              } else {
                                Get.defaultDialog(
                                  title: "Video Call / Stage",
                                  content: Text("Request to join video call with ${widget.liveUserName}?"),
                                  textConfirm: "Request Call",
                                  textCancel: "Cancel",
                                  confirmTextColor: Colors.white,
                                  buttonColor: ThemeColor.pink,
                                  onConfirm: () {
                                    liveStreamingSocket.emit("requestSeat", {
                                      "liveRoom": widget.liveStreamingId,
                                      "liveUserRoom": widget.liveUserId,
                                      "liveHostId": widget.liveUserId,
                                      "liveStreamingId": widget.liveStreamingId,
                                      "mongoId": widget.mongoId,
                                      "userId": userID,
                                      "name": userName,
                                      "profileImage": userProfile.value,
                                      "agoraUID": 0,
                                    });
                                    Get.back();
                                    Fluttertoast.showToast(msg: "Call request sent to ${widget.liveUserName}!");
                                  },
                                  onCancel: () => Get.back(),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 15),
                        ],

                        // Camera/Mic options (Host or Co-host on stage)
                        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster || seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)) ...[
                          if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) ...[
                            _sideActionButton(
                                iconData: Icons.sports_kabaddi,
                                label: "PK",
                                color: Colors.orangeAccent,
                                onTap: () => _showPKInviteSheet()),
                            const SizedBox(height: 15),
                          ],
                          _sideActionButton(
                              iconData: Icons.switch_camera,
                              label: "Flip",
                              onTap: () => _engine.switchCamera()),
                          const SizedBox(height: 15),
                          _sideActionButton(
                              iconData: muted ? Icons.mic_off : Icons.mic,
                              label: "Mic",
                              color: muted ? Colors.redAccent : Colors.blueAccent,
                              onTap: () {
                                setState(() => muted = !muted);
                                _engine.muteLocalAudioStream(muted);
                              }),
                          const SizedBox(height: 15),
                        ],
                        const SizedBox(height: 15),
                        _sideActionButton(
                            iconData: Icons.share,
                            label: "Share",
                            onTap: () {
                              branchIOController.initDeepLinkDataLiveStriming(
                                shareType: 3,
                                token: widget.token,
                                liveuserid: widget.liveUserId,
                                channelName: widget.channelName,
                                liveStrimingid: widget.liveStreamingId,
                                liveusername: widget.liveUserName,
                                liveuserimage: widget.liveUserImage,
                                mongoId: widget.mongoId,
                                diamond: liveUserCoin.value.toString(),
                              );
                              branchIOController.generateLink();
                            }),
                      ],
                    ),
                  ),

                  // 4. LIVE CHAT OVERLAY - Bottom Left
                  Positioned(
                    left: 15,
                    bottom: 100, // Adjusted to be above input bar
                    width: Get.width * 0.7,
                    child: commentList(),
                  ),

                  // 5. INPUT FIELD - Bottom Bar
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 15,
                    child: renderInputBar(),
                  ),

                  // 6. Reaction Overlay
                  ..._reactions,

                  // 7. Reward Claim Button (Host Only)
                  if (_canClaimReward && !_rewardClaimed)
                    Positioned(
                      top: 100,
                      left: 15,
                      right: 15,
                      child: Center(
                        child: GestureDetector(
                          onTap: () async {
                            await liveStreamingController
                                .claimStreamingReward(widget.mongoId);
                            if (!mounted) return;
                            setState(() {
                              _rewardClaimed = true;
                              _canClaimReward = false;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                Colors.orangeAccent,
                                Colors.redAccent
                              ]),
                              borderRadius: BorderRadius.circular(30),
                              boxShadow: const [
                                BoxShadow(
                                    color: Colors.black45,
                                    blurRadius: 10,
                                    offset: Offset(0, 4))
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset("Images/Center_Tab/gift.png",
                                    height: 24, width: 24),
                                const SizedBox(width: 10),
                                const Text(
                                  "Claim your 30 Stars Reward!",
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16),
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

          if (_activeGiftAnimation != null) _activeGiftAnimation!,
          if (showGift) renderGiftOverlay(),
        ],
      ),
    );
  }

  Widget _exitButton() {
    return GestureDetector(
      onTap: () => _exitLiveRoom(),
      child: Container(
        height: 36,
        width: 36,
        decoration:
            BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
        child: const Icon(Icons.close, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _hostAvatarWithFollow() {
    return Stack(
      alignment: Alignment.bottomCenter,
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(1.5),
          decoration:
              const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
          child: SVIPPendantWidget(
            level: int.parse(widget.userCoin), // Using host level/coin
            imageUrl: widget.liveUserImage,
            size: 44,
          ),
        ),
        Positioned(
          bottom: -8,
          child: GestureDetector(
            onTap: () {
              liveStreamingController.followUser(0, widget.mongoId);
            },
            child: Container(
              height: 22,
              width: 22,
              decoration: BoxDecoration(
                  color: ThemeColor.pink,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5)),
              child: const Icon(Icons.add, color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sideActionButton(
      {IconData? iconData,
      String? iconAsset,
      required String label,
      required VoidCallback onTap,
      Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: color ?? Colors.black26,
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(12),
            child: iconAsset != null
                ? ImageIcon(AssetImage(iconAsset),
                    color: Colors.white, size: 24)
                : Icon(iconData, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
        ],
      ),
    );
  }

  Widget _sideButton(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48,
        width: 48,
        decoration: BoxDecoration(
          color: color ?? ThemeColor.black54, // Higher contrast
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: ThemeColor.black26,
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: ThemeColor.white, size: 24),
      ),
    );
  }

  Widget placeholderLoader() {
    final String resolvedImage = Constant.resolveImage(widget.liveUserImage);
    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (resolvedImage.isNotEmpty)
            Opacity(
              opacity: 0.4,
              child: CachedNetworkImage(
                imageUrl: resolvedImage,
                fit: BoxFit.cover,
                width: double.infinity,
                height: double.infinity,
                errorWidget: (context, url, error) =>
                    Container(color: Colors.black),
              ),
            ),
          const CircularProgressIndicator(color: ThemeColor.pink),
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
                "ID: ${formatNumericId(widget.liveStreamingId)}",
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 8),
              Container(height: 12, width: 1, color: Colors.white24),
              const SizedBox(width: 8),
              const Icon(Icons.diamond, color: Colors.cyanAccent, size: 11),
              const SizedBox(width: 4),
              Obx(() => Text(
                    "${liveUserCoin.value}",
                    style: const TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold),
                  )),
              const SizedBox(width: 8),
              Container(height: 12, width: 1, color: Colors.white24),
              const SizedBox(width: 8),
              const Icon(Icons.remove_red_eye_rounded,
                  color: Colors.white, size: 12),
              const SizedBox(width: 4),
              Text(
                "$view",
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold),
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
                        liveStreamingSocket.emit("comment", {
                          "liveStreamingId": widget.liveStreamingId,
                          "message": val,
                          "user": userName,
                          "image": userProfile.value,
                          "userID": userID,
                          "totalViews": userTotalViews.value,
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
          if (seats.any((s) => s['userId'] == userID) ||
              widget.clientRole == ClientRoleType.clientRoleBroadcaster) ...[
            GestureDetector(
              onTap: _showEmojiPicker,
              child: const CircleAvatar(
                radius: 20,
                backgroundColor: Colors.orangeAccent,
                child:
                    Icon(Icons.emoji_emotions, color: Colors.white, size: 18),
              ),
            ),
            const SizedBox(width: 12),
          ],
          GestureDetector(
            onTap: () {
              if (textEditingController.text.trim().isNotEmpty) {
                liveStreamingSocket.emit("comment", {
                  "liveStreamingId": widget.liveStreamingId,
                  "message": textEditingController.text.trim(),
                  "user": userName,
                  "image": userProfile.value,
                  "userID": userID,
                  "totalViews": userTotalViews.value,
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

  Widget renderBottomUI() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20, left: 15, right: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          commentList(),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: BackdropFilter(
                    filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(30),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: TextField(
                        controller: textEditingController,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: "Say something...",
                          hintStyle: const TextStyle(color: Colors.white60),
                          border: InputBorder.none,
                          suffixIcon: IconButton(
                            icon:
                                const Icon(Icons.send, color: ThemeColor.pink),
                            onPressed: () {
                              if (textEditingController.text
                                  .trim()
                                  .isNotEmpty) {
                                liveStreamingSocket.emit("comment", {
                                  "liveStreamingId": widget.liveStreamingId,
                                  "message": textEditingController.text.trim(),
                                  "user": userName,
                                  "image": userProfile.value,
                                  "userID": userID,
                                  "totalViews": userTotalViews.value,
                                  "level": userLevel.value,
                                });
                                textEditingController.clear();
                              }
                            },
                          ),
                        ),
                        onSubmitted: (val) {
                          if (val.trim().isNotEmpty) {
                            liveStreamingSocket.emit("comment", {
                              "liveStreamingId": widget.liveStreamingId,
                              "message": val,
                              "user": userName,
                              "image": userProfile.value,
                              "userID": userID,
                              "level": userLevel.value,
                            });
                            textEditingController.clear();
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
              if (userID != widget.liveUserId) ...[
                const SizedBox(width: 6),
                _bottomButton(
                    Icons.card_giftcard, ThemeColor.pink.withOpacity(0.9), () {
                  Get.bottomSheet(
                      barrierColor: Colors.transparent,
                      isScrollControlled: true,
                      giftsheet());
                }),
                const SizedBox(width: 6),
                _bottomButton(Icons.favorite, Colors.redAccent.withOpacity(0.9),
                    () {
                  liveStreamingSocket.emit("comment", {
                    "liveStreamingId": widget.liveStreamingId,
                    "message": "Liked ❤️",
                    "user": userName,
                    "image": userProfile.value,
                    "userID": userID,
                    "level": userLevel.value,
                  });
                }),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38,
        width: 38,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
                color: ThemeColor.black26,
                blurRadius: 8,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: ThemeColor.white, size: 20),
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
      child: Container(
        height: 220,
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.only(top: 40), // Space for fade
          itemCount: dummyCommentList.length,
          itemBuilder: (context, index) {
            var comment = dummyCommentList[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: BackdropFilter(
                      filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: ThemeColor.white10),
                        ),
                        child: RichText(
                          text: TextSpan(children: [
                            WidgetSpan(
                                child: LevelBadge(
                                    level: int.parse(
                                        (comment.level ?? 0).toString()),
                                    size: 14,
                                    showText: false)),
                            const TextSpan(text: " "),
                            TextSpan(
                                text: "${comment.user}: ",
                                style: TextStyle(
                                    color: ThemeColor.pink,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    shadows: [
                                      Shadow(
                                          color: ThemeColor.black38,
                                          blurRadius: 2)
                                    ])),
                            WidgetSpan(
                                child: VerificationTick(
                                    totalViews: comment.totalViews, size: 14)),
                            const TextSpan(text: " "),
                            TextSpan(
                                text: comment.message,
                                style: const TextStyle(
                                    color: ThemeColor.white, fontSize: 13)),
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
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (int.parse(giftCount) * 10 >=
                      500) // Trigger Lottie for Big Gifts
                    Lottie.asset("lottie/match_earth_anim.json",
                        height: 400, repeat: false),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                            color: Colors.pinkAccent.withOpacity(0.35 * value),
                            blurRadius: 40 * value,
                            spreadRadius: 10 * value),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CachedNetworkImage(imageUrl: gift, height: 160),
                        const SizedBox(height: 10),
                        Text(
                          "x$giftCount",
                          style: TextStyle(
                              color: ThemeColor.white,
                              fontSize: 48,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              shadows: [
                                Shadow(color: Colors.pink, blurRadius: 10)
                              ]),
                        ),
                        Text(
                          senderUserName,
                          style: TextStyle(
                              color: ThemeColor.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                Shadow(color: ThemeColor.black87, blurRadius: 5)
                              ]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget giftsheet() {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(30), topRight: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: Get.height * 0.55,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.85),
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(30), topRight: Radius.circular(30)),
            border: Border.all(color: ThemeColor.white10),
          ),
          child: Column(
            children: [
              const SizedBox(height: 12),
              Container(
                  height: 5,
                  width: 45,
                  decoration: BoxDecoration(
                      color: ThemeColor.white24,
                      borderRadius: BorderRadius.circular(5))),
              const SizedBox(height: 15),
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
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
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
                            border:
                                Border.all(color: ThemeColor.pink, width: 1.2),
                            borderRadius: BorderRadius.circular(100)),
                        alignment: Alignment.center,
                        child: const Text(
                          "+ Recharge",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold),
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
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        mainAxisSpacing: 15,
                        crossAxisSpacing: 15,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: liveStreamingController.getGiftList.length,
                      itemBuilder: (context, index) {
                        var giftItem =
                            liveStreamingController.getGiftList[index];
                        return GestureDetector(
                          onTap: () {
                            final int price = giftItem.coin?.toInt() ?? 0;
                            if (userCoins.value >= price) {
                              liveStreamingSocket.emit("UserGift", {
                                "senderUserId": userID,
                                "receiverUserId": widget.liveUserId,
                                "gift": giftItem.toJson(),
                                "liveStreamingId": widget.liveStreamingId,
                                "coin": price,
                                "count": 1,
                              });
                              _pendingGiftCoinDeduction = price;
                              userCoins.value -= price;
                              getstorage.write("UserCoins", userCoins.value);
                              Get.back();
                              Fluttertoast.showToast(
                                  msg: "Gift sent Successfully!");
                            } else {
                              Fluttertoast.showToast(msg: "Insufficient coins");
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.05)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CachedNetworkImage(
                                    imageUrl:
                                        Constant.resolveImage(giftItem.image),
                                    height: 55),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppMediaImage(AppImages.coinImages,
                                        height: 12),
                                    const SizedBox(width: 4),
                                    Text(
                                      "${giftItem.coin}",
                                      style: const TextStyle(
                                          color: Colors.amber,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold),
                                    ),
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

  Widget renderPrivateSeats() {
    return Center(
      child: Container(
        height: 400,
        width: 350,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: const Size(340, 380),
              painter: HeartPainterView(),
            ),
            // Seat 1 (Top Left)
            Positioned(top: 40, left: 40, child: _getSeat(0)),
            // Seat 2 (Top Right)
            Positioned(top: 40, right: 40, child: _getSeat(1)),
            // Seat 5 (Center)
            Positioned(top: 150, child: _getSeat(4)),
            // Seat 3 (Bottom Left)
            Positioned(bottom: 60, left: 60, child: _getSeat(2)),
            // Seat 4 (Bottom Right)
            Positioned(bottom: 60, right: 60, child: _getSeat(3)),
          ],
        ),
      ),
    );
  }

  Widget _getSeat(int index) {
    if (index >= seats.length) return const SizedBox();
    return SeatWidgetView(
      index: index,
      seat: seats[index],
      engine: _engine,
      mongoId: widget.mongoId,
      clientRole: widget.clientRole,
      onInvite: (idx) => _showViewerList(idx),
      channelName: widget.channelName,
    );
  }

  Widget renderSeats() {
    return Container(
      width: 85,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(8, (index) {
          // Limit to 8 for vertical list
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _getSeat(index),
          );
        }),
      ),
    );
  }

  void _showViewerList(int seatIndex) {
    Get.bottomSheet(
      Container(
        height: Get.height * 0.6,
        decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20))),
        child: Column(
          children: [
            const SizedBox(height: 15),
            Text("Invite to Stage",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: ThemeColor.white)),
            const Divider(color: ThemeColor.white24),
            Expanded(
              child: Obx(() {
                if (liveStreamingController.viewerList.isEmpty) {
                  return const Center(
                      child: Text("No viewers to invite",
                          style: TextStyle(color: ThemeColor.white54)));
                }
                return ListView.builder(
                  itemCount: liveStreamingController.viewerList.length,
                  itemBuilder: (context, index) {
                    var user = liveStreamingController.viewerList[index];
                    bool alreadyOnSeat =
                        seats.any((s) => s['userId'] == user['userId']);
                    return ListTile(
                      leading: SVIPPendantWidget(
                        level: int.parse((user['level'] ?? 0).toString()),
                        imageUrl: user['profileImage'] ?? "",
                        size: 40,
                      ),
                      title: Text(user['name'] ?? "User",
                          style: TextStyle(color: ThemeColor.white)),
                      trailing: alreadyOnSeat
                          ? Text("On Stage",
                              style: TextStyle(color: ThemeColor.white54))
                          : ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: ThemeColor.pink),
                              onPressed: () {
                                liveStreamingSocket.emit("inviteSeat", {
                                  "userId": user['userId'],
                                  "name": userName,
                                  "seatIndex": seatIndex,
                                });
                                Get.back();
                                Fluttertoast.showToast(msg: "Invitation sent");
                              },
                              child: Text("Invite"),
                            ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _showEmojiPicker() {
    final List<String> emojis = [
      "❤️",
      "🔥",
      "👏",
      "😂",
      "🚀",
      "👑",
      "🌹",
      "💎",
      "💯",
      "🎉",
      "🎈",
      "✨"
    ];
    Get.bottomSheet(
      Container(
        height: 250,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.only(
              topLeft: Radius.circular(25), topRight: Radius.circular(25)),
        ),
        child: Column(
          children: [
            Container(
                height: 5,
                width: 40,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 20),
            const Text("Quick Emojis",
                style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10),
                itemCount: emojis.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      liveStreamingSocket.emit("reaction", {
                        "liveStreamingId": widget.liveStreamingId,
                        "emoji": emojis[index],
                        "userID": userID,
                      });
                      Get.back();
                    },
                    child: Center(
                        child: Text(emojis[index],
                            style: const TextStyle(fontSize: 30))),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPKInviteSheet() {
    Get.bottomSheet(
      Container(
        height: Get.height * 0.6,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF13132B),
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          children: [
            const Text(
              "Invite to PK Battle",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: FutureBuilder<List<dynamic>>(
                future: http.get(
                  Uri.parse('${Constant.BASE_URL}liveUser/liveHostList'),
                  headers: {
                    'key': Constant.SECRET_KEY,
                    if ((getstorage.read('authToken') ?? '').toString().trim().isNotEmpty)
                      'Authorization': 'Bearer ${(getstorage.read('authToken') ?? '').toString().trim()}',
                  },
                ).then((r) {
                  if (r.statusCode != 200) return <dynamic>[];
                  try {
                    final decoded = jsonDecode(r.body);
                    if (decoded is Map && decoded['liveUser'] is List) {
                      return List<dynamic>.from(decoded['liveUser']);
                    }
                  } catch (_) {}
                  return <dynamic>[];
                }).catchError((_) => <dynamic>[]),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child:
                            CircularProgressIndicator(color: ThemeColor.pink));
                  }
                  final users = snapshot.data ?? [];
                  final otherHosts = users
                      .where(
                          (u) => u['_id'] != widget.mongoId && u['type'] == 0)
                      .toList();
                  if (otherHosts.isEmpty) {
                    return const Center(
                        child: Text("No other hosts available",
                            style: TextStyle(color: Colors.grey)));
                  }
                  return ListView.builder(
                    itemCount: otherHosts.length,
                    itemBuilder: (context, index) {
                      final host = otherHosts[index];
                      return ListTile(
                        leading: CircleAvatar(
                            backgroundImage: NetworkImage(Constant.resolveImage(
                                host['profileImage'] ?? ''))),
                        title: Text(host['name'] ?? '',
                            style: const TextStyle(color: Colors.white)),
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                              backgroundColor: ThemeColor.pink),
                          onPressed: () {
                            liveStreamingSocket.emit("sendPKChallenge", {
                              "hostAId": widget.mongoId,
                              "hostBId": host['_id'],
                              "hostBChannel": host['channel'],
                              "durationMinutes": 5,
                            });
                            Get.back();
                            Get.snackbar(
                                "Sent", "PK Challenge sent to ${host['name']}");
                          },
                          child: const Text("Challenge"),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }
}

class SeatWidgetView extends StatelessWidget {
  final int index;
  final dynamic seat;
  final RtcEngine engine;
  final String mongoId;
  final ClientRoleType clientRole;
  final Function(int) onInvite;
  final String channelName;

  const SeatWidgetView({
    super.key,
    required this.index,
    required this.seat,
    required this.engine,
    required this.mongoId,
    required this.clientRole,
    required this.onInvite,
    required this.channelName,
  });

  @override
  Widget build(BuildContext context) {
    bool isMe = seat['userId'] == userID;
    bool isEmpty = seat['userId'] == null;
    int? agoraUID = seat['agoraUID'];

    return GestureDetector(
      onTap: () {
        if (isEmpty) {
          if (clientRole == ClientRoleType.clientRoleBroadcaster) {
            onInvite(index);
          } else {
            liveStreamingSocket.emit("requestSeat", {
              "userId": userID,
              "name": userName,
              "profileImage": userProfile.value,
            });
            Fluttertoast.showToast(msg: "Seat request sent");
          }
        } else if (isMe) {
          Get.defaultDialog(
            title: "Leave Stage",
            content: Text("Leave the stage?"),
            onConfirm: () {
              liveStreamingSocket
                  .emit("leaveSeat", {"mongoId": mongoId, "seatIndex": index});
              engine.setClientRole(role: ClientRoleType.clientRoleAudience);
              Get.back();
            },
          );
        }
      },
      child: Column(
        children: [
          Container(
            height: 75,
            width: 75,
            decoration: BoxDecoration(
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(12),
              color: ThemeColor.black54,
              border: Border.all(
                  color: isMe ? ThemeColor.pink : Colors.white60, width: 2.0),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: isEmpty
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.person_add_rounded,
                            color: ThemeColor.pink, size: 28),
                        const SizedBox(height: 4),
                        Text(
                          clientRole == ClientRoleType.clientRoleBroadcaster
                              ? "INVITE"
                              : "JOIN",
                          style: TextStyle(
                              color: ThemeColor.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold),
                        ),
                      ],
                    )
                  : (isMe && seat['isVideoMuted'] == false
                      ? agoraLocalVideoView(engine: engine)
                      : (agoraUID != null && agoraUID != 0
                          ? agoraRemoteVideoView(
                              engine: engine,
                              uid: agoraUID,
                              channelId: channelName,
                            )
                          : ((seat['profileImage'] != null &&
                                  seat['profileImage'].toString().isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: seat['profileImage'].toString(),
                                  fit: BoxFit.cover)
                              : Container(
                                  color: Colors.black,
                                  child: const Icon(Icons.person,
                                      color: Colors.white54))))),
            ),
          ),
          const SizedBox(height: 4),
          if (!isEmpty)
            Text(
              seat['name'] ?? "",
              style: TextStyle(color: ThemeColor.white, fontSize: 10),
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}

class ReactionItem extends StatefulWidget {
  final String emoji;
  const ReactionItem({super.key, required this.emoji});
  @override
  State<ReactionItem> createState() => _ReactionItemState();
}

class _ReactionItemState extends State<ReactionItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _yAnimation;
  late Animation<double> _xAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _yAnimation = Tween<double>(begin: 0, end: -400)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _xAnimation = Tween<double>(
            begin: 0, end: (ui.window.physicalSize.width % 100 - 50).toDouble())
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _controller, curve: const Interval(0.7, 1.0)));
    _controller.forward();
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
          bottom: 150 + _yAnimation.value.abs(),
          left:
              (MediaQuery.of(context).size.width / 2 - 25) + _xAnimation.value,
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: Text(widget.emoji, style: const TextStyle(fontSize: 40)),
          ),
        );
      },
    );
  }
}

class HeartPainterView extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = Colors.pinkAccent.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    double centerX = size.width / 2;
    double centerY = size.height / 2;
    double width = size.width * 0.8;
    double height = size.height * 0.8;

    Path path = Path();
    path.moveTo(centerX, centerY + height / 4);
    path.cubicTo(centerX + width / 2, centerY - height / 2, centerX + width,
        centerY + height / 4, centerX, centerY + height);
    path.cubicTo(centerX - width, centerY + height / 4, centerX - width / 2,
        centerY - height / 2, centerX, centerY + height);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

extension PrivateAccessExtension on _LiveStreamingScreenState {
  Widget _renderPrivateAccessOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.85),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 25, sigmaY: 25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                    color: Colors.white24, shape: BoxShape.circle),
                child: CircleAvatar(
                    radius: 60,
                    backgroundImage: NetworkImage(widget.liveUserImage)),
              ),
              const SizedBox(height: 30),
              Text(
                "PRIVATE LIVE STREAM",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5),
              ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 50),
                child: Text(
                  "This stream is private. You need host approval to watch and join.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 40),
              if (!_isJoinRequestSent)
                GestureDetector(
                  onTap: () {
                    liveStreamingSocket.emit("requestSeat", {
                      "userId": userID,
                      "name": userName,
                      "profileImage": userProfile.value,
                    });
                    setState(() => _isJoinRequestSent = true);
                    Fluttertoast.showToast(msg: "Access Request Sent!");
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 15),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [ThemeColor.pink, Colors.deepPurpleAccent]),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                            color: ThemeColor.pink.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 5))
                      ],
                    ),
                    child: const Text("Request to Join",
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                  ),
                )
              else
                Column(
                  children: [
                    const CircularProgressIndicator(color: ThemeColor.pink),
                    const SizedBox(height: 20),
                    const Text("Waiting for Host Approval...",
                        style: TextStyle(
                            color: ThemeColor.white54,
                            fontStyle: FontStyle.italic)),
                  ],
                ),
              const SizedBox(height: 100), // Push up a bit
            ],
          ),
        ),
      ),
    );
  }
}
