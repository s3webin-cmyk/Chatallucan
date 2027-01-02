import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' as math;

import 'package:agora_rtc_engine/agora_rtc_engine.dart' hide Rect;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Live_User_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Refill_coin.dart';
import 'dart:ui' as ui;
import 'GraphicalGameIcon.dart';
import 'LuxuryGiftSheet.dart';
import 'LuxuryEmojiSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'AudioLiveScreen.dart';
import 'VideoRoomScreen.dart';
import 'RoomModeBottomSheet.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';

class TruthDareAudioScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final String liveHostId;
  final String liveRoomId;
  final ClientRoleType clientRole;
  final String mongoID;
  final String? liveHostName;
  final String? liveHostImage;
  final String? adminId;
  final String? adminName;
  final String? adminImage;
  final String? roomTitle;

  const TruthDareAudioScreen({
    super.key,
    required this.token,
    required this.liveRoomId,
    required this.clientRole,
    required this.channelName,
    required this.liveHostId,
    required this.mongoID,
    this.liveHostName,
    this.liveHostImage,
    this.adminId,
    this.adminName,
    this.adminImage,
    this.roomTitle,
  });

  /// Safely parses `"gift"` socket events emitted either as a `[gift, sender, receiver]` List
  /// or as a Map (e.g. `{ userId, userName, giftImage }`). Returns null if empty/invalid.
  static Map<String, dynamic>? parseTruthDareGiftPayload(dynamic data) {
    if (data == null) return null;
    Map<String, dynamic> giftMap = {};
    Map<String, dynamic> senderMap = {};
    if (data is List && data.isNotEmpty) {
      if (data[0] is Map) giftMap = Map<String, dynamic>.from(data[0] as Map);
      if (data.length > 1 && data[1] is Map) {
        senderMap = Map<String, dynamic>.from(data[1] as Map);
      }
    } else if (data is Map) {
      giftMap = Map<String, dynamic>.from(data);
    } else {
      return null;
    }
    if (giftMap.isEmpty && senderMap.isEmpty) return null;

    final int coin = int.tryParse((giftMap['coin'] ?? giftMap['diamonds'] ?? 0).toString()) ?? 0;
    final int count = int.tryParse((giftMap['count'] ?? 1).toString()) ?? 1;
    final String senderUserName = (giftMap['senderUserName'] ??
            giftMap['userName'] ??
            senderMap['name'] ??
            'Player')
        .toString();
    final String senderUserId = (giftMap['senderUserId'] ??
            giftMap['userId'] ??
            senderMap['_id'] ??
            '')
        .toString();
    final dynamic giftNested = giftMap['gift'];
    final String giftImage = (giftNested is Map
            ? (giftNested['image'] ?? '')
            : (giftMap['giftImage'] ?? giftMap['image'] ?? ''))
        .toString();
    final String giftName = (giftNested is Map ? (giftNested['name'] ?? 'Gift') : 'Gift').toString();
    final String animationUrl = (giftNested is Map ? (giftNested['animation'] ?? '') : '').toString();
    final String animationType = (giftNested is Map ? (giftNested['animationType'] ?? 'none') : 'none').toString();
    final String animationStyle = (giftNested is Map ? (giftNested['animationStyle'] ?? 'pulse_aura') : 'pulse_aura').toString();
    final String senderImage = (giftMap['senderUserImage'] ?? senderMap['profileImage'] ?? '').toString();
    final String recipientName = (giftMap['receiverUserName'] ?? 'Player').toString();

    return {
      'coin': coin,
      'count': count,
      'totalDiamonds': coin * count,
      'senderUserName': senderUserName,
      'senderUserId': senderUserId,
      'senderImage': senderImage,
      'recipientName': recipientName,
      'giftName': giftName,
      'giftImage': giftImage.isNotEmpty ? giftImage : 'Images/IconsImage/gift.png',
      'animationUrl': animationUrl,
      'animationType': animationType,
      'animationStyle': animationStyle,
    };
  }

  @override
  State<TruthDareAudioScreen> createState() => _TruthDareAudioScreenState();
}

class _TruthDareAudioScreenState extends State<TruthDareAudioScreen> with TickerProviderStateMixin {
  RtcEngine? _engine;
  bool _hasCreatedEngine = false;
  io.Socket? _mySocket;
  bool _isEngineInitialized = false;
  bool muted = false;

  LiveUsercontroller liveUserController = Get.put(LiveUsercontroller());
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());

  // 10 Seats for Truth & Dare
  List<Map<String, dynamic>> seats = List.generate(10, (index) => {
    "userId": null, "agoraUID": null, "name": null, "isMuted": false, "profile": null
  });

  int get occupiedSeatsCount => seats.where((s) => s["userId"] != null && s["userId"].toString().isNotEmpty).length;

  bool isSpinning = false;
  int pointedSeat1 = -1;
  int pointedSeat2 = -1;
  late AnimationController _spinController;
  late AnimationController _auraController;
  late Animation<double> _spinAnimation;
  double _bottleAngle = 0.0;

  List<String> truthQuestions = [
    "What is the biggest secret you have never told anyone?",
    "Who in this room would you choose to go on a date with?",
    "What is the most embarrassing thing that happened to you recently?",
    "If you could trade lives with anyone in this room, who would it be?",
    "What is your biggest fear or relationship red flag?",
  ];

  List<String> dareChallenges = [
    "Sing 15 seconds of your favorite song live on mic!",
    "Say 3 genuine compliments to the room host!",
    "Tell a funny joke or imitate a celebrity voice on mic!",
    "Confess your love to anyone in the chat in a dramatic voice!",
    "Make an animal sound loudly for 5 seconds on mic!",
  ];

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(vsync: this, duration: const Duration(milliseconds: 3400));
    _auraController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _spinAnimation = AlwaysStoppedAnimation<double>(_bottleAngle);
    _initAgora();
    _initSocket();
    _fetchTruthDarePrompts();

    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
      seats[0] = {
        "userId": userID,
        "agoraUID": null,
        "name": userName,
        "profile": userProfile.value,
        "isMuted": false
      };
    }
  }

  Future<void> _initAgora() async {
    try {
      final eng = await createAndInitAgoraEngine(appId, channelId: widget.channelName);
      _engine = eng;
      _hasCreatedEngine = true;
      await eng.enableAudio();
      await eng.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
      await eng.setClientRole(role: widget.clientRole);
      await enableAgoraSpeakerphone(eng);

      eng.registerEventHandler(RtcEngineEventHandler(
        onJoinChannelSuccess: (connection, elapsed) {
          enableAgoraSpeakerphone(eng);
        },
        onUserJoined: (connection, uid, elapsed) {
          // Find empty seat
        },
        onUserOffline: (connection, uid, reason) {
          // Clear seat
        },
      ));

      await eng.joinChannel(
        token: widget.token == "null" ? "" : widget.token,
        channelId: widget.channelName,
        uid: 0,
        options: const ChannelMediaOptions(),
      );
      await enableAgoraSpeakerphone(eng);
      registerActiveAgoraChannel(eng, widget.channelName);
      if (mounted) {
        setState(() => _isEngineInitialized = true);
      }
    } catch (e) {
      log("TruthDareAudioScreen _initAgora error: $e");
      if (mounted) {
        setState(() => _isEngineInitialized = true);
      }
    }
  }

  void _initSocket() {
    var obj = json.encode({
      "liveUserRoom": widget.liveHostId,
      "liveRoom": widget.liveRoomId,
      "mongoId": widget.mongoID,
      "showUserRoom": userID,
    });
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

    for (final ev in [
      "comment",
      "truthDareJoin",
      "truthDareLeaveSeat",
      "truthDareStartSpin",
      "truthDareResult",
      "truthDareCompleteDare",
      "kickUser",
      "reaction",
      "gift",
      "liveGift",
      "giftRejected",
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

    s.onConnect((_) {
      s.emit("addView", {
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
      });
    });

    s.on("truthDareJoin", (data) {
      if (!mounted || data is! Map) return;
      final seatIndex = int.tryParse((data['seatIndex'] ?? -1).toString()) ?? -1;
      if (seatIndex < 0 || seatIndex >= seats.length) return;
      setState(() {
        seats[seatIndex] = {
          "userId": data['userId'],
          "agoraUID": data['agoraUID'],
          "name": data['name'],
          "profile": data['profile'],
          "isMuted": false
        };
      });
    });

    s.on("truthDareLeaveSeat", (data) {
      if (!mounted || data is! Map) return;
      final seatIndex = int.tryParse((data['seatIndex'] ?? -1).toString()) ?? -1;
      if (seatIndex >= 0 && seatIndex < seats.length) {
        setState(() {
          seats[seatIndex] = {
            "userId": null, "agoraUID": null, "name": null, "isMuted": false, "profile": null
          };
        });
      }
    });

    s.on("truthDareStartSpin", (data) {
      if (!mounted) return;
      final List<dynamic> occ = (data is Map && data['occupiedSeats'] is List) ? data['occupiedSeats'] : [];
      int? target;
      if (data is Map && data['targetSeat'] != null) {
        target = int.tryParse(data['targetSeat'].toString());
      } else if (occ.isNotEmpty) {
        target = int.tryParse(occ.first.toString());
      }
      _startSpinning(targetSeat: target);
    });

    s.on("truthDareResult", (data) {
      if (!mounted || data is! Map) return;
      final s1 = int.tryParse((data['seat1'] ?? -1).toString()) ?? -1;
      final s2 = int.tryParse((data['seat2'] ?? -1).toString()) ?? -1;
      setState(() {
        pointedSeat1 = s1;
        pointedSeat2 = s2;
        if (s1 >= 0) {
          _bottleAngle = _seatAngleRad(s1);
          _spinAnimation = AlwaysStoppedAnimation<double>(_bottleAngle);
        }
      });
      if (!isSpinning) {
        _showTruthDareDialog();
      }
    });

    s.on("truthDareCompleteDare", (data) {
      if (!mounted) return;
      _showGiftAnimation("Images/IconsImage/gift.png");
      final mapData = data is Map ? data : const {};
      final diamonds = int.tryParse((mapData['diamonds'] ?? 0).toString()) ?? 0;
      final player = (mapData['userName'] ?? 'Player').toString();
      Fluttertoast.showToast(
        msg: diamonds > 0
            ? "🎉 $player completed the Dare and earned $diamonds Diamonds!"
            : "🎉 $player completed the Dare!",
        backgroundColor: Colors.purple.shade900,
        textColor: Colors.amberAccent,
      );
    });

    s.on("kickUser", (data) {
      if (!mounted || data is! Map) return;
      if (data['userId']?.toString() == userID) {
        Fluttertoast.showToast(msg: "You have been kicked from the room.");
        Get.back();
      }
    });

    s.on("comment", (data) {
      if (mounted && data is Map) {
        final cUser = (data["user"] ?? "").toString().trim();
        if (cUser.isEmpty || cUser.toLowerCase() == "system") return;
        final msgId = (data["msgId"] ?? data["clientMsgId"] ?? "").toString();
        if (msgId.isNotEmpty && dummyCommentList.any((c) => c.msgId == msgId)) return;
        setState(() {
          dummyCommentList.insert(0, HostComment(
            image: (data["image"] ?? "").toString(),
            user: cUser,
            message: (data["message"] ?? "").toString(),
            userID: (data["userID"] ?? "").toString(),
            totalViews: int.tryParse((data["totalViews"] ?? 0).toString()) ?? 0,
            level: data["level"] ?? 1,
            vipLevel: int.tryParse((data["vipLevel"] ?? 0).toString()) ?? 0,
            chatBubble: (data["chatBubble"] ?? "").toString(),
            msgId: msgId,
          ));
        });
      }
    });

    s.on("reaction", (data) {
      if (mounted && data is Map && data["liveRoom"] == widget.liveRoomId) {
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
      final parsed = TruthDareAudioScreen.parseTruthDareGiftPayload(data);
      if (parsed == null) return;
      final int totalDiamonds = parsed['totalDiamonds'] as int;
      final int count = parsed['count'] as int;
      final String senderUserName = parsed['senderUserName'] as String;
      final String senderUserId = parsed['senderUserId'] as String;
      final String giftImage = parsed['giftImage'] as String;
      final String senderImage = (parsed['senderImage'] ?? '').toString();
      final String recipientName = (parsed['recipientName'] ?? 'Player').toString();
      final String giftName = (parsed['giftName'] ?? 'Gift').toString();
      final String animUrl = (parsed['animationUrl'] ?? '').toString();
      final String animType = (parsed['animationType'] ?? 'none').toString();
      final String animStyle = (parsed['animationStyle'] ?? 'pulse_aura').toString();

      if (senderUserId == userID) {
        _pendingGiftCoinDeduction = 0;
      }

      setState(() {
        dummyCommentList.add(HostComment(
          image: giftImage,
          user: senderUserName,
          message: totalDiamonds > 0
              ? "Sent $count gift - $totalDiamonds coins received 💎"
              : "Completed Dare gift 🎉",
          userID: senderUserId,
          totalViews: 0,
        ));
        _activeGiftAnimation = GiftAnimationOverlay(
          senderName: senderUserName,
          senderImage: senderImage,
          recipientName: recipientName,
          giftName: giftName,
          giftImage: giftImage,
          animationUrl: animUrl,
          animationType: animType,
          animationStyle: animStyle,
          isAsset: giftImage.startsWith("Images/") || giftImage.startsWith("assets/"),
          multiplier: count,
          onDismiss: () {
            if (mounted) setState(() => _activeGiftAnimation = null);
          },
        );
      });
    }

    s.on("gift", handleIncomingGift);
    s.on("liveGift", handleIncomingGift);

    s.connect();
  }

  final List<Widget> _reactions = [];
  final List<Widget> _giftAnimations = [];
  Widget? _activeGiftAnimation;
  int _pendingGiftCoinDeduction = 0;

  void _showReaction(String emoji) {
    if (!mounted) return;
    final rKey = UniqueKey();
    setState(() {
      _reactions.add(
        _ReactionItem(
          key: rKey,
          emoji: emoji,
          onComplete: () {
            if (mounted) {
              setState(() {
                _reactions.removeWhere((element) => element.key == rKey);
              });
            }
          },
        ),
      );
    });
  }

  void _showGiftAnimation(String giftImage) {
    if (!mounted) return;
    final gKey = UniqueKey();
    setState(() {
      _giftAnimations.add(
        _GiftAnimationItem(
          key: gKey,
          giftImage: giftImage,
          onComplete: () {
            if (mounted) {
              setState(() {
                _giftAnimations.removeWhere((element) => element.key == gKey);
              });
            }
          },
        ),
      );
    });
  }

  double _seatAngleRad(int seatIndex) {
    final double angleDeg = -126.0 + (seatIndex * 36.0);
    // Bottle neck points upright (-90 deg); rotate clockwise to reach seat angleDeg
    return (angleDeg + 90.0) * math.pi / 180.0;
  }

  void _startSpinning({int? targetSeat}) {
    if (isSpinning) return;
    final List<int> occupied = [];
    for (int i = 0; i < seats.length; i++) {
      if (seats[i]["userId"] != null) occupied.add(i);
    }
    final int resolvedTarget = (targetSeat != null && targetSeat >= 0 && targetSeat < 10)
        ? targetSeat
        : (occupied.isNotEmpty
            ? occupied[math.Random().nextInt(occupied.length)]
            : math.Random().nextInt(10));

    final double baseTarget = _seatAngleRad(resolvedTarget);
    // Keep advancing monotonically by 6 full spins + shortest forward delta to target
    double normalizedCurrent = _bottleAngle % (math.pi * 2);
    if (normalizedCurrent < 0) normalizedCurrent += math.pi * 2;
    double normalizedTarget = baseTarget % (math.pi * 2);
    if (normalizedTarget < 0) normalizedTarget += math.pi * 2;
    double delta = normalizedTarget - normalizedCurrent;
    if (delta <= 0) delta += math.pi * 2;
    final double endAngle = _bottleAngle + (math.pi * 12) + delta;

    setState(() {
      isSpinning = true;
      pointedSeat1 = -1;
      pointedSeat2 = -1;
    });

    _spinAnimation = Tween<double>(begin: _bottleAngle, end: endAngle).animate(
      CurvedAnimation(parent: _spinController, curve: Curves.easeOutQuart),
    );
    _spinController.forward(from: 0).then((_) {
      if (!mounted) return;
      setState(() {
        isSpinning = false;
        _bottleAngle = endAngle % (math.pi * 2);
        if (pointedSeat1 == -1 && occupied.isNotEmpty) {
          pointedSeat1 = resolvedTarget;
        }
      });
      if (pointedSeat1 != -1) {
        _showTruthDareDialog();
      }
    });
  }

  Future<void> _claimDareReward() async {
    try {
      _mySocket?.emit("truthDareCompleteDare", {
        "liveRoom": widget.liveRoomId,
        "userId": userID,
        "userName": userName,
        "diamonds": 0,
      });
      _showGiftAnimation("Images/IconsImage/gift.png");
      Fluttertoast.showToast(msg: "Dare Completed! 🎉");
    } catch (e) {
      log("Error completing dare: $e");
    }
  }

  Future<void> _fetchTruthDarePrompts() async {
    try {
      final token = (getstorage.read("authToken") ?? "").toString().trim();
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}reward/getTruthDarePrompts"),
        headers: {
          "key": Constant.SECRET_KEY,
          if (token.isNotEmpty) "Authorization": "Bearer $token",
        },
      );
      final data = jsonDecode(response.body);
      if (data['status'] == true && data['data'] != null) {
        if (data['data']['truths'] is List && (data['data']['truths'] as List).isNotEmpty) {
          setState(() {
            truthQuestions = List<String>.from(data['data']['truths']);
          });
        }
        if (data['data']['dares'] is List && (data['data']['dares'] as List).isNotEmpty) {
          setState(() {
            dareChallenges = List<String>.from(data['data']['dares']);
          });
        }
      }
    } catch (e) {
      log("Error fetching dynamic prompts: $e");
    }
  }

  void _showTruthDareDialog() {
    if (pointedSeat1 == -1) return;
    String selectedUserId = seats[pointedSeat1]["userId"] ?? "";
    String selectedName = seats[pointedSeat1]["name"] ?? "Player ${pointedSeat1 + 1}";
    bool isSelf = (selectedUserId == userID);

    int randTruth = truthQuestions.isNotEmpty ? math.Random().nextInt(truthQuestions.length) : 0;
    int randDare = dareChallenges.isNotEmpty ? math.Random().nextInt(dareChallenges.length) : 0;

    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2C0B4D), Color(0xFF150428)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD700), width: 1.8),
            boxShadow: [
              BoxShadow(
                color: Colors.purpleAccent.withOpacity(0.5),
                blurRadius: 25,
                spreadRadius: 3,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFFFF007F), Color(0xFF7928CA)]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  "TURNTABLE RESULT",
                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900, letterSpacing: 1.2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "🎯 $selectedName",
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                "Has been chosen by the wheel of fortune!",
                style: TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 20),
              if (isSelf) ...[
                const Text(
                  "CHOOSE YOUR FATE:",
                  style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          if (Navigator.of(context, rootNavigator: true).canPop()) {
                            Navigator.of(context, rootNavigator: true).pop();
                          }
                          _showTaskDialog(
                            title: "TRUTH",
                            task: truthQuestions[randTruth],
                            isDare: false,
                            targetUser: selectedName,
                          );
                        },
                        child: const Text("TRUTH 💬", style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF1744),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () {
                          if (Navigator.of(context, rootNavigator: true).canPop()) {
                            Navigator.of(context, rootNavigator: true).pop();
                          }
                          _showTaskDialog(
                            title: "DARE",
                            task: dareChallenges[randDare],
                            isDare: true,
                            targetUser: selectedName,
                          );
                        },
                        child: const Text("DARE ⚡", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    "$selectedName is choosing Truth or Dare! Listen carefully on the mic...",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => Get.back(),
                  child: const Text("Got it", style: TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showTaskDialog({
    required String title,
    required String task,
    required bool isDare,
    required String targetUser,
  }) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2C0B4D), Color(0xFF150428)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: isDare ? const Color(0xFFFF1744) : const Color(0xFF00E5FF), width: 1.8),
            boxShadow: [
              BoxShadow(
                color: (isDare ? Colors.redAccent : Colors.cyanAccent).withOpacity(0.4),
                blurRadius: 25,
                spreadRadius: 3,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isDare ? "⚡ DARE CHALLENGE" : "💬 TRUTH QUESTION",
                style: TextStyle(
                  color: isDare ? const Color(0xFFFF5252) : const Color(0xFF00E5FF),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Text(
                  task,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600, height: 1.4),
                ),
              ),
              const SizedBox(height: 20),
              if (isDare)
                ElevatedButton.icon(
                  icon: const Icon(Icons.card_giftcard, color: Colors.black),
                  label: const Text("Complete Dare & Claim Gift (+50 💎)", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFD700),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  onPressed: () {
                    Get.back();
                    _claimDareReward();
                  },
                )
              else
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00E5FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  onPressed: () => Get.back(),
                  child: const Text("I Answered on Mic", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showRulesDialog() {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2C0B4D), Color(0xFF150428)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFFFD700), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "📜 TRUTH & DARE RULES",
                style: TextStyle(color: Color(0xFFFFD700), fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              const Text(
                "1. Take a Seat: Tap any empty numbered seat around the turntable or tap 'Take Mic' to join the game.\n\n"
                "2. Waiting State: The wheel displays 'Waiting' until players take seats.\n\n"
                "3. Turntable Spin: Tap 'Spin' to spin the wheel of fortune. Each turn picks one player.\n\n"
                "4. Truth or Dare: The chosen player chooses Truth or Dare.\n\n"
                "5. Earn Real Gifts: Successfully complete your Dare on mic to claim real Diamond gifts directly credited to your wallet balance!",
                style: TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.5),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFD700),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                ),
                onPressed: () => Get.back(),
                child: const Text("Got It", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSeatSelfOptions(int index) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Color(0xFF1E0E35),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Seat ${index + 1} Options", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            ListTile(
              leading: Icon(muted ? Icons.mic_off : Icons.mic, color: Colors.amberAccent),
              title: Text(muted ? "Unmute Mic" : "Mute Mic", style: const TextStyle(color: Colors.white)),
              onTap: () {
                Get.back();
                setState(() => muted = !muted);
                _engine?.muteLocalAudioStream(muted);
                seats[index]["isMuted"] = muted;
              },
            ),
            ListTile(
              leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
              title: const Text("Leave Seat", style: TextStyle(color: Colors.redAccent)),
              onTap: () {
                Get.back();
                _mySocket?.emit("truthDareLeaveSeat", {
                  "liveRoom": widget.liveRoomId,
                  "seatIndex": index,
                  "userId": userID,
                });
                setState(() {
                  seats[index] = {
                    "userId": null, "agoraUID": null, "name": null, "isMuted": false, "profile": null
                  };
                });
                Fluttertoast.showToast(msg: "You left Seat ${index + 1}");
              },
            ),
          ],
        ),
      ),
    );
  }

  void _joinSeat(int index) {
    if (seats.any((s) => s["userId"] == userID)) {
      Fluttertoast.showToast(msg: "You are already seated!");
      return;
    }
    _mySocket?.emit("truthDareJoin", {
      "liveRoom": widget.liveRoomId,
      "seatIndex": index,
      "userId": userID,
      "name": userName.isNotEmpty ? userName : "Player ${index + 1}",
      "profile": userProfile.value,
    });
    setState(() {
      seats[index] = {
        "userId": userID,
        "name": userName.isNotEmpty ? userName : "Player ${index + 1}",
        "profile": userProfile.value,
        "isMuted": false,
      };
    });
    Fluttertoast.showToast(msg: "You joined Seat ${index + 1}!");
  }

  void _takeMic() {
    int emptyIdx = seats.indexWhere((s) => s["userId"] == null);
    if (emptyIdx == -1) {
      Fluttertoast.showToast(msg: "All 10 seats are occupied!");
      return;
    }
    _joinSeat(emptyIdx);
  }

  @override
  void dispose() {
    _spinController.dispose();
    _auraController.dispose();
    final s = _mySocket;
    if (s != null) {
      try {
        final mySeatIdx = seats.indexWhere((st) => st["userId"] != null && st["userId"].toString() == userID);
        if (mySeatIdx != -1) {
          s.emit("truthDareLeaveSeat", {
            "liveRoom": widget.liveRoomId,
            "seatIndex": mySeatIdx,
            "userId": userID,
          });
        }
        s.emit("lessView", {
          "liveStreamingId": widget.liveRoomId,
          "mongoId": widget.mongoID,
          "userId": userID,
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.of(context).size.width;
    final double tableSize = math.min(screenW * 0.88, 336.0);
    final double seatOrbitRx = tableSize * 0.48;
    final double seatOrbitRy = tableSize * 0.50;

    return Scaffold(
      backgroundColor: const Color(0xFF140726),
      body: Stack(
        children: [
          // Luxury neon club lounge backdrop (replaces plain graph grid)
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _auraController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _LuxuryStageBackdropPainter(pulse: _auraController.value),
                );
              },
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                _buildSubHeader(),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Enlarged Turntable + Spinning Bottle
                      _buildTurntable(tableSize),

                      // 10 Larger Seats placed cleanly on wider orbit
                      ...List.generate(
                        10,
                        (index) => _buildSeat(index, rx: seatOrbitRx, ry: seatOrbitRy),
                      ),
                    ],
                  ),
                ),
                
                // Emojis and Gift animations over everything
                ..._reactions,
                ..._giftAnimations,
                if (_activeGiftAnimation != null) _activeGiftAnimation!,
                
                // Chat List Overlay
                Obx(() => dummyCommentList.isNotEmpty
                  ? Container(
                      height: 150,
                      width: MediaQuery.of(context).size.width,
                      padding: const EdgeInsets.only(left: 10, right: 80),
                      alignment: Alignment.centerLeft,
                      child: ListView.builder(
                        itemCount: dummyCommentList.length,
                        physics: const BouncingScrollPhysics(),
                        itemBuilder: (context, index) {
                          var comment = dummyCommentList[index];
                          final bubbleSpec = ChatBubbleStyle.resolve(comment.chatBubble);
                          final customDeco = bubbleSpec != null
                              ? ChatBubbleStyle.roomDecoration(comment.chatBubble)
                              : BoxDecoration(
                                  color: Colors.purple.shade900.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.purpleAccent.withOpacity(0.4)),
                                );
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: customDeco,
                              child: RichText(
                                text: TextSpan(
                                  children: [
                                    if (bubbleSpec != null && bubbleSpec.badge.isNotEmpty)
                                      TextSpan(text: "${bubbleSpec.badge} ", style: const TextStyle(fontSize: 12)),
                                    TextSpan(text: "@${comment.user} ", style: TextStyle(color: bubbleSpec?.senderColor ?? Colors.yellowAccent, fontWeight: FontWeight.bold, fontSize: 13)),
                                    TextSpan(text: comment.message ?? "", style: TextStyle(color: bubbleSpec?.textColor ?? Colors.white, fontSize: 13)),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
                ),
                _renderBottomUI(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      child: Column(
        children: [
          const Text(
            "TRUTH & DARE",
            style: TextStyle(
              color: Colors.white24,
              fontSize: 26,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              // Host Profile with dynamic VIP frame + Plus badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AvatarFrameWidget(
                    imageUrl: userProfile.value.isNotEmpty
                        ? Constant.resolveImage(userProfile.value)
                        : null,
                    size: 38,
                    vipLevel: userVipLevel.value,
                    frameId: getstorage.read("currentFrame"),
                    placeholder: AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                  ),
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Color(0xFF9C27B0),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.add, color: Colors.white, size: 12),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              // Host Name & ID
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    userName.isNotEmpty ? userName : (widget.channelName.isNotEmpty ? widget.channelName : "Live Host"),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    "ID: ${formatNumericId(widget.liveRoomId.isNotEmpty ? widget.liveRoomId : widget.mongoID, preferredNumeric: userUniqueId)}",
                    style: const TextStyle(color: Colors.white60, fontSize: 10),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              // Follow the room pill button (Hidden from room host)
              if (widget.liveHostId.toString().trim() != userID.toString().trim())
                GestureDetector(
                  onTap: () async {
                    try {
                      await FollowRequestServices().followRequestServices(widget.liveHostId);
                    } catch (_) {}
                    Fluttertoast.showToast(msg: "Following the room!");
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B1FA2),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(color: const Color(0xFF7B1FA2).withOpacity(0.5), blurRadius: 6),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.add, color: Colors.white, size: 13),
                        SizedBox(width: 3),
                        Text(
                          "Follow the room",
                          style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              // Viewers Row
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.remove_red_eye_rounded, color: Colors.white70, size: 14),
                    const SizedBox(width: 4),
                    Obx(
                      () => Text(
                        liveStreamingController.viewerList.isNotEmpty
                            ? liveStreamingController.viewerList.length.toString()
                            : "1",
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.share, color: Colors.white70, size: 20),
                onPressed: () {},
              ),
              IconButton(
                icon: const Icon(Icons.more_vert, color: Colors.white70, size: 20),
                onPressed: _showMenuBottomSheet,
              ),
              IconButton(
                icon: const Icon(Icons.power_settings_new, color: Color(0xFFFF5252), size: 22),
                onPressed: _handleExit,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // ? Rules pill button
          GestureDetector(
            onTap: _showRulesDialog,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24, width: 0.8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.help_outline_rounded, color: Colors.white70, size: 14),
                  SizedBox(width: 4),
                  Text("Rules", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
          // Star Points / Diamonds pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF4A148C).withOpacity(0.6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.purpleAccent.withOpacity(0.4), width: 0.8),
            ),
            child: Obx(
              () => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.diamond_outlined, color: Color(0xFF00E5FF), size: 13),
                  const SizedBox(width: 4),
                  Text(
                    "${userDiamond.value} 💎",
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          // 👥 Occupied Seats count pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.35),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24, width: 0.8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.people_alt_outlined, color: Colors.white70, size: 14),
                const SizedBox(width: 4),
                Text(
                  "$occupiedSeatsCount/10",
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _spinTurntable() {
    if (isSpinning) return;
    final List<int> occupied = [];
    for (int i = 0; i < seats.length; i++) {
      if (seats[i]["userId"] != null) occupied.add(i);
    }
    final int targetSeat = occupied.isNotEmpty
        ? occupied[math.Random().nextInt(occupied.length)]
        : math.Random().nextInt(10);
    _mySocket?.emit("truthDareStartSpin", {
      "liveRoom": widget.liveRoomId,
      "occupiedSeats": occupied,
      "targetSeat": targetSeat,
    });
    _startSpinning(targetSeat: targetSeat);
  }

  Widget _buildTurntable(double tableSize) {
    final bool isReadyToSpin = occupiedSeatsCount >= 1 || widget.clientRole == ClientRoleType.clientRoleBroadcaster;

    return GestureDetector(
      onTap: () {
        if (isSpinning) return;
        if (!isReadyToSpin) {
          Fluttertoast.showToast(msg: "Waiting for players to take a seat!");
          return;
        }
        _spinTurntable();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_spinController, _auraController]),
        builder: (context, _) {
          final double pulse = _auraController.value;
          final double angle = isSpinning ? _spinAnimation.value : _bottleAngle;

          return SizedBox(
            width: tableSize,
            height: tableSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Outer glowing turntable wheel + radial divisions
                Container(
                  width: tableSize,
                  height: tableSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [
                        Color(0xFF5E1B89),
                        Color(0xFF2D0A4E),
                        Color(0xFF120324),
                      ],
                      stops: [0.22, 0.72, 1.0],
                    ),
                    border: Border.all(
                      color: Color.lerp(const Color(0xFFE040FB), const Color(0xFF00E5FF), pulse)!.withOpacity(0.75),
                      width: 3.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFD500F9).withOpacity(0.28 + pulse * 0.16),
                        blurRadius: 34,
                        spreadRadius: 6,
                      ),
                      BoxShadow(
                        color: const Color(0xFF00E5FF).withOpacity(0.15 + (1 - pulse) * 0.12),
                        blurRadius: 22,
                      ),
                    ],
                  ),
                  child: CustomPaint(
                    painter: _TurntableRingPainter(
                      activeSeat: pointedSeat1,
                      pulse: pulse,
                    ),
                  ),
                ),

                // Inner glass disc pedestal
                Container(
                  width: tableSize * 0.46,
                  height: tableSize * 0.46,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        const Color(0xFF7B1FA2).withOpacity(0.55),
                        const Color(0xFF1A0736).withOpacity(0.92),
                      ],
                    ),
                    border: Border.all(color: Colors.amberAccent.withOpacity(0.55), width: 1.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purpleAccent.withOpacity(0.35),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),

                // Rotating spotlight cone + 3D Neon Glass Spin Bottle
                Transform.rotate(
                  angle: angle,
                  child: SizedBox(
                    width: tableSize * 0.72,
                    height: tableSize * 0.72,
                    child: CustomPaint(
                      painter: _SpinBottlePainter(
                        isSpinning: isSpinning,
                        pulse: pulse,
                      ),
                    ),
                  ),
                ),

                // Crisp status pill near bottom edge of bottle pedestal
                Positioned(
                  bottom: tableSize * 0.14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.62),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSpinning ? Colors.amberAccent : const Color(0xFF00E5FF).withOpacity(0.7),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      isSpinning
                          ? "Spinning..."
                          : (isReadyToSpin ? "Tap Bottle to Spin" : "Tap seat to join"),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSeat(int index, {double rx = 152.0, double ry = 166.0}) {
    // 10 seats spaced cleanly around the enlarged circular ring
    double angleDeg = -126.0 + (index * 36.0);
    double rad = angleDeg * math.pi / 180.0;
    double x = rx * math.cos(rad);
    double y = ry * math.sin(rad);

    var seat = seats[index];
    bool isOccupied = seat["userId"] != null;
    bool isPointed = (pointedSeat1 == index || pointedSeat2 == index);

    final List<String> seatBadges = [
      "1 💕", "2 😎", "3", "4", "5", "6", "7", "8", "9 🪄", "10"
    ];
    final List<Color> seatBadgeColors = [
      const Color(0xFFE91E63),
      const Color(0xFF2196F3),
      const Color(0xFF3F51B5),
      const Color(0xFF7B1FA2),
      const Color(0xFF009688),
      const Color(0xFF1E88E5),
      const Color(0xFF00BCD4),
      const Color(0xFFE040FB),
      const Color(0xFF3949AB),
      const Color(0xFF5C6BC0),
    ];

    String displayName = isOccupied
        ? (seat["name"] != null && seat["name"].toString().isNotEmpty ? seat["name"].toString() : "Player ${index + 1}")
        : "Join";

    return Transform.translate(
      offset: Offset(x, y),
      child: GestureDetector(
        onTap: () {
          if (!isOccupied) {
            _joinSeat(index);
          } else {
            if (seat["userId"] == userID) {
              _showSeatSelfOptions(index);
            } else {
              Get.to(() => SecondUserProfileView(userID: seat["userId"].toString()));
            }
          }
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (isPointed)
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD700).withOpacity(0.7),
                          blurRadius: 20,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                  ),
                // Enlarged Seat Circle with AvatarFrameWidget
                if (isOccupied)
                  AvatarFrameWidget(
                    imageUrl: Constant.resolveImage(seat["profile"]?.toString() ?? ""),
                    size: 56,
                    frameId: seat["currentFrame"] ?? seat["frame"] ?? (seat["userId"] == userID ? getstorage.read("currentFrame") : null),
                    placeholder: Container(
                      width: 56,
                      height: 56,
                      color: Colors.black54,
                      child: const Icon(Icons.person, color: Colors.white, size: 28),
                    ),
                  )
                else
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF4A1B70), Color(0xFF230A3D)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: isPointed
                            ? const Color(0xFFFFD700)
                            : Colors.purpleAccent.withOpacity(0.55),
                        width: isPointed ? 3.0 : 2.0,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: (isPointed ? const Color(0xFFFFD700) : const Color(0xFF7B1FA2)).withOpacity(0.35),
                          blurRadius: 12,
                          spreadRadius: isPointed ? 3 : 1,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Icon(
                        Icons.event_seat_rounded,
                        color: Colors.white.withOpacity(0.78),
                        size: 28,
                      ),
                    ),
                  ),
                // Number Badge
                Positioned(
                  top: -4,
                  left: -6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                    decoration: BoxDecoration(
                      color: seatBadgeColors[index % seatBadgeColors.length],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.white, width: 0.8),
                    ),
                    child: Text(
                      seatBadges[index % seatBadges.length],
                      style: const TextStyle(color: Colors.white, fontSize: 8.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                // Mic status
                if (isOccupied)
                  Positioned(
                    bottom: -2,
                    right: -2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: (seat["isMuted"] == true) ? Colors.red : const Color(0xFF00E676),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.2),
                      ),
                      child: Icon(
                        (seat["isMuted"] == true) ? Icons.mic_off : Icons.mic,
                        color: Colors.white,
                        size: 10,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 3),
            Container(
              constraints: const BoxConstraints(maxWidth: 64),
              child: Text(
                displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isPointed ? const Color(0xFFFFD700) : Colors.white,
                  fontSize: 10,
                  fontWeight: isPointed ? FontWeight.bold : FontWeight.w500,
                  shadows: const [
                    Shadow(color: Colors.black, blurRadius: 4),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _renderBottomUI() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 15), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _bottomIcon(muted ? Icons.volume_off : Icons.volume_up, () {
            setState(() => muted = !muted);
            _engine?.muteLocalAudioStream(muted);
          }),
          _bottomIcon(Icons.emoji_emotions_outlined, _showEmojiPicker),
          _bottomIcon(Icons.chat_bubble_outline, () {
            Get.bottomSheet(
              Container(
                color: Colors.black,
                padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 15, right: 15, top: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: liveUserController.commentController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(hintText: "Say something...", hintStyle: TextStyle(color: Colors.white54), border: InputBorder.none),
                        autofocus: true,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: Colors.purpleAccent),
                      onPressed: () {
                        final msgText = liveUserController.commentController.text.trim();
                        liveUserController.commentController.clear();
                        Get.back();
                        if (msgText.isNotEmpty) {
                          _mySocket?.emit("comment", {
                            "liveStreamingId": widget.liveRoomId,
                            "liveRoom": widget.mongoID,
                            "mongoId": widget.mongoID,
                            "message": msgText,
                            "user": userName.isNotEmpty ? userName : "User",
                            "image": userProfile.value,
                            'userID': userID,
                            "level": userLevel.value,
                            "vipLevel": userVipLevel.value,
                            "totalViews": userTotalViews.value,
                            "chatBubble": (getstorage.read("chatBubble") ?? "").toString(),
                            "msgId": "${userID}_${DateTime.now().microsecondsSinceEpoch}",
                          });
                        }
                      },
                    )
                  ],
                ),
              ),
            );
          }),
          const Spacer(),
          // Gift Box
          GestureDetector(
            onTap: () {
              Get.bottomSheet(
                LuxuryGiftSheet(
                  hostName: widget.channelName.isNotEmpty ? widget.channelName : userName,
                  hostImage: userProfile.value,
                  hostId: widget.liveHostId,
                  seats: seats,
                  onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                    _handleSendLuxuryGift(gift, recipientId, recipientName, recipientImage, multiplier);
                  },
                ),
                backgroundColor: Colors.transparent,
                isScrollControlled: true,
              );
            },
            child: CircleAvatar(
              backgroundColor: Colors.transparent,
              radius: 20,
              child: AppMediaImage("Images/IconsImage/gift.png", fallback: const Icon(Icons.card_giftcard, color: Colors.amber)),
            ),
          ),
          const SizedBox(width: 8),
          _bottomIcon(Icons.grid_view_rounded, _showMenuBottomSheet),
          const SizedBox(width: 8),
          // Take Mic Button (matching Image 2)
          GestureDetector(
            onTap: _takeMic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF8E24AA), Color(0xFF6A1B9A)]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.purple.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.event_seat_rounded, color: Colors.white, size: 16),
                  SizedBox(width: 4),
                  Text("Take Mic", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  void _showEmojiPicker() {
    LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
      _mySocket?.emit("reaction", {
        "liveRoom": widget.liveRoomId,
        "liveStreamingId": widget.liveRoomId,
        "emoji": emoji,
        'userID': userID,
        "msgId": "emoji_${userID}_${DateTime.now().microsecondsSinceEpoch}",
        "clientRendered": true,
      });
      _showReaction(emoji);
    });
  }

  void _handleSendLuxuryGift(LuxuryGiftModel gift, String recipientId, String recipientName, String recipientImage, int multiplier) {
    final int diamondEq = gift.diamondEquivalentFor(gift.selectedCurrency, multiplier);

    _mySocket?.emit("UserGift", {
      "liveStreamingId": widget.liveRoomId,
      "liveRoom": widget.liveRoomId,
      "senderUserId": userID,
      "userId": userID,
      "receiverId": recipientId,
      "receiverUserId": recipientId,
      "receiverUserName": recipientName,
      "count": multiplier,
      "coin": diamondEq,
      "currencyType": gift.selectedCurrency,
      "isDiamond": gift.selectedCurrency != "coin",
      "gift": {
        "_id": gift.id,
        "name": gift.name,
        "image": gift.image,
        "animation": gift.animation,
        "animationType": gift.animationType,
        "animationStyle": gift.animationStyle,
        "coin": gift.diamondPrice,
      },
    });

    setState(() {
      _activeGiftAnimation = GiftAnimationOverlay(
        senderName: userName,
        senderImage: userProfile.value,
        recipientName: recipientName,
        giftName: gift.name,
        giftImage: gift.image,
        animationUrl: gift.animation,
        animationType: gift.animationType,
        animationStyle: gift.animationStyle,
        isAsset: gift.isAsset,
        multiplier: multiplier,
        onDismiss: () {
          if (mounted) setState(() => _activeGiftAnimation = null);
        },
      );
    });
    Fluttertoast.showToast(msg: "Sent ${gift.name} (x$multiplier) to $recipientName! 💎");
  }

  void _showInviteList(int seatIndex) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.only(top: 10),
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        height: Get.height * 0.6,
        child: Column(
          children: [
            Container(height: 5, width: 50, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 15),
            const Text("Invite to Game", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            const Divider(color: Colors.white24),
            Expanded(
              child: Obx(() {
                var viewers = liveStreamingController.viewerList.where((u) => u['userId'] != userID).toList();
                if (viewers.isEmpty) {
                  return const Center(child: Text("No online users to invite", style: TextStyle(color: Colors.white54)));
                }
                return ListView.builder(
                  itemCount: viewers.length,
                  itemBuilder: (context, index) {
                    var user = viewers[index];
                    bool alreadyOnSeat = seats.any((s) => s['userId'] == user['userId']);
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: (user['profileImage'] != null && user['profileImage'].toString().isNotEmpty)
                            ? NetworkImage(user['profileImage'].toString().startsWith("http")
                                ? user['profileImage']
                                : Constant.BASE_URL + user['profileImage'])
                            : null,
                      ),
                      title: Text(user['name'] ?? "Unknown", style: const TextStyle(color: Colors.white)),
                      trailing: alreadyOnSeat
                          ? const Text("In Game", style: TextStyle(color: Colors.white54))
                          : ElevatedButton(
                              onPressed: () {
                                _mySocket?.emit("inviteSeat", {
                                  "userId": user['userId'],
                                  "name": userName,
                                  "seatIndex": seatIndex,
                                });
                                Get.back();
                                Fluttertoast.showToast(msg: "Invitation sent to ${user['name']}");
                              },
                              style: ElevatedButton.styleFrom(backgroundColor: Colors.purpleAccent),
                              child: const Text("Invite", style: TextStyle(color: Colors.white)),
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

  void _returnToNormalRoom() {
    Get.off(() => AudioLiveScreen(
      token: widget.token,
      liveRoomId: widget.liveRoomId,
      channelName: widget.channelName,
      liveHostId: widget.liveHostId,
      clientRole: widget.clientRole,
      mongoID: widget.mongoID,
      liveHostName: widget.liveHostName,
      liveHostImage: widget.liveHostImage,
      adminId: widget.adminId,
      adminName: widget.adminName,
      adminImage: widget.adminImage,
      roomTitle: widget.roomTitle,
    ));
  }

  void _handleExit() {
    if (widget.liveHostId == userID) {
      Get.bottomSheet(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: const BoxDecoration(
            color: Color(0xFF1E152A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 14),
              const Text("Exit Room Mode", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              ListTile(
                leading: const Icon(Icons.mic, color: Colors.amberAccent),
                title: const Text("Return to Normal Audio Room", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                onTap: () {
                  Get.back();
                  _returnToNormalRoom();
                },
              ),
              ListTile(
                leading: const Icon(Icons.power_settings_new, color: Colors.redAccent),
                title: const Text("End Live Room Completely", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600)),
                onTap: () {
                  try {
                    Navigator.of(context, rootNavigator: true).pop();
                  } catch (_) {}
                  globalRoomManager.closeRoom();
                  globalRoomManager.exitRoomToApp(
                    context: mounted ? context : null,
                    fallbackHome: () => const MyApp(),
                  );
                },
              ),
            ],
          ),
        ),
      );
    } else {
      _returnToNormalRoom();
    }
  }

  void _showMenuBottomSheet() {
    Get.bottomSheet(
      RoomModeBottomSheet(
        token: widget.token,
        liveRoomId: widget.liveRoomId,
        clientRole: widget.clientRole,
        channelName: widget.channelName,
        liveHostId: widget.liveHostId,
        mongoID: widget.mongoID,
        liveHostName: widget.liveHostName,
        liveHostImage: widget.liveHostImage,
        adminId: widget.adminId,
        adminName: widget.adminName,
        adminImage: widget.adminImage,
        roomTitle: widget.roomTitle,
        currentMode: "truthDare",
        onStartPK: () {
          _returnToNormalRoom();
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildGridSection(List<Map<String, dynamic>> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, childAspectRatio: 0.8, crossAxisSpacing: 10, mainAxisSpacing: 15),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () {
            if (items[index]['title'] == "Truth & Dare") {
              Get.back();
              // Already in Truth & Dare
              Fluttertoast.showToast(msg: "You are already in Truth & Dare");
            } else {
              Get.back();
              Fluttertoast.showToast(msg: "Feature coming soon");
            }
          },
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: GraphicalGameIcon(title: items[index]['title']),
              ),
              const SizedBox(height: 8),
              Text(items[index]['title'], textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        );
      },
    );
  }

  Widget giftsheet() {
    String? selectedRecipientId = widget.liveHostId; // Default to host
    
    List<Map<String, dynamic>> eligibleRecipients = [];
    eligibleRecipients.add({
      "userId": widget.liveHostId,
      "name": "Host",
      "profileImage": "",
      "isHost": true
    });
    for (var seat in seats) {
      if (seat["userId"] != null && seat["userId"] != widget.liveHostId) {
        eligibleRecipients.add({
          "userId": seat["userId"],
          "name": seat["name"] ?? "Friend",
          "profileImage": seat["profile"] ?? "",
          "isHost": false
        });
      }
    }

    return StatefulBuilder(
      builder: (context, setBottomSheetState) {
        return ClipRRect(
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: Get.height * 0.65,
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.85),
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(height: 5, width: 45, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(5))),
                  const SizedBox(height: 10),
                  
                  // Recipient Selector
                  SizedBox(
                    height: 80,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      itemCount: eligibleRecipients.length,
                      itemBuilder: (context, index) {
                        var recipient = eligibleRecipients[index];
                        bool isSelected = selectedRecipientId == recipient["userId"];
                        return GestureDetector(
                          onTap: () {
                            setBottomSheetState(() {
                              selectedRecipientId = recipient["userId"];
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 12),
                            width: 65,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected ? (recipient["isHost"] ? Colors.amber : Colors.cyan) : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: CachedNetworkImage(
                                    imageUrl: Constant.resolveImage(recipient["profileImage"]),
                                    width: 65,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorWidget: (c, e, s) => Container(color: Colors.grey.shade800, child: const Icon(Icons.person, color: Colors.white)),
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  left: 0,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: recipient["isHost"] ? Colors.amber : Colors.cyan,
                                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(10), bottomRight: Radius.circular(8)),
                                    ),
                                    child: Text(
                                      recipient["isHost"] ? "HOST" : "FRIEND",
                                      style: const TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),

                  Container(
                    height: 40, width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Obx(() => Row(children: [const Icon(Icons.diamond, color: Colors.blue, size: 22), const SizedBox(width: 8), Text("${userCoins.value} Coins", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))])),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => Get.to(() => const RefillCoin()),
                          child: Container(height: 28, padding: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(border: Border.all(color: Colors.pink, width: 1.2), borderRadius: BorderRadius.circular(100)), alignment: Alignment.center, child: const Text("+ Recharge", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold))),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white24),
                  Expanded(
                    child: Obx(() {
                      if (liveStreamingController.giftLoading.value) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      return GridView.builder(
                        padding: const EdgeInsets.all(15),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, childAspectRatio: 0.8, mainAxisSpacing: 10, crossAxisSpacing: 10),
                        itemCount: liveStreamingController.getGiftList.length,
                        itemBuilder: (context, index) {
                          var giftItem = liveStreamingController.getGiftList[index];
                          return GestureDetector(
                            onTap: () {
                              final int price = giftItem.coin?.toInt() ?? 0;
                              if (userCoins.value >= price) {
                                _mySocket?.emit("UserGift", {
                                  "senderUserId": userID,
                                  "receiverUserId": selectedRecipientId,
                                  "gift": giftItem.toJson(),
                                  "liveStreamingId": widget.liveRoomId,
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
                                  CachedNetworkImage(
                                    imageUrl: Constant.resolveImage(giftItem.image), 
                                    height: 45, 
                                    errorWidget: (c, e, s) => const Icon(Icons.card_giftcard, color: Colors.pinkAccent, size: 40)
                                  ),
                                  const SizedBox(height: 5),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.diamond, color: Colors.blue, size: 10),
                                      const SizedBox(width: 4),
                                      Text("${giftItem.coin}", style: const TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAllViewersList() {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.only(top: 10),
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
        ),
        height: Get.height * 0.6,
        child: Column(
          children: [
            Container(height: 5, width: 50, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 15),
            const Text("Room Viewers", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white)),
            const Divider(color: Colors.white24),
            Expanded(
              child: Obx(() {
                var viewers = liveStreamingController.viewerList.where((u) => u['userId'] != userID).toList();
                if (viewers.isEmpty) {
                  return const Center(child: Text("No viewers in room", style: TextStyle(color: Colors.white54)));
                }
                return ListView.builder(
                  itemCount: viewers.length,
                  itemBuilder: (context, index) {
                    var user = viewers[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: (user['profileImage'] != null && user['profileImage'].toString().isNotEmpty)
                            ? NetworkImage(user['profileImage'].toString().startsWith("http") ? user['profileImage'] : Constant.BASE_URL + user['profileImage'])
                            : null,
                      ),
                      title: Text(user['name'] ?? "Unknown", style: const TextStyle(color: Colors.white)),
                      trailing: widget.clientRole == ClientRoleType.clientRoleBroadcaster 
                        ? ElevatedButton(
                            onPressed: () {
                              _mySocket?.emit("kickUser", { "userId": user['userId'], "liveRoom": widget.liveRoomId });
                              Fluttertoast.showToast(msg: "Kicked ${user['name']}");
                            },
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                            child: const Text("Kick", style: TextStyle(color: Colors.white)),
                          )
                        : null,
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
}

class _LuxuryStageBackdropPainter extends CustomPainter {
  final double pulse;
  _LuxuryStageBackdropPainter({required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0, -0.05),
        radius: 0.9,
        colors: [
          Color(0xFF3E136B),
          Color(0xFF1F083D),
          Color(0xFF0E031E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    // Dual diagonal club spotlight beams
    final beamLeft = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          const Color(0xFFE040FB).withOpacity(0.14 + pulse * 0.06),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    final pathL = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.35, 0)
      ..lineTo(size.width * 0.85, size.height * 0.72)
      ..lineTo(size.width * 0.15, size.height * 0.72)
      ..close();
    canvas.drawPath(pathL, beamLeft);

    final beamRight = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          const Color(0xFF00E5FF).withOpacity(0.12 + (1 - pulse) * 0.06),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    final pathR = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.65, 0)
      ..lineTo(size.width * 0.85, size.height * 0.72)
      ..lineTo(size.width * 0.15, size.height * 0.72)
      ..close();
    canvas.drawPath(pathR, beamRight);

    // Ambient starry bokeh dots
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 24; i++) {
      final dx = ((i * 73) % 100) / 100.0 * size.width;
      final dy = ((i * 41 + 17) % 100) / 100.0 * size.height;
      final r = 1.2 + (i % 3) * 0.8;
      starPaint.color = (i.isEven ? Colors.amberAccent : Colors.cyanAccent)
          .withOpacity(0.15 + ((pulse + i * 0.13) % 1.0) * 0.25);
      canvas.drawCircle(Offset(dx, dy), r, starPaint);
    }
  }

  @override
  bool shouldRepaint(_LuxuryStageBackdropPainter oldDelegate) => oldDelegate.pulse != pulse;
}

class _TurntableRingPainter extends CustomPainter {
  final int activeSeat;
  final double pulse;
  _TurntableRingPainter({required this.activeSeat, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width / 2 - 8;
    final innerR = size.width * 0.25;

    final spokePaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..strokeWidth = 1.2;

    final dotPaint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 10; i++) {
      final double angleDeg = -126.0 + (i * 36.0);
      final double rad = angleDeg * math.pi / 180.0;
      final p1 = Offset(center.dx + innerR * math.cos(rad), center.dy + innerR * math.sin(rad));
      final p2 = Offset(center.dx + outerR * math.cos(rad), center.dy + outerR * math.sin(rad));
      spokePaint.color = (i == activeSeat)
          ? const Color(0xFFFFD700).withOpacity(0.85)
          : Colors.purpleAccent.withOpacity(0.18);
      spokePaint.strokeWidth = (i == activeSeat) ? 2.6 : 1.1;
      canvas.drawLine(p1, p2, spokePaint);

      dotPaint.color = (i == activeSeat)
          ? const Color(0xFFFFD700)
          : (i.isEven ? const Color(0xFF00E5FF) : const Color(0xFFFF4081)).withOpacity(0.5 + pulse * 0.35);
      canvas.drawCircle(p2, (i == activeSeat) ? 4.5 : 2.6, dotPaint);
    }

    // Dashed ornamental track circle
    final ringPaint = Paint()
      ..color = Colors.amberAccent.withOpacity(0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawCircle(center, outerR - 14, ringPaint);
  }

  @override
  bool shouldRepaint(_TurntableRingPainter oldDelegate) =>
      oldDelegate.activeSeat != activeSeat || oldDelegate.pulse != pulse;
}

class _SpinBottlePainter extends CustomPainter {
  final bool isSpinning;
  final double pulse;
  _SpinBottlePainter({required this.isSpinning, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final h = size.height;
    final w = size.width;

    // 1. Directional pointer beam from neck upward
    final beamPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          (isSpinning ? Colors.amberAccent : const Color(0xFF00E5FF)).withOpacity(0.5),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(cx - w * 0.18, 0, w * 0.36, cy * 0.65));
    final beamPath = Path()
      ..moveTo(cx - 5, cy - h * 0.28)
      ..lineTo(cx - w * 0.14, 2)
      ..lineTo(cx + w * 0.14, 2)
      ..lineTo(cx + 5, cy - h * 0.28)
      ..close();
    canvas.drawPath(beamPath, beamPaint);

    // 2. Drop shadow underneath the bottle
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 3, cy + 5), width: w * 0.22, height: h * 0.66),
      shadowPaint,
    );

    // 3. Bottle silhouette (Neck pointing UP at 12 o'clock)
    final neckW = w * 0.062;
    final bodyW = w * 0.19;
    final topY = cy - h * 0.33;
    final shoulderY = cy - h * 0.13;
    final baseY = cy + h * 0.31;

    final bottlePath = Path()
      ..moveTo(cx - neckW / 2, topY)
      ..lineTo(cx + neckW / 2, topY)
      ..lineTo(cx + neckW / 2, shoulderY - 12)
      ..quadraticBezierTo(cx + bodyW / 2, shoulderY + 2, cx + bodyW / 2, shoulderY + 22)
      ..lineTo(cx + bodyW / 2, baseY - 12)
      ..quadraticBezierTo(cx + bodyW / 2, baseY, cx + bodyW / 2 - 12, baseY)
      ..lineTo(cx - bodyW / 2 + 12, baseY)
      ..quadraticBezierTo(cx - bodyW / 2, baseY, cx - bodyW / 2, baseY - 12)
      ..lineTo(cx - bodyW / 2, shoulderY + 22)
      ..quadraticBezierTo(cx - bodyW / 2, shoulderY + 2, cx - neckW / 2, shoulderY - 12)
      ..close();

    final bodyGradient = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF80F9FF),
          Color(0xFF7B2FF7),
          Color(0xFFF107A3),
          Color(0xFF36096D),
        ],
      ).createShader(Rect.fromLTWH(cx - bodyW / 2, topY, bodyW, baseY - topY));
    canvas.drawPath(bottlePath, bodyGradient);

    // Outer glass rim highlight
    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawPath(bottlePath, borderPaint);

    // Specular glass streak on left edge
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.42)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.2;
    canvas.drawLine(
      Offset(cx - bodyW * 0.28, shoulderY + 22),
      Offset(cx - bodyW * 0.28, baseY - 16),
      shinePaint,
    );

    // Golden cork & collar at the bottle tip
    final capPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF176), Color(0xFFFFB300), Color(0xFFE65100)],
      ).createShader(Rect.fromLTWH(cx - neckW * 0.7, topY - 7, neckW * 1.4, 14));
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, topY), width: neckW * 1.35, height: 11),
        const Radius.circular(3),
      ),
      capPaint,
    );

    // Center gold medallion label on bottle body
    final labelCenter = Offset(cx, cy + h * 0.08);
    final labelPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFE57F), Color(0xFFFF9100)],
      ).createShader(Rect.fromCircle(center: labelCenter, radius: bodyW * 0.34));
    canvas.drawCircle(labelCenter, bodyW * 0.34, labelPaint);
    canvas.drawCircle(
      labelCenter,
      bodyW * 0.34,
      Paint()
        ..color = Colors.white.withOpacity(0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_SpinBottlePainter oldDelegate) =>
      oldDelegate.isSpinning != isSpinning || oldDelegate.pulse != pulse;
}

class _ReactionItem extends StatefulWidget {
  final String emoji;
  final VoidCallback onComplete;

  const _ReactionItem({Key? key, required this.emoji, required this.onComplete}) : super(key: key);

  @override
  State<_ReactionItem> createState() => _ReactionItemState();
}

class _ReactionItemState extends State<_ReactionItem> with SingleTickerProviderStateMixin {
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

class _GiftAnimationItem extends StatefulWidget {
  final String giftImage;
  final VoidCallback onComplete;

  const _GiftAnimationItem({Key? key, required this.giftImage, required this.onComplete}) : super(key: key);

  @override
  State<_GiftAnimationItem> createState() => _GiftAnimationItemState();
}

class _GiftAnimationItemState extends State<_GiftAnimationItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _positionAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;
  final double startX = (Get.width / 2) - 50 + (math.Random().nextDouble() * 100 - 50);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000));

    _positionAnimation = Tween<double>(begin: 0, end: Get.height * 0.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.5, end: 1.5), weight: 20),
      TweenSequenceItem(tween: Tween(begin: 1.5, end: 1.2), weight: 80),
    ]).animate(_controller);

    _opacityAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 70),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 20),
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
          bottom: 150 + _positionAnimation.value,
          left: startX,
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value,
              child: CachedNetworkImage(
                imageUrl: Constant.resolveImage(widget.giftImage),
                height: 100,
                width: 100,
                errorWidget: (c, e, s) => const Icon(Icons.card_giftcard, color: Colors.pink, size: 80),
              ),
            ),
          ),
        );
      },
    );
  }
}