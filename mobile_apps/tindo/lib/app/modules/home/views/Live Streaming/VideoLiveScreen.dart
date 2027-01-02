import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:http/http.dart' as http;

import 'package:agora_rtc_engine/agora_rtc_engine.dart' hide Rect;
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomProfileBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomModeBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LiveRoomOptionBottomSheets.dart';
import 'package:video_player/video_player.dart';
import 'package:image_picker/image_picker.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomTasksBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/MemberGroupBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/ShareRoomBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/custom/seat_request_dialog.dart';
import 'GiftAnimationOverlay.dart';

import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Live_User_controller.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/UserliveProfileDailog.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/Userlive_EndScreen.dart';
import '../../../User_Profile/views/Refill_coin.dart';
import '../../../User_Profile/views/Backpack_View.dart';
import 'dart:ui' as ui;
import '../VerificationTick.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';

class VideoLiveScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final String liveHostId;
  final String liveRoomId;
  final ClientRoleType clientRole;
  final String mongoID;
  final String? backgroundSkin;

  const VideoLiveScreen({
    super.key,
    required this.token,
    required this.liveRoomId,
    required this.clientRole,
    required this.channelName,
    required this.liveHostId,
    required this.mongoID,
    this.backgroundSkin,
  });

  @override
  State<VideoLiveScreen> createState() => _VideoLiveScreenState();
}

class _VideoLiveScreenState extends State<VideoLiveScreen>
    with SingleTickerProviderStateMixin {
  LiveUsercontroller liveUserController = Get.put(LiveUsercontroller());
  LiveStreamingController liveStreamingController =
      Get.put(LiveStreamingController());
  BranchIOController branchIOController = Get.put(BranchIOController());
  late RtcEngine _engine;
  bool _hasCreatedEngine = false;
  io.Socket? _mySocket;
  Timer? _uiSafetyTimer;
  int view = 0;
  List seats = [];
  List viewData = [];
  String activeSkin = "Nature";
  int activeMicCount = 4;
  final Set<String> _pendingSeatRequestUsers = {};

  String _getSkinImage(String skinName) {
    return RemoteAssetService.instance.resolveSkinImage(skinName);
  }

  ImageProvider _getSkinImageProvider(String skinName) {
    if (skinName.startsWith("http://") || skinName.startsWith("https://")) {
      return CachedNetworkImageProvider(Constant.resolveImage(skinName));
    } else if (skinName.startsWith("/") || skinName.startsWith("file://")) {
      return FileImage(File(skinName.replaceFirst("file://", "")));
    } else if (skinName.contains("uploads/") || skinName.contains("storage/")) {
      return CachedNetworkImageProvider(Constant.resolveImage(skinName));
    }
    return RemoteAssetService.instance.resolveImageProvider(_getSkinImage(skinName));
  }
  double thisLiveCoin = 0;
  bool muted = false;
  bool isMicMuted = false;
  bool isSpeakerMuted = false;
  bool _isEngineInitialized = false;
  bool _leaveSent = false;
  final _users = <int>[];
  bool isGiftShowing = false;
  Widget? _activeGiftAnimation;
  int _pendingGiftCoinDeduction = 0;
  String gift = "";
  String count = "";
  String senderUserName = "";
  TextEditingController commentController = TextEditingController();
  ScrollController scrollController = ScrollController();
  VideoPlayerController? _videoController;
  String? currentVideoUrl;
  bool isVideoPlaying = false;
  final List<Widget> _reactions = [];

  void _showReaction(String emoji) {
    if (!mounted) return;
    final rKey = UniqueKey();
    setState(() {
      _reactions.add(
        ReactionItem(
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

  Widget commentSection() {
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
          padding: const EdgeInsets.only(top: 40),
          controller: scrollController,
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
                      child: Builder(builder: (context) {
                        final bubbleSpec = ChatBubbleStyle.resolve(comment.chatBubble);
                        final customDeco = bubbleSpec != null
                            ? ChatBubbleStyle.roomDecoration(comment.chatBubble)
                            : BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: ThemeColor.white10),
                              );
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: customDeco,
                          child: RichText(
                            text: TextSpan(
                              children: [
                                if (bubbleSpec != null && bubbleSpec.badge.isNotEmpty)
                                  TextSpan(text: "${bubbleSpec.badge} ", style: const TextStyle(fontSize: 12)),
                                TextSpan(
                                    text: "${comment.user}: ",
                                    style: TextStyle(
                                        color: bubbleSpec?.senderColor ?? ThemeColor.pink, fontWeight: FontWeight.bold, fontSize: 13, shadows: [Shadow(color: ThemeColor.black38, blurRadius: 2)])),
                                WidgetSpan(child: VerificationTick(totalViews: comment.totalViews, size: 14)),
                                const TextSpan(text: " "),
                                TextSpan(text: comment.message, style: TextStyle(color: bubbleSpec?.textColor ?? ThemeColor.white, fontSize: 13)),
                              ],
                            ),
                          ),
                        );
                      }),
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

  void connect() {
    var obj = json.encode({
      "liveUserRoom": widget.liveHostId,
      "liveRoom": widget.liveRoomId,
      "mongoId": widget.mongoID,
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
    liveSocket = s;

    for (final ev in [
      "roomSettingsUpdate",
      "view",
      "onChangeVideo",
      "onPlayVideo",
      "onPauseVideo",
      "onSeekVideo",
      "comment",
      "kickUser",
      "reaction",
      "gift",
      "liveGift",
      "giftRejected",
      "requestSeat",
      "seatUpdate",
      "acceptSeat",
      "declineSeat",
      "removedFromSeat",
      "muteUpdate",
      "inviteSeat",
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
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
      });
    });

    s.on("roomSettingsUpdate", (data) {
      if (mounted && data is Map) {
        setState(() {
          if (data['roomSkin'] != null || data['backgroundSkin'] != null) {
            activeSkin = (data['roomSkin'] ?? data['backgroundSkin']).toString();
          }
          if (data['micCount'] != null) {
            activeMicCount = int.tryParse(data['micCount'].toString()) ?? activeMicCount;
          }
        });
      }
    });

    s.on("view", (data) {
      if (data is! List) return;
      viewData = data;
      liveStreamingController.viewerList.assignAll(data);
      if (mounted) {
        setState(() {
          view = viewData.length;
        });
      }
    });

    s.on("onChangeVideo", (data) {
      if (mounted && data is Map) {
        setState(() {
          currentVideoUrl = data["videoUrl"]?.toString();
        });
        if (currentVideoUrl != null && currentVideoUrl!.isNotEmpty) {
          _initializeVideo(currentVideoUrl!);
        }
      }
    });

    s.on("onPlayVideo", (data) {
      if (_videoController != null && mounted) {
        _videoController!.play();
        setState(() {
          isVideoPlaying = true;
        });
      }
    });

    s.on("onPauseVideo", (data) {
      if (_videoController != null && mounted) {
        _videoController!.pause();
        setState(() {
          isVideoPlaying = false;
        });
      }
    });

    s.on("onSeekVideo", (data) {
      if (_videoController != null && data is Map && data["time"] != null) {
        final ms = num.tryParse(data["time"].toString())?.toInt();
        if (ms != null) {
          _videoController!.seekTo(Duration(milliseconds: ms));
        }
      }
    });

    s.on("comment", (data) {
      if (mounted && data is Map) {
        final msgId = (data["msgId"] ?? data["clientMsgId"] ?? "").toString();
        if (msgId.isNotEmpty && dummyCommentList.any((c) => c.msgId == msgId)) return;
        setState(() {
          dummyCommentList.insert(
              0,
              HostComment(
                  image: (data["image"] ?? "").toString(),
                  user: (data["user"] ?? "User").toString(),
                  message: (data["message"] ?? "").toString(),
                  userID: (data["userID"] ?? "").toString(),
                  totalViews: int.tryParse((data["totalViews"] ?? 0).toString()) ?? 0,
                  level: data["level"] ?? 1,
                  vipLevel: int.tryParse((data["vipLevel"] ?? 0).toString()) ?? 0,
                  chatBubble: (data["chatBubble"] ?? "").toString(),
                  msgId: msgId));
        });
      }
    });

    s.on("kickUser", (data) {
      if (!mounted) return;
      if (data is Map && data["userId"] != null) {
        if (data["userId"].toString() == userID) {
          Fluttertoast.showToast(
            msg: "You have been kicked from the room by the host.",
            backgroundColor: Colors.red,
            textColor: Colors.white,
            toastLength: Toast.LENGTH_LONG,
          );
          Get.back();
        } else {
          Fluttertoast.showToast(msg: "${data["name"] ?? "A user"} was kicked from the room.");
          setState(() {
            for (var seat in seats) {
              if (seat["userId"] != null && seat["userId"].toString() == data["userId"].toString()) {
                seat["userId"] = null;
                seat["name"] = null;
                seat["image"] = null;
                seat["isMute"] = false;
              }
            }
          });
        }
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
      final int coin = int.tryParse((giftPayload["coin"] ?? 0).toString()) ?? 0;
      final int parsedCount = int.tryParse((giftPayload["count"] ?? 1).toString()) ?? 1;
      final String img = (giftObj["image"] ?? giftPayload["giftImage"] ?? "").toString();
      final String sId = (giftPayload["senderUserId"] ?? senderPayload["_id"] ?? "").toString();
      final String sName = (giftPayload["senderUserName"] ?? senderPayload["name"] ?? "User").toString();
      final String sImage = (giftPayload["senderUserImage"] ?? senderPayload["profileImage"] ?? "").toString();
      final String rName = (giftPayload["receiverUserName"] ?? receiverPayload["name"] ?? "Host").toString();
      final String gName = (giftObj["name"] ?? "Gift").toString();
      final String gAnim = (giftObj["animation"] ?? "").toString();
      final String gAnimType = (giftObj["animationType"] ?? "none").toString();
      final String gAnimStyle = (giftObj["animationStyle"] ?? "pulse_aura").toString();

      if (sId == userID) {
        _pendingGiftCoinDeduction = 0;
      }

      setState(() {
        thisLiveCoin = thisLiveCoin + coin;
        if (receiverPayload["_id"]?.toString() == userID && receiverPayload["coin"] != null) {
          userCoins.value = num.tryParse("${receiverPayload["coin"]}")?.toInt() ?? userCoins.value;
        }
        count = parsedCount.toString();
        senderUserName = sName;
        gift = img.isNotEmpty ? Constant.resolveImage(img) : "";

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

        final int totalDiamonds = parsedCount * coin;
        dummyCommentList.add(HostComment(
            image: img,
            user: senderUserName,
            message: "Sent $count gift - $totalDiamonds coins received 💎",
            userID: sId,
            totalViews: 0));
      });
    }

    s.on("gift", handleIncomingGift);
    s.on("liveGift", handleIncomingGift);

    s.on("requestSeat", (data) {
      log("Seat Request Received (VideoLiveScreen): $data");
      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && widget.liveHostId == userID && mounted && data is Map) {
        final requesterId = data['userId']?.toString() ?? "";
        final requesterName = data['name']?.toString() ?? "A viewer";
        showSeatRequestDialog(
          context: context,
          pendingUsers: _pendingSeatRequestUsers,
          requesterId: requesterId,
          requesterName: requesterName,
          seatLabel: "the stage",
          onAccept: () {
            int emptyIndex =
                seats.indexWhere((element) => element['userId'] == null);
            if (emptyIndex != -1) {
              s.emit("acceptSeat", {
                "userId": data['userId'],
                "seatIndex": emptyIndex,
                "liveRoom": widget.liveRoomId,
              });
              s.emit("joinSeat", {
                "liveRoom": widget.liveRoomId,
                "liveUserRoom": widget.liveHostId,
                "mongoId": widget.mongoID,
                "userId": data['userId'],
                "agoraUID": data['agoraUID'] ?? 0,
                "name": requesterName,
                "profileImage": data['profileImage'] ?? data['image'] ?? "",
                "seatIndex": emptyIndex,
              });
              Fluttertoast.showToast(msg: "Accepted seat request for $requesterName");
            } else {
              Fluttertoast.showToast(msg: "All seats are full");
            }
          },
          onDecline: () {
            s.emit("declineSeat", {
              "userId": data['userId'],
              "liveRoom": widget.liveRoomId,
            });
          },
        );
      }
    });

    s.on("seatUpdate", (data) {
      if (mounted && data is List) {
        setState(() {
          seats = data;
        });
      }
    });

    s.on("acceptSeat", (data) async {
      if (data is! Map) return;
      log("Seat Request Accepted at index: ${data['seatIndex']}");
      if (data['userId']?.toString() == userID) {
        try {
          if (_hasCreatedEngine) {
            await _engine.enableAudio();
            await _engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
            await enableAgoraSpeakerphone(_engine);
            await _engine.muteLocalAudioStream(false);
          }
          s.emit("joinSeat", {
            "liveRoom": widget.liveRoomId,
            "liveUserRoom": widget.liveHostId,
            "mongoId": widget.mongoID,
            "userId": userID,
            "agoraUID": 0,
            "name": userName,
            "profileImage": userProfile.value,
            "seatIndex": data['seatIndex'],
          });
          Fluttertoast.showToast(msg: "Your seat request was accepted! You are now live on stage 🎙️");
        } catch (e) {
          log("Error joining accepted seat Agora: $e");
        }
      }
    });

    s.on("declineSeat", (data) {
      if (!mounted) return;
      if (data is Map && data['userId'] != null && data['userId'].toString() != userID) return;
      Fluttertoast.showToast(msg: "Host declined your seat request");
    });

    s.on("removedFromSeat", (data) async {
      if (!mounted) return;
      if (data is Map && data['userId'] != null && data['userId'].toString() != userID) return;
      if (_hasCreatedEngine) {
        await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
      }
      Fluttertoast.showToast(msg: "You were removed from the seat");
    });

    s.on("muteUpdate", (data) {
      if (!mounted || data is! Map) return;
      if (data['userId'] != null && data['userId'].toString() != userID) return;
      final bool mute = data['mute'] == true;
      if (_hasCreatedEngine) {
        _engine.muteLocalAudioStream(mute);
      }
      Fluttertoast.showToast(msg: mute ? "Host muted you" : "Host unmuted you");
    });

    s.on("inviteSeat", (data) {
      if (!mounted || data is! Map) return;
      final targetId = (data['userId'] ?? '').toString().trim();
      if (targetId.isEmpty || targetId != userID) return;
      showSeatRequestDialog(
        context: context,
        pendingUsers: _pendingSeatRequestUsers,
        requesterId: "invite_$targetId",
        requesterName: "Host ${data['name'] ?? ''}",
        seatLabel: "the stage",
        onAccept: () async {
          int emptyIndex =
              seats.indexWhere((element) => element['userId'] == null);
          if (emptyIndex != -1) {
            if (_hasCreatedEngine) {
              await _engine.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
              await enableAgoraSpeakerphone(_engine);
            }
            s.emit("joinSeat", {
              "mongoId": widget.mongoID,
              "userId": userID,
              "agoraUID": 0,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": emptyIndex,
            });
          } else {
            Fluttertoast.showToast(msg: "No empty seats available");
          }
        },
        onDecline: () {},
      );
    });

    s.connect();
  }

  @override
  void initState() {
    dummyCommentList.clear();
    if (widget.backgroundSkin != null && widget.backgroundSkin!.isNotEmpty) {
      activeSkin = widget.backgroundSkin!;
    }
    initialize();
    connect();
    super.initState();
  }

  Future<void> initialize() async {
    // Safety fallback so UI never gets stuck on Initializing Stream indefinitely
    _uiSafetyTimer?.cancel();
    _uiSafetyTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && !_isEngineInitialized) {
        log("[VideoLiveScreen] Agora init safety timer triggered");
        setState(() => _isEngineInitialized = true);
      }
    });

    if (appId.isEmpty) {
      appId = getstorage.read("agoraKey") ?? "";
    }
    
    try {
      await requestPermissionsSafely([
        Permission.camera,
        Permission.microphone,
      ]);
      
      if (appId.isNotEmpty) {
        _engine = await createAndInitAgoraEngine(appId, channelId: widget.channelName);
        _hasCreatedEngine = true;
        await _engine.enableAudio();
        await _engine.enableLocalAudio(true);
        await _engine.disableVideo();
        await _engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await _engine.setClientRole(role: widget.clientRole);
        await enableAgoraSpeakerphone(_engine);
        addAgoraEventHandlers();
        await _engine.joinChannel(
          token: widget.token == "null" ? "" : widget.token,
          channelId: widget.channelName,
          uid: 0,
          options: const ChannelMediaOptions(),
        );
        await enableAgoraSpeakerphone(_engine);
        registerActiveAgoraChannel(_engine, widget.channelName);
      }
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
        });
      }
    } catch (e) {
      log("Error initializing VideoLiveScreen: $e");
      Fluttertoast.showToast(msg: "Joining room audio...");
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
        });
      }
    }
  }

  void addAgoraEventHandlers() {
    _engine.registerEventHandler(RtcEngineEventHandler(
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
          });
        }
      },
    ));
  }

  void _initializeVideo(String url) {
    if (_videoController != null) {
      _videoController!.dispose();
    }
    _videoController = VideoPlayerController.networkUrl(Uri.parse(url))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() {});
        _videoController!.play();
        isVideoPlaying = true;
      })
      ..addListener(() {
        if (_videoController!.value.hasError) {
          log("Video Player Error: ${_videoController!.value.errorDescription}");
        }
      });
  }

  @override
  void dispose() {
    _uiSafetyTimer?.cancel();
    commentController.dispose();
    scrollController.dispose();
    if (_videoController != null) {
      _videoController!.dispose();
    }
    if (!globalRoomManager.isMinimized.value) {
      final s = _mySocket;
      if (s != null) {
        try {
          if (!_leaveSent) {
            _leaveSent = true;
            s.emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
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
    }
    dummyCommentList.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isEngineInitialized) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: ThemeColor.pink),
              const SizedBox(height: 20),
              Text("Initializing Stream...",
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.7), fontSize: 16)),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: Colors.black, // Background will be covered by skin/theme
      body: Stack(
        children: [
          // Room Theme / Skin Background or Video Player
          Positioned.fill(
            child: _videoController != null && _videoController!.value.isInitialized
                ? GestureDetector(
                    onTap: () {
                      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
                        if (isVideoPlaying) {
                          _videoController!.pause();
                          liveSocket.emit("pauseVideo", {"liveStreamingId": widget.liveRoomId});
                          setState(() { isVideoPlaying = false; });
                        } else {
                          _videoController!.play();
                          liveSocket.emit("playVideo", {"liveStreamingId": widget.liveRoomId});
                          setState(() { isVideoPlaying = true; });
                        }
                      }
                    },
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(_videoController!),
                        if (!isVideoPlaying)
                          const Icon(Icons.play_circle_fill, size: 80, color: Colors.white70),
                      ],
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: _getSkinImageProvider(activeSkin),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Header (Host Pill & Icons)
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Host Pill
                      GestureDetector(
                        onTap: () {
                          Get.bottomSheet(
                            RoomProfileBottomSheet(
                              hostName: widget.liveHostId == userID ? userName : "Host",
                              hostId: widget.liveHostId,
                              hostImage: userProfile.value,
                              followerCount: 2,
                              mongoID: widget.mongoID,
                              currentMics: activeMicCount,
                              onMicCountChanged: (val) async {
                                try {
                                  final token = (getstorage.read("authToken") ?? "").toString().trim();
                                  await http.post(
                                    Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                                    headers: {
                                      "key": Constant.SECRET_KEY,
                                      "Content-Type": "application/json",
                                      if (token.isNotEmpty) "Authorization": "Bearer $token",
                                    },
                                    body: jsonEncode({"micCount": val}),
                                  );
                                } catch (e) {
                                  log("Failed to update mic count: $e");
                                }
                              },
                              onThemeChanged: (theme) async {
                                try {
                                  final token = (getstorage.read("authToken") ?? "").toString().trim();
                                  await http.post(
                                    Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                                    headers: {
                                      "key": Constant.SECRET_KEY,
                                      "Content-Type": "application/json",
                                      if (token.isNotEmpty) "Authorization": "Bearer $token",
                                    },
                                    body: jsonEncode({"roomSkin": theme}),
                                  );
                                } catch (e) {
                                  log("Failed to update theme: $e");
                                }
                              },
                            ),

                            isScrollControlled: true,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                backgroundImage:
                                    NetworkImage(userProfile.value),
                                radius: 16,
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                      widget.liveHostId == userID ? (userName.isNotEmpty ? userName : "Host") : widget.channelName,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1),
                                  Text("$view online",
                                      style: const TextStyle(
                                          color: Colors.white70, fontSize: 10)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Top Right Icons
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _topIcon(Icons.people, Colors.white, () {
                            Get.bottomSheet(
                              MemberGroupBottomSheet(
                                hostName: widget.channelName,
                                hostImage: userProfile.value,
                                members: viewData.length,
                              ),
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                            );
                          }),
                          _topIcon(Icons.auto_awesome, Colors.redAccent, () {
                          Get.bottomSheet(
                            RoomTasksBottomSheet(
                              hostName: widget.channelName,
                              hostImage: userProfile.value,
                              followers: viewData.length,
                            ),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          );
                        }),
                          _topIcon(Icons.share, Colors.white, () {
                            Get.bottomSheet(ShareRoomBottomSheet(
                              friendsList: const [],
                              roomId: widget.liveRoomId,
                              roomName: "${userName}'s Live Room",
                              hostName: userName,
                              hostImage: userProfile.value,
                              onShare: (uid) {},
                            ));
                          }),
                          _buildPopupMenu(),
                          _topIcon(
                              Icons.power_settings_new,
                              Colors.white,
                              () => showDialog(
                                  context: context,
                                  builder: (context) => backDialog())),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Seat Grid
                Expanded(
                  child: Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 15,
                      runSpacing: 15,
                      children: List.generate(activeMicCount, (index) {
                        if (index < seats.length) {
                          return _getSeat(index);
                        } else {
                          return _getSeat(
                              index); // Handle empty bounds in _getSeat
                        }
                      }),
                    ),
                  ),
                ),
                // Chat / Comment Section
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: commentSection(),
                  ),
                ),

                // Floating Welcome Message
                Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.teal.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Text(
                    "Welcome to Chat All U Can! Please respect each other and chat in a decent manner.",
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500),
                    textAlign: TextAlign.center,
                  ),
                ),

                // Bottom UI
                renderBottomUI(),
              ],
            ),
          ),

          // Right Floating Column
          Positioned(
            right: 15,
            bottom: 120, // Just above bottom UI
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _floatingRightIcon(Icons.chat_bubble, Colors.pinkAccent,
                    badge: "95"),
                const SizedBox(height: 15),
                _floatingRightIcon(Icons.card_giftcard, Colors.orangeAccent,
                    label: "GET"),
                const SizedBox(height: 15),
                _floatingRightIcon(Icons.chair, Colors.purpleAccent),
              ],
            ),
          ),

          if (_activeGiftAnimation != null) _activeGiftAnimation!,
          if (isGiftShowing) renderGiftOverlay(),
          // Reaction Overlay Layer
          ..._reactions,
        ],
      ),
    );
  }

  Widget _getSeat(int index) {
    if (index == 0) {
      return SeatWidget(
        index: 0,
        seat: {
          "userId": userID,
          "agoraUID": null,
          "name": userName,
          "profileImage": userProfile.value,
          "isMuted": isMicMuted,
          "isLocked": false
        },
        engine: _engine,
        mongoId: widget.mongoID,
        role: widget.clientRole,
        liveRoomId: widget.liveRoomId,
        onInvite: _showViewerList,
      );
    }
    var seatData = seats.length > index
        ? seats[index]
        : {
            "userId": null,
            "agoraUID": null,
            "name": null,
            "profileImage": null,
            "isMuted": false,
            "isLocked": false
          };
    return SeatWidget(
      index: index,
      seat: seatData,
      engine: _engine,
      mongoId: widget.mongoID,
      role: widget.clientRole,
      liveRoomId: widget.liveRoomId,
      onInvite: _showViewerList,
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
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _getSeat(startIndex),
              const SizedBox(width: 15),
              _getSeat(startIndex + 1),
            ],
          ),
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
          color: color ?? ThemeColor.black54,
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

  Widget _actionButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _buildPopupMenu() {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, color: Colors.white, size: 24),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      offset: const Offset(0, 40),
      onSelected: (value) {
        if (value == "Room skin") {
          Get.bottomSheet(RoomSkinBottomSheet(mongoID: widget.mongoID),
              isScrollControlled: true);
        } else if (value == "Theme") {
          Get.bottomSheet(RoomThemeBottomSheet(mongoID: widget.mongoID),
              isScrollControlled: true);
        } else if (value == "Effect settings") {
          Get.bottomSheet(EffectSettingsBottomSheet(mongoID: widget.mongoID),
              isScrollControlled: true);
        } else if (value == "Room premium") {
          Get.bottomSheet(const RoomPremiumBottomSheet(),
              isScrollControlled: true);
        } else if (value == "Room backpack") {
          Get.to(() => const BackpackView());
        } else {
          Fluttertoast.showToast(msg: "$value coming soon");
        }
      },
      itemBuilder: (BuildContext context) => [
        _popupItem("Room skin", Icons.bed),
        _popupItem("Theme", Icons.format_paint),
        _popupItem("Announcement", Icons.campaign),
        _popupItem("Feedback", Icons.feedback),
        _popupItem("Clean chat", Icons.cleaning_services),
        _popupItem("Lock", Icons.lock),
        _popupItem("Room premium", Icons.star_border),
        _popupItem("Room backpack", Icons.backpack),
        _popupItem("Effect settings", Icons.auto_awesome),
      ],
    );
  }

  PopupMenuItem<String> _popupItem(String text, IconData icon) {
    return PopupMenuItem<String>(
      value: text,
      child: Row(
        children: [
          Icon(icon, color: Colors.black54, size: 20),
          const SizedBox(width: 10),
          Text(text,
              style: const TextStyle(
                  color: Colors.black87, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _topIcon(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: color, size: 18),
      ),
    );
  }

  Widget _floatingRightIcon(IconData icon, Color color,
      {String? badge, String? label}) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.5), width: 2),
            boxShadow: [
              BoxShadow(
                  color: color.withOpacity(0.5),
                  blurRadius: 10,
                  spreadRadius: 2),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        if (badge != null)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(badge,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold)),
            ),
          ),
        if (label != null)
          Positioned(
            bottom: -15,
            child: Text(label,
                style: const TextStyle(
                    color: Colors.yellow,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black, blurRadius: 2)])),
          ),
      ],
    );
  }
  Widget _bottomControl(IconData icon, VoidCallback onTap) {
      return GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.4),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      );
    }

    Widget renderBottomUI() {
      return SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _bottomControl(isSpeakerMuted ? Icons.volume_off : Icons.volume_up, () {
                setState(() {
                  isSpeakerMuted = !isSpeakerMuted;
                });
                _engine.muteAllRemoteAudioStreams(isSpeakerMuted);
                Fluttertoast.showToast(msg: isSpeakerMuted ? "Speaker muted" : "Speaker unmuted");
              }),
              _bottomControl(isMicMuted ? Icons.mic_off : Icons.mic, () {
                setState(() {
                  isMicMuted = !isMicMuted;
                });
                _engine.muteLocalAudioStream(isMicMuted);
                Fluttertoast.showToast(msg: isMicMuted ? "Mic muted" : "Mic unmuted");
              }),
              _bottomControl(Icons.emoji_emotions, () {
                _showEmojiPicker();
              }),
              _bottomControl(Icons.chat_bubble_outline, () {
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
                              final msgText = commentController.text.trim();
                              if (msgText.isNotEmpty) {
                                liveSocket.emit("comment", {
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
              }),

              // Recharge Bonus Box
              GestureDetector(
                onTap: () {
                  Fluttertoast.showToast(msg: "Opening Recharge Bonus...");
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.amber, width: 1.5),
                      ),
                      child: const Icon(Icons.card_giftcard, color: Colors.amber, size: 20),
                    ),
                    const SizedBox(height: 2),
                    const Text("Recharge Bonus",
                        style: TextStyle(color: Colors.amber, fontSize: 8, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),

              if (widget.clientRole == ClientRoleType.clientRoleBroadcaster)
                _bottomControl(Icons.video_library, () async {
                  final ImagePicker picker = ImagePicker();
                  final XFile? video = await picker.pickVideo(source: ImageSource.gallery);
                  if (video != null) {
                    Fluttertoast.showToast(msg: "Uploading Video...");
                    var request = http.MultipartRequest("POST", Uri.parse("${Constant.BASE_URL}liveUser/uploadVideo"));
                    request.files.add(await http.MultipartFile.fromPath("videoFile", video.path));
                    final token = (getstorage.read("authToken") ?? "").toString().trim();
                    request.headers.addAll({
                      "key": Constant.SECRET_KEY,
                      if (token.isNotEmpty) "Authorization": "Bearer $token",
                    });
                    var response = await request.send();
                    if (response.statusCode == 200) {
                      var responseData = await response.stream.bytesToString();
                      var data = jsonDecode(responseData);
                      if (data['status']) {
                        String vUrl = "${Constant.BASE_URL}${data['videoUrl']}";
                        Fluttertoast.showToast(msg: "Video Uploaded!");
                        liveSocket.emit("changeVideo", {
                          "liveStreamingId": widget.liveRoomId,
                          "videoUrl": vUrl,
                        });
                        if (mounted) {
                          setState(() {
                            currentVideoUrl = vUrl;
                          });
                          _initializeVideo(vUrl);
                        }
                      }
                    } else {
                      Fluttertoast.showToast(msg: "Failed to upload video");
                    }
                  }
                }),

              _bottomControl(Icons.grid_view_rounded, () {
                Get.bottomSheet(
                  RoomModeBottomSheet(
                    token: widget.token,
                    channelName: widget.channelName,
                    mongoID: widget.mongoID,
                    clientRole: widget.clientRole,
                    liveRoomId: widget.liveRoomId,
                    liveHostId: widget.liveHostId,
                  ),
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                );
              }),
            ],
          ),
        ),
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
        barrierColor: Colors.transparent,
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
                        liveSocket.emit("reaction", {
                          "liveRoom": widget.liveRoomId,
                          "liveStreamingId": widget.liveRoomId,
                          "emoji": emojis[index],
                          'userID': userID,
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

    void _showViewerList(int? seatIndex) {
      Get.bottomSheet(
        Container(
          padding: const EdgeInsets.only(top: 10),
          decoration: const BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20), topRight: Radius.circular(20)),
          ),
          height: Get.height * 0.6,
          child: Column(
            children: [
              Container(
                height: 5,
                width: 50,
                decoration: BoxDecoration(
                    color: ThemeColor.white24,
                    borderRadius: BorderRadius.circular(5)),
              ),
              const SizedBox(height: 15),
              const Text("Invite to Stage",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: ThemeColor.white)),
              const Divider(),
              Expanded(
                child: Obx(() {
                  var viewers = liveStreamingController.viewerList
                      .where((u) => u['userId'] != userID)
                      .toList();
                  if (viewers.isEmpty) {
                    return const Center(
                        child: Text("No viewers to invite",
                            style: TextStyle(color: ThemeColor.white54)));
                  }
                  return ListView.builder(
                    itemCount: viewers.length,
                    itemBuilder: (context, index) {
                      var user = viewers[index];
                      bool alreadyOnSeat =
                          seats.any((s) => s['userId'] == user['userId']);
                      return ListTile(
                        leading: GestureDetector(
                          onTap: () {
                            Get.bottomSheet(
                              ProfileDailog(
                                userId: user['userId'],
                                isBroadcaster: widget.clientRole == ClientRoleType.clientRoleBroadcaster,
                                liveRoomId: widget.liveRoomId,
                                onKick: () {
                                  liveSocket.emit("kickUser", {
                                    "userId": user['userId'],
                                    "name": user['name'] ?? "User",
                                    "liveRoom": widget.liveRoomId,
                                  });
                                },
                              ),
                              isScrollControlled: true,
                            );
                          },
                          child: CircleAvatar(
                            backgroundImage: (user['profileImage'] != null &&
                                    user['profileImage'].toString().isNotEmpty)
                                ? NetworkImage(user['profileImage']
                                        .toString()
                                        .startsWith("http")
                                    ? user['profileImage']
                                    : Constant.BASE_URL + user['profileImage'])
                                : null,
                          ),
                        ),
                        title: Text(user['name'] ?? "Unknown",
                            style: const TextStyle(color: ThemeColor.white)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (alreadyOnSeat)
                              const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: Text("On Stage",
                                    style: TextStyle(color: ThemeColor.white54)),
                              )
                            else
                              ElevatedButton(
                                onPressed: () {
                                  liveSocket.emit("inviteSeat", {
                                    "userId": user['userId'],
                                    "name": userName,
                                    "seatIndex": seatIndex ??
                                        seats.indexWhere(
                                            (s) => s['userId'] == null),
                                  });
                                  Get.back();
                                  Fluttertoast.showToast(
                                      msg:
                                          "Invitation sent to ${user['name']}");
                                },
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: ThemeColor.pink),
                                child: const Text("Invite"),
                              ),
                            if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && user['userId'] != userID) ...[
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () {
                                  Get.defaultDialog(
                                    title: "Kick User",
                                    titleStyle: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 16),
                                    middleText:
                                        "Kick ${user['name'] ?? 'User'} from the room?",
                                    textConfirm: "Kick",
                                    textCancel: "Cancel",
                                    confirmTextColor: Colors.white,
                                    buttonColor: Colors.red,
                                    onConfirm: () {
                                      Get.back();
                                      liveSocket.emit("kickUser", {
                                        "userId": user['userId'],
                                        "name": user['name'] ?? "User",
                                        "liveRoom": widget.liveRoomId,
                                      });
                                      Fluttertoast.showToast(
                                          msg: "Kicked ${user['name']}");
                                    },
                                  );
                                },
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.redAccent,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 0)),
                                child: const Text("Kick",
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 12)),
                              ),
                            ],
                          ],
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

    void _showRecipientDialog(var giftItem) {
      var validSeats = seats.where((s) => s['userId'] != null).toList();
      if (validSeats.isEmpty) {
        Fluttertoast.showToast(msg: "No users on stage to gift");
        return;
      }
      Get.defaultDialog(
        title: "Send to...",
        content: SizedBox(
          height: 200,
          width: 300,
          child: ListView.builder(
              itemCount: validSeats.length,
              itemBuilder: (context, index) {
                var s = validSeats[index];
                return ListTile(
                  leading: CircleAvatar(
                      backgroundImage: NetworkImage(s['profileImage'] ?? "")),
                  title: Text(s['name'] ?? "User"),
                  onTap: () {
                    final int price = giftItem.coin?.toInt() ?? 0;
                    if (userCoins.value >= price) {
                      liveSocket.emit("UserGift", {
                        "senderUserId": userID,
                        "receiverUserId": s['userId'],
                        "gift": giftItem.toJson(),
                        "liveStreamingId": widget.liveRoomId,
                        "coin": price,
                        "count": 1,
                      });
                      _pendingGiftCoinDeduction = price;
                      userCoins.value = (userCoins.value - price).toInt();
                      getstorage.write("UserCoins", userCoins.value);
                      Get.back(); // close dialog
                      Get.back(); // close gift sheet
                      Fluttertoast.showToast(msg: "Gift sent successfully!");
                    } else {
                      Fluttertoast.showToast(msg: "Insufficient coins");
                    }
                  },
                );
              }),
        ),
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
                              border: Border.all(
                                  color: ThemeColor.pink, width: 1.2),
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
                              _showRecipientDialog(giftItem);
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

    Widget backDialog() {
      return Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 320,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
          decoration: BoxDecoration(
            color: const Color(0xFF161622),
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      // Keep (Dismiss dialog / keep staying in room, or minimize if active in overlay)
                      Navigator.of(context).pop();
                      if (globalRoomManager.activeRoom.value != null) {
                        globalRoomManager.minimizeRoom();
                      }
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: const BoxDecoration(
                            color: Color(0xFF821CED),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_fullscreen, color: Colors.white, size: 35),
                        ),
                        const SizedBox(height: 15),
                        const Text("Keep", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      // Exit
                      Navigator.of(context).pop(); // close the dialog
                      if (!_leaveSent) {
                        _leaveSent = true;
                        try {
                          if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && widget.liveHostId == userID) {
                            await liveStreamingController.closeLive(widget.liveRoomId);
                          }
                        } catch (e) {
                          log("Error closing live: $e");
                        }
                      }
                      globalRoomManager.closeRoom();
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      } else {
                        Get.back();
                      }
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: const BoxDecoration(
                            color: Color(0xFF821CED),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.power_settings_new, color: Colors.white, size: 35),
                        ),
                        const SizedBox(height: 15),
                        const Text("Exit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              const Text(
                "Follow the user, join next time!",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.purple.withOpacity(0.9),
                      Colors.blue.withOpacity(0.9)
                    ]),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.purple.withOpacity(0.5),
                          blurRadius: 20,
                          spreadRadius: 5)
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CachedNetworkImage(imageUrl: gift, height: 60, width: 60),
                      const SizedBox(width: 15),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(senderUserName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18)),
                          Text("Sent x$count",
                              style: const TextStyle(
                                  color: Colors.yellowAccent,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 24,
                                  fontStyle: FontStyle.italic)),
                        ],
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
}

class HostSeatWidget extends StatelessWidget {
  const HostSeatWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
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
              BoxShadow(
                  color: Colors.orange.withOpacity(0.5),
                  blurRadius: 15,
                  spreadRadius: 2),
            ],
          ),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(
                color: Colors.black, shape: BoxShape.circle),
            child: CircleAvatar(
              radius: 42,
              backgroundImage: NetworkImage(userProfile.value),
              backgroundColor: ThemeColor.white10,
            ),
          ),
        ),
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
      ],
    );
  }
}

class SeatWidget extends StatelessWidget {
  final int index;
  final dynamic seat;
  final RtcEngine engine;
  final String mongoId;
  final ClientRoleType role;
  final String? liveRoomId;
  final Function(int?)? onInvite;

  const SeatWidget({
    super.key,
    required this.index,
    required this.seat,
    required this.engine,
    required this.mongoId,
    required this.role,
    this.liveRoomId,
    this.onInvite,
  });

  @override
  Widget build(BuildContext context) {
    bool isMe = seat['userId'] == userID;
    bool isEmpty = seat['userId'] == null;
    bool isLocked = seat['isLocked'] == true;
    bool isHost = role == ClientRoleType.clientRoleBroadcaster;

    return GestureDetector(
      onTap: () {
        if (isLocked && !isHost) {
          Fluttertoast.showToast(msg: "This seat is locked by the host");
          return;
        }
        if (isEmpty) {
          if (isHost) {
            onInvite?.call(index);
          } else {
            liveSocket.emit("requestSeat", {
              "userId": userID,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": index,
            });
            Fluttertoast.showToast(msg: "Seat request sent to host");
          }
        } else if (isMe) {
          Get.defaultDialog(
            title: "Leave Stage",
            titleStyle: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
            content: const Text("Leave the stage?",
                style: TextStyle(color: ThemeColor.offwhite)),
            backgroundColor: const Color(0xFF1A1A2E),
            onConfirm: () {
              liveSocket
                  .emit("leaveSeat", {"mongoId": mongoId, "seatIndex": index});
              engine.setClientRole(role: ClientRoleType.clientRoleAudience);
              Get.back();
            },
          );
        } else {
          // Open profile dialog when tapping someone else on the seat
          Get.bottomSheet(
            ProfileDailog(
              userId: seat['userId'],
              isBroadcaster: isHost,
              liveRoomId: liveRoomId,
              onKick: () {
                liveSocket.emit("kickUser", {
                  "userId": seat['userId'],
                  "name": seat['name'] ?? "User",
                  "liveRoom": liveRoomId,
                });
              },
            ),
            isScrollControlled: true,
          );
        }
      },
      onLongPress: isHost
          ? () {
              liveSocket.emit("lockSeat", {
                "liveStreamingId": mongoId,
                "seatIndex": index,
                "lock": !isLocked,
              });
              Fluttertoast.showToast(
                  msg: isLocked ? "Seat unlocked" : "Seat locked");
            }
          : null,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                height: 60,
                width: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(35),
                  color: const Color(0xFF151525),
                  border: Border.all(
                    color: isMe
                        ? ThemeColor.pink
                        : (isEmpty
                            ? (isLocked ? Colors.redAccent : ThemeColor.white24)
                            : Colors.white60),
                    width: isMe ? 2.5 : 2.0,
                  ),
                  boxShadow: isMe
                      ? [
                          BoxShadow(
                              color: ThemeColor.pink.withOpacity(0.3),
                              blurRadius: 8)
                        ]
                      : (isLocked
                          ? [
                              BoxShadow(
                                  color: Colors.redAccent.withOpacity(0.2),
                                  blurRadius: 5)
                            ]
                          : null),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(35),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) =>
                        ScaleTransition(scale: animation, child: child),
                    child: isLocked && isEmpty
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            key: const ValueKey('lock'),
                            children: [
                              const Icon(Icons.lock_rounded,
                                  color: Colors.redAccent, size: 24),
                              const Text("LOCKED",
                                  style: TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 6,
                                      fontWeight: FontWeight.bold)),
                            ],
                          )
                            : (isEmpty
                            ? Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                key: const ValueKey('join'),
                                children: [
                                  Icon(Icons.mic_none,
                                      color: ThemeColor.pink.withOpacity(0.8),
                                      size: 24),
                                ],
                              )
                            : (seat['profileImage'] != null &&
                                    seat['profileImage'] != "")
                                ? CachedNetworkImage(
                                    imageUrl: seat['profileImage'],
                                    fit: BoxFit.cover,
                                    key: const ValueKey('image'),
                                    placeholder: (c, u) => const Icon(
                                        Icons.person,
                                        color: ThemeColor.white54),
                                  )
                                : const Icon(Icons.person,
                                    color: ThemeColor.white54,
                                    size: 40,
                                    key: ValueKey('person'))),
                  ),
                ),
              ),
              if (!isEmpty && seat['isMuted'] == true)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                        color: Colors.red, shape: BoxShape.circle),
                    child: const Icon(Icons.mic_off,
                        color: Colors.white, size: 12),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (!isEmpty) ...[
            SizedBox(
              width: 70,
              child: Text(
                seat['name'] ?? "User",
                style: const TextStyle(
                    color: ThemeColor.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(
              width: 74,
              child: Text(
                () {
                  final uq = (seat['uniqueId'] ?? "").toString().trim();
                  if (uq.isNotEmpty && uq != "null") return "ID:$uq";
                  final uid = (seat['userId'] ?? "").toString().trim();
                  return uid.isNotEmpty ? "ID:${uid.length > 7 ? uid.substring(0, 7) : uid}" : "";
                }(),
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 7.5,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class ReactionItem extends StatefulWidget {
  final String emoji;
  final VoidCallback? onComplete;
  const ReactionItem({super.key, required this.emoji, this.onComplete});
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
        AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _yAnimation = Tween<double>(begin: 0, end: -600).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    final random = math.Random();
    double endX = (random.nextDouble() * 300) - 150;

    _xAnimation = Tween<double>(begin: 0, end: endX)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _controller, curve: const Interval(0.6, 1.0)));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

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
          bottom: 100, // Fixed bottom anchor
          left: (MediaQuery.of(context).size.width / 2 -
              25), // Fixed center anchor
          child: Transform.translate(
            offset: Offset(_xAnimation.value, _yAnimation.value),
            child: Opacity(
              opacity: _fadeAnimation.value,
              child: Text(widget.emoji, style: const TextStyle(fontSize: 45)),
            ),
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
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.pinkAccent, Colors.pink, Colors.redAccent],
      ).createShader(ui.Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2);

    Path path = Path();
    double width = size.width;
    double height = size.height;

    path.moveTo(width / 2, height * 0.35);
    path.cubicTo(width * 0.2, height * 0.05, -width * 0.25, height * 0.6,
        width * 0.5, height * 0.95);
    path.cubicTo(width * 1.25, height * 0.6, width * 0.8, height * 0.05,
        width / 2, height * 0.35);

    canvas.drawShadow(path.shift(const Offset(0, 4)),
        Colors.pinkAccent.withOpacity(0.5), 10, true);
    canvas.drawPath(path, paint);

    Paint borderPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.white70, Colors.pinkAccent, Colors.white70],
      ).createShader(ui.Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class InfinityPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    double w = size.width;
    double h = size.height;

    Paint paint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.blueAccent, Colors.purpleAccent, Colors.blueAccent],
      ).createShader(ui.Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    Path infinityPath = Path();
    double centerX = w / 2;
    double centerY = h / 2;
    double loopRadius = w / 4;

    infinityPath.moveTo(centerX, centerY);
    infinityPath.cubicTo(
        centerX + loopRadius,
        centerY - loopRadius,
        centerX + loopRadius * 2,
        centerY - loopRadius,
        centerX + loopRadius * 2,
        centerY);
    infinityPath.cubicTo(centerX + loopRadius * 2, centerY + loopRadius,
        centerX + loopRadius, centerY + loopRadius, centerX, centerY);
    infinityPath.cubicTo(
        centerX - loopRadius,
        centerY - loopRadius,
        centerX - loopRadius * 2,
        centerY - loopRadius,
        centerX - loopRadius * 2,
        centerY);
    infinityPath.cubicTo(centerX - loopRadius * 2, centerY + loopRadius,
        centerX - loopRadius, centerY + loopRadius, centerX, centerY);

    canvas.drawPath(
        infinityPath,
        Paint()
          ..color = Colors.blueAccent.withOpacity(0.2)
          ..style = PaintingStyle.fill
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));

    canvas.drawPath(infinityPath, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
