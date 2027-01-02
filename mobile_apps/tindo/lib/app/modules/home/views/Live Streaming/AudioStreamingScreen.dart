import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart' hide Rect;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/custom/seat_request_dialog.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'dart:ui' as ui;

import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/VerificationTick.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/LevelBadge.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/SVIP_Pendant_Widget.dart';
import '../../../User_Profile/views/Refill_coin.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'GiftAnimationOverlay.dart';

class AudioStreamingScreen extends StatefulWidget {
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

  const AudioStreamingScreen({
    super.key,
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
  });

  @override
  State<AudioStreamingScreen> createState() => _AudioStreamingScreenState();
}

class _AudioStreamingScreenState extends State<AudioStreamingScreen> {
  RtcEngine? _engine;
  bool _hasCreatedEngine = false;
  io.Socket? _mySocket;
  List seats = [];
  int view = 0;
  bool isGiftShowing = false;
  Widget? _activeGiftAnimation;
  int _pendingGiftCoinDeduction = 0;
  String gift = "";
  String giftCount = "";
  String senderUserName = "";
  RxString liveUserCoin = "".obs;
  final _users = <int>[];
  Set<String> _speakingUserIds = {};
  Set<int> _speakingAgoraUids = {};
  Timer? _speakingClearTimer;

  bool _isSeatSpeaking(dynamic seat) {
    if (seat == null || seat['userId'] == null) return false;
    if (seat['isMuted'] == true) return false;
    final uidStr = seat['userId'].toString().trim();
    if (uidStr.isNotEmpty && _speakingUserIds.contains(uidStr)) return true;
    final agoraUid = int.tryParse((seat['agoraUID'] ?? '').toString());
    if (agoraUid != null && agoraUid != 0 && _speakingAgoraUids.contains(agoraUid)) {
      return true;
    }
    return false;
  }
  
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());
  BranchIOController branchIOController = Get.put(BranchIOController());
  TextEditingController textEditingController = TextEditingController();
  bool muted = false;
  bool _isEngineInitialized = false;
  final List<Widget> _reactions = [];
  final Set<String> _pendingSeatRequestUsers = {};

  void _showReaction(String emoji) {
    if (!mounted) return;
    setState(() {
      _reactions.insert(0, _ReactionItem(emoji: emoji, key: UniqueKey()));
    });
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted && _reactions.isNotEmpty) setState(() { _reactions.removeLast(); });
    });
  }

  void connect() {
    var obj = json.encode({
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
      "view",
      "comment",
      "gift",
      "liveGift",
      "giftRejected",
      "reaction",
      "seatUpdate",
      "acceptSeat",
      "inviteSeat",
      "requestSeat",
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
    });

    s.on("view", (data) {
      if (data is! List) return;
      liveStreamingController.viewerList.assignAll(data);
      if (mounted) setState(() { view = data.length; });

      // Handle Entrance Effect for new joins
      if (data.isNotEmpty && data.last is Map) {
        final newUser = data.last as Map;
        final lvl = int.tryParse((newUser["level"] ?? 0).toString()) ?? 0;
        if (lvl >= 71 && newUser["userId"]?.toString() != userID) {
          _showEntranceEffect((newUser["name"] ?? "User").toString(), lvl);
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
          ));
        });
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
      final int coinValue = int.tryParse((giftPayload["coin"] ?? 0).toString()) ?? 0;
      final int parsedCount = int.tryParse((giftPayload["count"] ?? 1).toString()) ?? 1;
      final String img = (giftObj["image"] ?? giftPayload["giftImage"] ?? "").toString();
      final String sId = (giftPayload["senderUserId"] ?? senderPayload["_id"] ?? "").toString();
      final String sName = (senderPayload["name"] ?? giftPayload["senderUserName"] ?? "User").toString();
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
        // Update viewer's local balance if they are the receiver (host)
        if (receiverPayload["_id"]?.toString() == userID) {
          liveUserCoin.value = (receiverPayload["coin"] ?? userCoins.value).toString();
          userCoins.value = num.tryParse("${receiverPayload["coin"] ?? userCoins.value}")?.toInt() ?? userCoins.value;
          userDiamond.value = num.tryParse("${receiverPayload["diamond"] ?? userDiamond.value}")?.toInt() ?? userDiamond.value;
          plusdiamond.value = plusdiamond.value + coinValue;
        }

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

        // Add to chat list
        final int totalDiamonds = parsedCount * coinValue;
        dummyCommentList.add(HostComment(
          message: "Sent $giftCount gift - $totalDiamonds coins received 💎",
          user: senderUserName,
          image: img,
          userID: sId,
          totalViews: 0,
        ));
      });
    }

    s.on("gift", handleIncomingGift);
    s.on("liveGift", handleIncomingGift);

    s.on("reaction", (data) {
      if (mounted && data is Map) {
        _showReaction((data["emoji"] ?? "❤️").toString());
      }
    });

    s.on("seatUpdate", (data) {
      if (mounted && data is List) setState(() { seats = data; });
    });

    s.on("acceptSeat", (data) async {
      if (data is Map && data['userId']?.toString() == userID) {
        final eng = _engine;
        if (eng != null) {
          await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
          await enableAgoraSpeakerphone(eng);
          await eng.enableLocalAudio(true);
          await eng.muteAllRemoteAudioStreams(false); // Can hear host now
        }
        s.emit("joinSeat", {
          "mongoId": widget.mongoId,
          "userId": userID,
          "agoraUID": 0,
          "name": userName,
          "profileImage": userProfile.value,
          "seatIndex": data['seatIndex'],
          "level": userLevel.value,
        });
      }
    });

    s.on("inviteSeat", (data) {
      log("Invitation Received: $data");
      if (data is Map && data['userId']?.toString() == userID && mounted) {
        showSeatRequestDialog(
          context: context,
          pendingUsers: _pendingSeatRequestUsers,
          requesterId: "invite_${data['userId'] ?? ''}",
          requesterName: "Host ${data['name'] ?? ''}",
          seatLabel: "the stage",
          onAccept: () async {
            int emptyIndex = seats.indexWhere((element) => element['userId'] == null);
            if (emptyIndex != -1) {
              final eng = _engine;
              if (eng != null) {
                await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
                await enableAgoraSpeakerphone(eng);
                await eng.muteAllRemoteAudioStreams(false); // Can hear host now
              }
              s.emit("joinSeat", {
                "mongoId": widget.mongoId,
                "userId": userID,
                "agoraUID": 0,
                "name": userName,
                "profileImage": userProfile.value,
                "seatIndex": emptyIndex,
                "level": userLevel.value,
              });
            }
          },
          onDecline: () {},
        );
      }
    });

    s.on("requestSeat", (data) {
      log("Seat Request Received (AudioStreamingScreen): $data");
      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && mounted && data is Map) {
        final requesterId = data['userId']?.toString() ?? "";
        final requesterName = data['name']?.toString() ?? "A viewer";
        showSeatRequestDialog(
          context: context,
          pendingUsers: _pendingSeatRequestUsers,
          requesterId: requesterId,
          requesterName: requesterName,
          seatLabel: "the stage",
          onAccept: () {
            int emptyIndex = seats.indexWhere((element) => element['userId'] == null);
            if (emptyIndex != -1) {
              s.emit("acceptSeat", {
                "userId": data['userId'],
                "seatIndex": emptyIndex,
              });
            } else {
              Fluttertoast.showToast(msg: "All seats are full");
            }
          },
          onDecline: () {
            s.emit("declineSeat", {
              "userId": data['userId'],
            });
          },
        );
      }
    });

    s.connect();
  }

  void _joinDirectSeat(int index) {
    _mySocket?.emit("joinSeat", {
      "mongoId": widget.mongoId,
      "liveStreamingId": widget.mongoId,
      "seatIndex": index,
      "userId": userID,
      "name": userName,
      "profileImage": userProfile.value,
      "agoraUID": 0,
      "isMuted": false,
    });
    final eng = _engine;
    if (eng != null) {
      eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      eng.enableAudio();
      enableAgoraSpeakerphone(eng);
      eng.muteLocalAudioStream(false);
    }
    Fluttertoast.showToast(msg: "You took seat ${index + 1}");
  }

  void _leaveCurrentSeat(int index) {
    _mySocket?.emit("leaveSeat", {
      "mongoId": widget.mongoId,
      "seatIndex": index,
      "userId": userID,
    });
    if (widget.clientRole != ClientRoleType.clientRoleBroadcaster) {
      _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
    }
    Fluttertoast.showToast(msg: "You left the seat");
  }

  void _toggleSeatLock(int index) {
      if (widget.clientRole != ClientRoleType.clientRoleBroadcaster) return;
      
      var seatData = (seats.length > index) ? seats[index] : null;
      if (seatData == null) return;
      
      bool currentlyLocked = seatData['isLocked'] == true;
      
      // Update locally immediately for instant visual feedback
      setState(() {
        seatData['isLocked'] = !currentlyLocked;
      });

      liveStreamingSocket.emit("lockSeat", {
        "liveStreamingId": widget.mongoId,
        "seatIndex": index,
        "lock": !currentlyLocked,
      });
      
      Fluttertoast.showToast(msg: !currentlyLocked ? "Seat locked" : "Seat unlocked");
  }

  @override
  void initState() {
    liveUserCoin.value = widget.userCoin;
    initialize();
    connect();
    super.initState();
  }

  Future<void> initialize() async {
    // Safety fallback so UI never gets stuck on Initializing Stream indefinitely
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && !_isEngineInitialized) {
        log("[AudioStreamingScreen] Agora init safety timer triggered");
        setState(() => _isEngineInitialized = true);
      }
    });

    if (appId.isEmpty) {
      appId = getstorage.read("agoraKey") ?? "1157aaab348246c98c316680d6e8ebac";
    }

    try {
      if (appId.isNotEmpty) {
        final eng = await createAndInitAgoraEngine(appId, channelId: widget.channelName);
        _engine = eng;
        _hasCreatedEngine = true;

        // NATIVE FORCING: Ensures the Agora C++ renderer defaults to black instead of "ash-gray"
        try {
          await eng.setParameters("{\"che.video.renderer.background_color\":0}");
        } catch (_) {}

        await eng.enableAudio();
        await eng.enableAudioVolumeIndication(
          interval: 250,
          smooth: 3,
          reportVad: true,
        );
        await eng.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await eng.setClientRole(role: widget.clientRole);
        await enableAgoraSpeakerphone(eng);

        if (widget.clientRole == ClientRoleType.clientRoleAudience) {
          await eng.muteLocalAudioStream(true);
          await eng.enableLocalAudio(false);
          await eng.muteAllRemoteAudioStreams(true); // Viewer only hears host AFTER joining or explicit unmute
        } else {
          await eng.enableLocalAudio(true);
          await eng.muteAllRemoteAudioStreams(false);
        }
        addAgoraEventHandlers();
        await eng.joinChannel(
          token: widget.token == "null" ? "" : widget.token,
          channelId: widget.channelName,
          uid: 0,
          options: const ChannelMediaOptions(),
        );
        await enableAgoraSpeakerphone(eng);
      }
    } catch (e) {
      log("Error initializing Agora in AudioStreamingScreen: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
        });
      }
    }
  }

  void addAgoraEventHandlers() {
    _engine?.registerEventHandler(RtcEngineEventHandler(
      onError: (err, msg) {
        log("Agora Error: $err $msg");
      },
      onJoinChannelSuccess: (connection, elapsed) {
        enableAgoraSpeakerphone(_engine);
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
            _speakingAgoraUids.remove(uid);
          });
        }
      },
      onAudioVolumeIndication: (connection, speakers, speakerNumber, totalVolume) {
        if (!mounted) return;
        const int speakingThreshold = 15;
        final Set<String> nextUsers = {};
        final Set<int> nextAgoraUids = {};

        for (final speaker in speakers) {
          final int vol = speaker.volume ?? 0;
          final int? sUid = speaker.uid;
          if (vol <= speakingThreshold || sUid == null) continue;

          if (sUid == 0) {
            if (!muted && userID.isNotEmpty) {
              nextUsers.add(userID);
            }
          } else {
            nextAgoraUids.add(sUid);
            final String uidStr = sUid.toString();
            for (final seat in seats) {
              if (seat is Map && seat['userId'] != null) {
                final String seatUid = seat['userId'].toString().trim();
                final int? seatAgoraUid = int.tryParse((seat['agoraUID'] ?? '').toString());
                if ((seatAgoraUid != null && seatAgoraUid == sUid) || seatUid == uidStr) {
                  nextUsers.add(seatUid);
                }
              }
            }
            if (widget.liveUserId.isNotEmpty && widget.liveUserId == uidStr) {
              nextUsers.add(widget.liveUserId);
            }
          }
        }

        _speakingClearTimer?.cancel();
        if (nextUsers.isNotEmpty || nextAgoraUids.isNotEmpty) {
          _speakingClearTimer = Timer(const Duration(milliseconds: 800), () {
            if (mounted && (_speakingUserIds.isNotEmpty || _speakingAgoraUids.isNotEmpty)) {
              setState(() {
                _speakingUserIds = {};
                _speakingAgoraUids = {};
              });
            }
          });
        }

        final bool changed = nextUsers.length != _speakingUserIds.length ||
            !nextUsers.containsAll(_speakingUserIds) ||
            nextAgoraUids.length != _speakingAgoraUids.length ||
            !nextAgoraUids.containsAll(_speakingAgoraUids);

        if (changed) {
          setState(() {
            _speakingUserIds = nextUsers;
            _speakingAgoraUids = nextAgoraUids;
          });
        }
      },
    ));
  }

  void _showEntranceEffect(String name, int level) {
    if (!mounted) return;
    String tier = "SVIP 3";
    if (level >= 91) { tier = "SVIP 5"; }
    else if (level >= 81) { tier = "SVIP 4"; }
    
    setState(() {
      dummyCommentList.add(HostComment(
        message: "$tier joined with a ${level >= 91 ? 'Grand Entrance' : 'Premium Entrance'}! ✨",
        user: name,
        image: "assets/images/vip_star.png", // fallback image path
        userID: "SVIP",
        totalViews: 0,
      ));
    });
  }

  @override
  void dispose() {
    _speakingClearTimer?.cancel();
    textEditingController.dispose();
    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
      liveStreamingController.closeLive(widget.liveStreamingId);
    }
    final s = _mySocket;
    if (s != null) {
      try {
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
      } catch (_) {}
      try {
        s.clearListeners();
        s.disconnect();
        s.dispose();
      } catch (_) {}
      _mySocket = null;
    }
    if (_hasCreatedEngine && _engine != null) {
      releaseAgoraEngineSafely(_engine);
      _engine = null;
    }
    dummyCommentList.clear();
    super.dispose();
  }

  @override
  @override

  void _showExitRoomModal() {
    List<Map<String, dynamic>> roomUsers = [];
    
    // Add seats
    // ...
    Get.bottomSheet(
      StatefulBuilder(builder: (context, setModalState) {
          return Container(
            height: Get.height * 0.85,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.9),
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    GestureDetector(
                      onTap: () { Get.back(); },
                      child: Column(
                        children: [
                          Container(
                            width: 70, height: 70,
                            decoration: const BoxDecoration(color: Colors.deepPurpleAccent, shape: BoxShape.circle),
                            child: const Icon(Icons.open_in_full, color: Colors.white, size: 30),
                          ),
                          const SizedBox(height: 8),
                          const Text("Keep", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ]
                      )
                    ),
                    GestureDetector(
                      onTap: () async { Get.back(); Get.back(); },
                      child: Column(
                        children: [
                          Container(
                            width: 70, height: 70,
                            decoration: const BoxDecoration(color: Colors.deepPurpleAccent, shape: BoxShape.circle),
                            child: const Icon(Icons.power_settings_new, color: Colors.white, size: 35),
                          ),
                          const SizedBox(height: 8),
                          const Text("Exit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                        ]
                      )
                    ),
                  ]
                ),
              ]
            )
          );
      }),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget build(BuildContext context) {
    if (!_isEngineInitialized) return placeholderLoader();
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Colors.black],
                stops: [0.0, 0.4, 1.0],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // Top Header
                  Padding(
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  backgroundImage: NetworkImage(widget.liveUserImage),
                                  radius: 18,
                                  backgroundColor: ThemeColor.white10,
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                widget.liveUserName,
                                                style: const TextStyle(color: ThemeColor.white, fontWeight: FontWeight.bold, fontSize: 13),
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            LevelBadge(level: double.tryParse(widget.userCoin.toString())?.toInt() ?? 1, size: 14, showText: false), // Using coin param as a placeholder level for now if needed, but better to fetch from controller
                                          ],
                                        ),
                                        Text("${view} online", style: const TextStyle(color: ThemeColor.offwhite, fontSize: 10)),
                                        if (widget.liveUserId.isNotEmpty)
                                          Text(
                                            "ID:${formatNumericId(widget.liveUserId)}",
                                            style: const TextStyle(
                                              color: Colors.amberAccent,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Spacer(),
                        _actionButtonHeader(Icons.close, () => Get.back()),
                      ],
                    ),
                  ),
                  
                  // Audio Board
                // Seat Grid
                Expanded(
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 15,
                      runSpacing: 15,
                      children: List.generate(10, (index) {
                         if (index < seats.length) {
                           return _getSeat(index);
                         } else {
                           return _getSeat(index); // Handle empty bounds in _getSeat
                         }
                      }),
                    ),
                  ),
                ),

                  // Bottom UI
                  renderBottomUI(),
                ],
              ),
            ),
          ),
          
          // Side Interaction Buttons (Added for Mic Toggle)
          Positioned(
            right: 15,
            top: 220,
            bottom: 150,
            child: SingleChildScrollView(
              child: Column(
                children: [
                   if (widget.clientRole == ClientRoleType.clientRoleBroadcaster || seats.any((s) => s['userId'] == userID)) ...[
                       _sideButton(muted ? Icons.mic_off : Icons.mic, () {
                         setState(() {
                           muted = !muted;
                           if (muted && userID.isNotEmpty) {
                             _speakingUserIds.remove(userID);
                           }
                         });
                         _engine?.muteLocalAudioStream(muted);
                         Fluttertoast.showToast(msg: muted ? "Mic Muted" : "Mic Unmuted");
                       }),
                       const SizedBox(height: 15),
                   ],
                   _sideButton(Icons.share, () {
                      branchIOController.initDeepLinkDataLiveStriming(
                        shareType: 3,
                        token: widget.token,
                        liveuserid: widget.liveUserId,
                        channelName: widget.channelName,
                        liveStrimingid: widget.liveStreamingId,
                        liveusername: userName,
                        liveuserimage: userProfile.value,
                        mongoId: widget.mongoId,
                        diamond: widget.userCoin,
                      );
                      branchIOController.generateLink();
                   }),
                ],
              ),
            ),
          ),

          // Reaction Overlay Layer
          ..._reactions,
          if (_activeGiftAnimation != null) _activeGiftAnimation!,
          if (isGiftShowing) renderGiftOverlay(),
        ],
      ),
    );
  }

  Widget _getSeat(int index) {
    var seatData = seats.length > index ? seats[index] : {"userId": null, "agoraUID": null, "name": null, "profileImage": null, "isMuted": false, "isLocked": false};
    return SeatWidgetView(
      key: ValueKey('seat_$index'),
      index: index,
      seat: seatData,
      engine: _engine,
      mongoId: widget.mongoId,
      clientRole: widget.clientRole,
      onInvite: _showViewerList,
      onTakeMic: (idx) => _joinDirectSeat(idx),
      onLeaveMic: (idx) => _leaveCurrentSeat(idx),
      onLongPress: (idx) => _toggleSeatLock(idx),
      isSpeaking: _isSeatSpeaking(seatData),
    );
  }

  Widget _infinityRow(int seatIndexA, int seatIndexB) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _infinityShape(seatIndexA),
        _infinityShape(seatIndexB),
      ],
    );
  }

  Widget _infinityShape(int startIndex) {
    return SizedBox(
      width: 170,
      height: 90,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(160, 80),
            painter: InfinityPainter(),
          ),
          // Positioning seats exactly in the loop centers
          Positioned(
            left: 12,
            child: _getSeat(startIndex),
          ),
          Positioned(
            right: 12,
            child: _getSeat(startIndex + 1),
          ),
        ],
      ),
    );
  }
  Widget _actionButtonHeader(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 20),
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
                    CachedNetworkImage(imageUrl: gift, height: 160),
                    const SizedBox(height: 10),
                    Text(
                      "x$giftCount",
                      style: TextStyle(
                          color: ThemeColor.white,
                          fontSize: 48,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          shadows: [Shadow(color: Colors.pink, blurRadius: 10)]),
                    ),
                    Text(
                      senderUserName,
                      style: TextStyle(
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

  Widget _sideButton(IconData icon, VoidCallback onTap, {Color? color}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 48, width: 48,
        decoration: BoxDecoration(
          color: color ?? ThemeColor.black54, 
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
          boxShadow: [
             BoxShadow(color: ThemeColor.black26, blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: ThemeColor.white, size: 24),
      ),
    );
  }

  Widget renderBottomUI() {
    bool isSeated = seats.any((s) => s['userId'] == userID) || widget.clientRole == ClientRoleType.clientRoleBroadcaster;
    
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 15, left: 15, right: 15), // Reduced from 55 to 15
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dummyCommentList.isNotEmpty) commentList(),
          if (dummyCommentList.isNotEmpty) const SizedBox(height: 10),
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
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: TextField(
                        controller: textEditingController,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                        decoration: InputDecoration(
                          hintText: "Say something...",
                          hintStyle: const TextStyle(color: Colors.white60),
                          border: InputBorder.none,
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.send, color: ThemeColor.pink),
                            onPressed: () {
                              if (textEditingController.text.trim().isNotEmpty) {
                                liveStreamingSocket.emit("comment", {
                                  "liveStreamingId": widget.liveStreamingId,
                                  "message": textEditingController.text.trim(),
                                  "user": userName,
                                  "image": userProfile.value,
                                  "userID": userID,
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
                _bottomButton(Icons.card_giftcard, ThemeColor.pink.withOpacity(0.9), () {
                  Get.bottomSheet(barrierColor: Colors.transparent, isScrollControlled: true, giftsheet());
                }),
                const SizedBox(width: 6),
                _bottomButton(Icons.favorite, Colors.redAccent.withOpacity(0.9), () {
                  liveStreamingSocket.emit("reaction", {
                    "liveRoom": widget.liveStreamingId,
                    "liveStreamingId": widget.liveStreamingId,
                    "emoji": "❤️",
                    "userID": userID,
                  });
                }),
              ],
              if (isSeated) ...[
                const SizedBox(width: 12),
                _bottomButton(Icons.emoji_emotions, Colors.orangeAccent.withOpacity(0.9), () {
                  _showEmojiPicker();
                }),
              ],
            ],
          ),
        ],
      ),
      ),
    );
  }




  void _showEmojiPicker() {
    final List<String> emojis = ["❤️", "🔥", "👏", "😂", "🚀", "👑", "🌹", "💎", "💯", "🎉", "🎈", "✨"];
    Get.bottomSheet(
      barrierColor: Colors.transparent,
      Container(
        height: 250,
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.black87,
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
                      liveStreamingSocket.emit("reaction", {
                        "liveRoom": widget.liveStreamingId,
                        "liveStreamingId": widget.liveStreamingId,
                        "emoji": emojis[index],
                        "userID": userID,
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

  Widget _bottomButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 38, width: 38,
        decoration: BoxDecoration(
          color: color, 
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
          boxShadow: [
             BoxShadow(color: ThemeColor.black26, blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Icon(icon, color: ThemeColor.white, size: 20),
      ),
    );
  }

  Widget commentList() {
    return SizedBox(
      height: 100, // Reduced from 120
      child: Obx(() => ListView.builder(
          reverse: true,
          padding: EdgeInsets.zero,
          itemCount: dummyCommentList.length,
          itemBuilder: (context, index) {
            var comment = dummyCommentList[dummyCommentList.length - 1 - index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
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
                                text: "${comment.user}",
                                style: TextStyle(
                                    color: ThemeColor.pink, fontWeight: FontWeight.bold, fontSize: 13, shadows: [Shadow(color: ThemeColor.black38, blurRadius: 2)])),
                            WidgetSpan(child: VerificationTick(totalViews: comment.totalViews, size: 14)),
                            const TextSpan(text: ": ", style: TextStyle(color: ThemeColor.pink, fontWeight: FontWeight.bold, fontSize: 13)),
                            TextSpan(text: comment.message, style: const TextStyle(color: ThemeColor.white, fontSize: 13)),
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
  void _showViewerList(int? seatIndex) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.only(top: 10),
        decoration: const BoxDecoration(color: Colors.black,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        height: Get.height * 0.6,
        child: Column(
          children: [
            Container(
              height: 5,
              width: 50,
              decoration: BoxDecoration(color: ThemeColor.white24, borderRadius: BorderRadius.circular(5)),
            ),
            const SizedBox(height: 15),
            Text("Invite to Stage", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: ThemeColor.white)),
            const Divider(),
            Expanded(
              child: Obx(() {
                var viewers = liveStreamingController.viewerList.where((u) => u['userId'] != userID).toList();
                if (viewers.isEmpty) {
                  return const Center(child: Text("No viewers to invite", style: TextStyle(color: ThemeColor.white54)));
                }
                return ListView.builder(
                  itemCount: viewers.length,
                  itemBuilder: (context, index) {
                    var user = viewers[index];
                    bool alreadyOnSeat = seats.any((s) => s['userId'] == user['userId']);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: NetworkImage(user['profileImage'] ?? ""),
                      ),
                      title: Text(user['name'] ?? "Unknown", style: TextStyle(color: ThemeColor.white)),
                      trailing: alreadyOnSeat
                          ? Text("On Stage", style: TextStyle(color: ThemeColor.white54))
                          : ElevatedButton(
                              onPressed: () {
                                liveStreamingSocket.emit("inviteSeat", {
                                  "userId": user['userId'],
                                  "name": userName,
                                  "seatIndex": seatIndex ?? seats.indexWhere((s) => s['userId'] == null),
                                });
                                Get.back();
                                Fluttertoast.showToast(msg: "Invitation sent to ${user['name']}");
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink),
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

  void _showInvitationDialog(String hostName) {
    Get.defaultDialog(
      title: "Stage Invitation",
      content: Text("Host $hostName has invited you to join the stage!"),
      textConfirm: "Accept",
      textCancel: "Decline",
      onConfirm: () async {
        int emptyIndex = seats.indexWhere((element) => element['userId'] == null);
        if (emptyIndex != -1) {
          await _engine?.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
          liveStreamingSocket.emit("joinSeat", {
            "mongoId": widget.mongoId,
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
        Get.back();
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
                              Fluttertoast.showToast(msg: "Gift sent successfully!");
                            } else {
                              Fluttertoast.showToast(msg: "Insufficient coins");
                            }
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.white.withOpacity(0.05)),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CachedNetworkImage(imageUrl: Constant.resolveImage(giftItem.image), height: 55),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AppMediaImage(AppImages.coinImages, height: 12),
                                    const SizedBox(width: 4),
                                    Text(
                                      "${giftItem.coin}",
                                      style: const TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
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
}

class HostSeatWidgetView extends StatelessWidget {
  final String? profileImage;
  const HostSeatWidgetView({super.key, this.profileImage});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.orange, Color(0xFFFFD700), Colors.amber],
            ),
            boxShadow: [
              BoxShadow(color: Colors.orange.withOpacity(0.5), blurRadius: 15, spreadRadius: 2),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 42,
              backgroundImage: (profileImage != null && profileImage!.isNotEmpty) ? NetworkImage(profileImage!) : null,
              backgroundColor: ThemeColor.white10,
              child: (profileImage == null || profileImage!.isEmpty) ? const Icon(Icons.person, color: ThemeColor.white54, size: 40) : null,
            ),
          )),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: ThemeColor.black45,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: ThemeColor.white10),
        ),
        child: const Text(
          "HOST",
          style: TextStyle(
            color: ThemeColor.white,
            fontWeight: FontWeight.w900,
            fontSize: 11,
            letterSpacing: 2,
          ),
        ),
      ),
    ]);
  }
}


class SeatWidgetView extends StatelessWidget {
  final int index;
  final dynamic seat;
  final RtcEngine? engine;
  final String mongoId;
  final ClientRoleType clientRole;
  final Function(int?) onInvite;
  final Function(int)? onTakeMic;
  final Function(int)? onLeaveMic;
  final Function(int)? onLongPress;
  final bool isSpeaking;

  const SeatWidgetView({
    super.key,
    required this.index,
    required this.seat,
    required this.engine,
    required this.mongoId,
    required this.clientRole,
    required this.onInvite,
    this.onTakeMic,
    this.onLeaveMic,
    this.onLongPress,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    bool isMe = seat['userId'] == userID;
    bool isEmpty = seat['userId'] == null;
    bool isLocked = seat['isLocked'] == true;
    bool isHost = clientRole == ClientRoleType.clientRoleBroadcaster;

    return GestureDetector(
      onTap: () {
        if (isLocked && !isHost) {
          Fluttertoast.showToast(msg: "This seat is locked by the host");
          return;
        }
        if (isEmpty) {
          // Bottom Sheet matching Image 1
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (ctx) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Option 1: Take the Mic (Image 1)
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onTakeMic != null) {
                        onTakeMic!(index);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      alignment: Alignment.center,
                      child: const Text(
                        "Take the Mic",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),

                  if (isHost) ...[
                    const Divider(height: 1, color: Color(0xFFEEEEEE)),
                    // Option 2: Lock the Mic / Unlock the Mic (Image 1)
                    InkWell(
                      onTap: () {
                        Navigator.pop(ctx);
                        if (onLongPress != null) {
                          onLongPress!(index);
                        }
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        alignment: Alignment.center,
                        child: Text(
                          isLocked ? "Unlock the Mic" : "Lock the Mic",
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 10),

                  // Option 3: Cancel (Image 1)
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        "Cancel",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        } else if (isMe) {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (ctx) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      if (onLeaveMic != null) {
                        onLeaveMic!(index);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      alignment: Alignment.center,
                      child: const Text(
                        "Leave the Mic",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: () => Navigator.pop(ctx),
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        "Cancel",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          );
        }
      },
      onLongPress: isHost ? () {
        if (onLongPress != null) onLongPress!(index);
      } : null,
      behavior: HitTestBehavior.opaque,
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                Container(
                  height: 70,
                  width: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.rectangle,
                    borderRadius: BorderRadius.circular(35), 
                    color: const Color(0xFF151525),
                    border: Border.all(
                      color: (!isEmpty && isSpeaking && seat['isMuted'] != true)
                          ? const Color(0xFF2979FF)
                          : (isMe ? ThemeColor.pink : (isLocked ? Colors.redAccent : Colors.white60)),
                      width: (!isEmpty && isSpeaking && seat['isMuted'] != true) || isMe ? 2.5 : 2.0,
                    ),
                    boxShadow: (!isEmpty && isSpeaking && seat['isMuted'] != true)
                        ? [BoxShadow(color: const Color(0xFF2979FF).withOpacity(0.65), blurRadius: 10, spreadRadius: 2)]
                        : (isMe
                            ? [BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 8)]
                            : (isLocked ? [BoxShadow(color: Colors.redAccent.withOpacity(0.4), blurRadius: 10)] : null)),
                  ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(35),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                        child: isLocked
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              key: ValueKey('lock_$index'),
                              children: [
                                const Icon(Icons.lock_rounded, color: Colors.redAccent, size: 24),
                                const Text("LOCKED", style: TextStyle(color: Colors.redAccent, fontSize: 6, fontWeight: FontWeight.bold)),
                              ],
                            )
                          : (isEmpty
                              ? Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  key: const ValueKey('join'),
                                  children: [
                                    Icon(Icons.person_add_rounded, color: ThemeColor.pink.withOpacity(0.8), size: 24),
                                    const SizedBox(height: 2),
                                    Text(
                                      clientRole == ClientRoleType.clientRoleBroadcaster ? "INVITE" : "JOIN",
                                      style: const TextStyle(color: ThemeColor.offwhite, fontSize: 8, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                )
                              : SVIPPendantWidget(
                                    imageUrl: seat['profileImage'] ?? "",
                                    level: int.parse((seat['level'] ?? 1).toString()),
                                    size: 64,
                                  )),
                      ),
                    ),
                ),
                if (!isEmpty && seat['isMuted'] == true)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.mic_off, color: Colors.white, size: 12),
                    ),
                  )
                else if (!isEmpty && isSpeaking)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2979FF),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2979FF).withOpacity(0.75),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.mic, color: Colors.white, size: 12),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            if (!isEmpty)
              SizedBox(
                width: 82,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      seat['name'] ?? "User",
                      style: const TextStyle(color: ThemeColor.white, fontSize: 10.5, fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        () {
                          final uq = (seat['uniqueId'] ?? "").toString().trim();
                          final uid = (seat['userId'] ?? "").toString().trim();
                          if (uq.isEmpty && uid.isEmpty) return "";
                          return "ID:${formatNumericId(uid, preferredNumeric: uq)}";
                        }(),
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 1,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}



  Widget placeholderLoader() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: ThemeColor.pink),
            const SizedBox(height: 20),
            Text("Initializing Stream...", style: TextStyle(color: ThemeColor.offwhite, fontSize: 16)),
          ],
        ),
      ),
    );
  }
class _ReactionItem extends StatefulWidget {
  final String emoji;
  const _ReactionItem({super.key, required this.emoji});
  @override
  State<_ReactionItem> createState() => _ReactionItemState();
}

class _ReactionItemState extends State<_ReactionItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _yAnimation;
  late Animation<double> _xAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _yAnimation = Tween<double>(begin: 0, end: -600).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    
    // Wider horizontal spread (-150 to +150)
    final random = math.Random();
    double endX = (random.nextDouble() * 300) - 150; 
    
    _xAnimation = Tween<double>(begin: 0, end: endX).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _controller, curve: const Interval(0.6, 1.0)));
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
          left: (MediaQuery.of(context).size.width / 2 - 25) + _xAnimation.value,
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
    path.cubicTo(centerX + width / 2, centerY - height / 2, centerX + width, centerY + height / 4, centerX, centerY + height);
    path.cubicTo(centerX - width, centerY + height / 4, centerX - width / 2, centerY - height / 2, centerX, centerY + height / 4);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class InfinityPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    Paint paint = Paint()
      ..color = Colors.blueAccent.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    double centerX = size.width / 2;
    double centerY = size.height / 2;
    double radius = 35;

    Path path = Path();
    // Start at center
    path.moveTo(centerX, centerY);
    
    // Right loop
    path.cubicTo(
      centerX + radius, centerY - radius * 1.5, 
      centerX + radius * 2.5, centerY - radius * 1.5, 
      centerX + radius * 2.5, centerY
    );
    path.cubicTo(
      centerX + radius * 2.5, centerY + radius * 1.5, 
      centerX + radius, centerY + radius * 1.5, 
      centerX, centerY
    );

    // Left loop
    path.cubicTo(
      centerX - radius, centerY - radius * 1.5, 
      centerX - radius * 2.5, centerY - radius * 1.5, 
      centerX - radius * 2.5, centerY
    );
    path.cubicTo(
      centerX - radius * 2.5, centerY + radius * 1.5, 
      centerX - radius, centerY + radius * 1.5, 
      centerX, centerY
    );
    
    canvas.drawPath(path, paint);
    
    // Add a subtle glow
    canvas.drawPath(path, Paint()
      ..color = Colors.blueAccent.withOpacity(0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
