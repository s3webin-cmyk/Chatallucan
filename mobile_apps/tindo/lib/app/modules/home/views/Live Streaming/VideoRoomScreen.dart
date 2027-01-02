import 'AudioLiveScreen.dart';
import 'LuxuryGiftSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'PkRewardDialog.dart';
import 'LuxuryEmojiSheet.dart';
import 'RoomTreasureChestBottomSheet.dart';
import 'RoomTasksBottomSheet.dart';
import 'RoomShareBottomSheet.dart';
import 'GiftPkOverlay.dart';
import 'RoomTasksDialog.dart';
import 'PKBattleBottomSheet.dart';
import 'IntimacyTreasureBottomSheet.dart';
import 'ShareRoomBottomSheet.dart';
import 'MemberGroupBottomSheet.dart';
import 'RoomProfileBottomSheet.dart';
import 'RoomAnnouncementScreen.dart';
import 'RoomMusicBottomSheet.dart';
import 'TruthDareAudioScreen.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/RoomLevelRules.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:video_player/video_player.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/services/diag_log.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/custom/seat_request_dialog.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/LiveStreaming_controller.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/data/Model/CenterTab_Model/HostComment_Model.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/UserliveProfileDailog.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'AdminRoomControlsBottomSheet.dart';
import 'YouTubeSearchBottomSheet.dart';
import 'RoomYouTubePlayerWidget.dart';

class VideoRoomScreen extends StatefulWidget {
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
  final String? roomNumber;

  const VideoRoomScreen({
    Key? key,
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
    this.roomNumber,
  }) : super(key: key);

  @override
  State<VideoRoomScreen> createState() => _VideoRoomScreenState();
}

class _VideoRoomScreenState extends State<VideoRoomScreen> {
  bool _isHostOffline = false;
  bool _isExitingRoom = false;
  bool _leaveSent = false;
  bool _switchingToOtherRoom = false;
  bool _isEntryAuthorized = false;
  String? _currentRoomTitle;
  String? _currentRoomImage;
  String? _roomNumber;
  final List<HostComment> _roomComments = [];
  final Set<String> _pendingSeatRequestUsers = {};

  void _addRoomComment(HostComment comment) {
    if (comment.msgId.isNotEmpty && _roomComments.any((c) => c.msgId == comment.msgId)) {
      return;
    }
    _roomComments.insert(0, comment);
    if (_roomComments.length > 40) {
      _roomComments.removeRange(40, _roomComments.length);
    }
  }
  String? _announcement = "Welcome everyone! Let's chat and have fun together!";
  int _staySeconds = 0;
  int _chatMessagesCount = 0;
  int _giftCount = 0;
  int _shareCount = 0;
  Timer? _stayTimer;

  String get displayHostName {
    if (_currentRoomTitle != null && _currentRoomTitle!.isNotEmpty) {
      return _currentRoomTitle!;
    }
    if (widget.liveHostId == userID) {
      return userName.isNotEmpty ? userName : "Host";
    }
    if (widget.liveHostName != null && widget.liveHostName!.isNotEmpty) {
      return widget.liveHostName!;
    }
    if (widget.channelName.isNotEmpty && !RegExp(r'^[0-9a-fA-F]{16,}$').hasMatch(widget.channelName)) {
      return widget.channelName;
    }
    return "Host";
  }

  String get displayHostImage {
    if (_currentRoomImage != null && _currentRoomImage!.isNotEmpty) {
      return _currentRoomImage!;
    }
    if (widget.liveHostId == userID) {
      return userProfile.value;
    }
    return widget.liveHostImage ?? "";
  }

  void _handleSendLuxuryGift(LuxuryGiftModel gift, String recipientId, String recipientName, String recipientImage, int multiplier) {
    if (recipientId.isEmpty) {
      Fluttertoast.showToast(msg: "Please select a recipient.");
      return;
    }
    try {
      liveSocket.emit("UserGift", {
        "liveStreamingId": widget.liveRoomId,
        "liveRoom": widget.liveRoomId,
        "user": userName,
        "image": userProfile.value,
        "userID": userID,
        "senderUserId": userID,
        "senderUserName": userName,
        "senderUserImage": userProfile.value,
        "receiverId": recipientId,
        "receiverUserId": recipientId,
        "receiverUserName": recipientName,
        "gift": {
          "_id": gift.id,
          "name": gift.name,
          "image": gift.image,
          "animation": gift.animation,
          "animationType": gift.animationType,
          "animationStyle": gift.animationStyle,
          "coin": gift.diamondPrice,
        },
        "coin": gift.diamondEquivalentFor(gift.selectedCurrency, multiplier),
        "count": multiplier,
        "currencyType": gift.selectedCurrency,
        "isDiamond": gift.selectedCurrency != "coin",
      });
    } catch (e) {
      log("Socket emit gift error: $e");
    }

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

    try {
      setState(() {
        _addRoomComment(HostComment(
          user: userName,
          message: "sent ${gift.name} x$multiplier to $recipientName 🎁💎",
          image: userProfile.value,
          userID: userID,
        ));
      });
    } catch (_) {}

    Fluttertoast.showToast(msg: "Sent ${gift.name} x$multiplier!");
  }

  void _safeExitRoom({String? toastMsg}) {
    if (_isExitingRoom) return;
    _isExitingRoom = true;
    if (toastMsg != null && toastMsg.isNotEmpty) {
      Fluttertoast.showToast(
        msg: toastMsg,
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.CENTER,
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
        fontSize: 15.0,
      );
    }
    try {
      RoomMusicController.to.stopMusic();
    } catch (_) {}
    globalRoomManager.closeRoom(callerWidget: widget);
    globalRoomManager.exitRoomToApp(
      context: mounted ? context : null,
      fallbackHome: () => const MyApp(),
    );
  }

  Widget? _activeGiftAnimation;

  RtcEngine? _engine;
  io.Socket? _mySocket;
  final _users = <int>[];
  bool _isEngineInitialized = false;
  bool muted = false;
  bool isMicMuted = false;
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());
  TextEditingController commentController = TextEditingController();

  VideoPlayerController? _videoPlayerController;
  bool _isVideoPaused = false;
  String _currentVideoUrl = "https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4";
  String? _currentYoutubeVideoId;
  
  // 10-30 Seats arranged as rows of 5 (All unlocked with mics by default)
  int activeMicCount = 10;
  String activeSkin = "Nature";
  int _roomLevel = 1;
  String _roomMode = "videoRoom";
  String _micPermission = "Everyone";
  String _roomEnterPermission = "Everyone";
  List<dynamic> _roomAdmins = [];
  String _musicTrackName = "";
  bool _isMusicPlaying = false;
  bool _entryCheckRan = false;
  String _roomFrame = "";
  bool _isFollowingRoom = false;

  bool get _isHostOrRoomAdmin =>
      widget.liveHostId == userID ||
      isAppAdmin.value ||
      parseSafeBool(getstorage.read("isAppAdmin")) ||
      _roomAdmins.any((a) => a.toString() == userID.toString());

  String _getSkinImage(String skinName) {
    return RemoteAssetService.instance.resolveSkinImage(skinName);
  }

  List seats = List.generate(20, (index) => <String, dynamic>{
    "userId": null,
    "name": null,
    "isMuted": false,
    "isLocked": false, // All seats default to open mics
    "profileImage": null
  });

  // PK Battle State
  bool _pkActive = false;
  bool _pkPendingApproval = false;
  String _pkBattleId = '';
  bool _pkInForfeit = false;
  int _forfeitSecondsLeft = 60;
  Timer? _forfeitTimer;
  String _pkPunishmentDare = '';
  String _pkWinnerName = '';
  String _pkWinnerId = '';
  String _pkChallenger1 = "";
  String _pkChallenger1Id = "";
  String _pkChallenger1Image = "";
  int _pkScore1 = 0;
  String _pkChallenger2 = "";
  String _pkChallenger2Id = "";
  String _pkChallenger2Image = "";
  int _pkScore2 = 0;
  int _pkSecondsLeft = 180;
  Timer? _pkTimer;
  int _pkPowerBar = 0;

  // Real Dynamic Room State
  int _roomScore = 0;
  List<dynamic> _roomViewers = [];

  final List<ReactionItem> _reactions = [];

  @override
  void initState() {
    super.initState();
    if (widget.roomTitle != null && widget.roomTitle!.trim().isNotEmpty) {
      _currentRoomTitle = widget.roomTitle!.trim();
    } else if (widget.liveHostId == userID) {
      final savedName = (getstorage.read("RoomName") ?? "").toString().trim();
      if (savedName.isNotEmpty) _currentRoomTitle = savedName;
    }
    if (widget.roomNumber != null && widget.roomNumber!.trim().isNotEmpty) {
      _roomNumber = widget.roomNumber!.trim();
    }
    globalRoomManager.openRoom(
      widget,
      roomId: widget.mongoID.isNotEmpty ? widget.mongoID : widget.liveRoomId,
      image: userProfile.value,
      name: userName.isNotEmpty ? userName : "Live Room",
      onLeave: () {
        if (_switchingToOtherRoom || _leaveSent) return;
        _leaveSent = true;
        try {
          RoomMusicController.to.stopMusic();
          if (widget.liveHostId == userID) {
            _mySocket?.emit("endRoom", {
              "liveRoom": widget.liveRoomId,
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
              "callerId": userID,
              "isHostExit": true,
              "isAdminClose": false,
            });
            liveStreamingController.closeLive(
              widget.liveRoomId,
              liveUserMongoId: widget.mongoID,
              userId: userID,
              isAdminClose: false,
            );
          } else {
            _mySocket?.emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
            });
          }
          releaseAgoraEngineSafely(_engine);
          final sock = _mySocket;
          _mySocket = null;
          Future.delayed(const Duration(milliseconds: 250), () {
            try {
              sock?.clearListeners();
              sock?.disconnect();
              sock?.dispose();
            } catch (_) {}
          });
        } catch (_) {}
      },
    );
    _startVideoRoomAfterEntryGate();

    // Auto-seat host on seat 0 if host ID is provided
    if (widget.liveHostId.isNotEmpty) {
      seats[0]["userId"] = widget.liveHostId;
      seats[0]["name"] = (widget.liveHostName != null && widget.liveHostName!.isNotEmpty) ? widget.liveHostName : (widget.liveHostId == userID ? userName : "Host");
      seats[0]["profileImage"] = (widget.liveHostImage != null && widget.liveHostImage!.isNotEmpty) ? widget.liveHostImage : (widget.liveHostId == userID ? userProfile.value : "");
      seats[0]["isMuted"] = false;
    }

    // Play default video safely
    _initVideoPlayer(_currentVideoUrl);

    // Start with clean room-scoped chat board (no system spam)
    _roomComments.clear();

    _stayTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) _staySeconds++;
    });
  }

  Future<void> _startVideoRoomAfterEntryGate() async {
    final bool isPrivileged = widget.liveHostId == userID ||
        isAppAdmin.value ||
        parseSafeBool(getstorage.read("isAppAdmin"));
    if (isPrivileged) {
      _isEntryAuthorized = true;
      _entryCheckRan = true;
      _fetchHostDetailsIfNeeded();
      _initAgora();
      _initSocket();
      return;
    }

    final targetId = widget.mongoID.isNotEmpty ? widget.mongoID : widget.liveRoomId;
    final allowed = await RoomPermissionHelper.verifyRoomEntry(
      liveStreamingId: targetId,
      hostId: widget.liveHostId,
      hostName: displayHostName,
    );
    if (!mounted) return;
    if (!allowed) {
      _safeExitRoom();
      return;
    }
    setState(() {
      _isEntryAuthorized = true;
      _entryCheckRan = true;
    });
    _fetchHostDetailsIfNeeded();
    _initAgora();
    _initSocket();
  }

  String? _extractYouTubeVideoId(String url) {
    if (url.isEmpty) return null;
    final trimmed = url.trim();
    if (trimmed.length == 11 && RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(trimmed)) {
      return trimmed;
    }
    final regExp = RegExp(
      r'(?:https?:\/\/)?(?:www\.|m\.|music\.)?(?:youtube\.com\/(?:watch\?(?:.*&)?v=|embed\/|v\/|shorts\/|live\/)|youtu\.be\/)([a-zA-Z0-9_-]{11})',
      caseSensitive: false,
    );
    final match = regExp.firstMatch(trimmed);
    if (match != null && match.groupCount >= 1) {
      return match.group(1);
    }
    return null;
  }

  void _initVideoPlayer(String url, {bool isLocal = false, String? ytId}) {
    final extractedYt = ytId ?? _extractYouTubeVideoId(url);
    if (extractedYt != null) {
      try {
        if (_videoPlayerController != null) {
          _videoPlayerController!.dispose().catchError((_) {});
          _videoPlayerController = null;
        }
      } catch (_) {}
      setState(() {
        _currentVideoUrl = url;
        _currentYoutubeVideoId = extractedYt;
        _isVideoPaused = false;
      });
      return;
    }

    _currentYoutubeVideoId = null;
    try {
      if (_videoPlayerController != null) {
        _videoPlayerController!.dispose().catchError((_) {});
        _videoPlayerController = null;
      }
    } catch (_) {}
    
    _currentVideoUrl = url;
    
    try {
      if (isLocal) {
        _videoPlayerController = VideoPlayerController.file(
          File(url),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        )
          ..initialize().then((_) {
            if (mounted) {
              setState(() {});
              try {
                _videoPlayerController?.setLooping(true);
                _videoPlayerController?.play();
              } catch (_) {}
            }
            _isVideoPaused = false;
          }).catchError((e) {
            log("Video file init error: $e");
            if (mounted) setState(() {});
          });
      } else {
        final parsedUri = Uri.tryParse(url);
        if (parsedUri != null) {
          _videoPlayerController = VideoPlayerController.networkUrl(
            parsedUri,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          )
            ..initialize().then((_) {
              if (mounted) {
                setState(() {});
                try {
                  _videoPlayerController?.setLooping(true);
                  _videoPlayerController?.play();
                } catch (_) {}
              }
              _isVideoPaused = false;
            }).catchError((e) {
              log("Video network init error: $e");
              if (mounted) setState(() {});
            });
        }
      }
    } catch (e) {
      log("Video setup error: $e");
    }
  }

  void _changeVideoUrlDialog() {
    if (widget.clientRole != ClientRoleType.clientRoleBroadcaster && !_isHostOrRoomAdmin) return;
    YouTubeSearchBottomSheet.show(
      context,
      onVideoSelected: (vUrl, ytId, title, thumb) {
        _initVideoPlayer(vUrl, ytId: ytId);
        try {
          liveSocket.emit("changeVideoUrl", {
            "liveRoom": widget.liveRoomId,
            "mongoId": widget.mongoID,
            "videoUrl": vUrl,
            "youtubeVideoId": ytId,
            "title": title,
            "thumbnail": thumb,
          });
        } catch (_) {}
      },
      onPickLocalFile: _pickVideo,
    );
  }

  Future<void> _pickVideo() async {
    if (widget.clientRole != ClientRoleType.clientRoleBroadcaster && !_isHostOrRoomAdmin) return;
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
      );
      if (result != null) {
        String? path = result.files.single.path;
        if (path != null) {
          _initVideoPlayer(path, isLocal: true);
        }
      }
    } catch (e) {
      log("Pick video error: $e");
    }
  }

  Future<void> _initAgora() async {
    try {
      if (isAgoraEngineUsable(globalRoomManager.activeEngine) &&
          globalRoomManager.activeChannelName == widget.channelName) {
        _engine = globalRoomManager.activeEngine!;
        if (mounted) setState(() => _isEngineInitialized = true);
        return;
      }

      if (globalRoomManager.activeEngine != null) {
        final oldEngine = globalRoomManager.activeEngine;
        globalRoomManager.activeEngine = null;
        globalRoomManager.activeChannelName = null;
        await releaseAgoraEngineSafely(oldEngine);
      }

      if (appId.isEmpty) {
        appId = getstorage.read("agoraKey") ?? "1157aaab348246c98c316680d6e8ebac";
      }
      if (appId.isEmpty) {
        appId = "1157aaab348246c98c316680d6e8ebac";
      }
      await requestPermissionsSafely([Permission.microphone], timeout: const Duration(seconds: 4));
      DiagLog.send("VIDEO_ROOM", "before RtcEngine.create appIdLen=${appId.length}");
      if (appId.isNotEmpty) {
        _engine = await createAndInitAgoraEngine(appId, channelId: widget.channelName);
        DiagLog.send("VIDEO_ROOM", "after RtcEngine.create");
        await _engine?.enableAudio();
        try {
          await _engine?.disableVideo();
        } catch (_) {}
        DiagLog.send("VIDEO_ROOM", "after enableAudio");
        await _engine?.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await _engine?.setClientRole(role: widget.clientRole);
        await enableAgoraSpeakerphone(_engine);
        _engine?.registerEventHandler(RtcEngineEventHandler(
          onError: (err, msg) {
            log("VideoRoom Agora Error: $err $msg");
          },
          onJoinChannelSuccess: (connection, elapsed) {
            enableAgoraSpeakerphone(_engine);
            if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
              try {
                _engine?.muteLocalAudioStream(isMicMuted);
              } catch (_) {}
            }
          },
        ));
        final String safeToken = (widget.token == "null") ? "" : widget.token;
        await _engine?.joinChannel(
          token: safeToken,
          channelId: widget.channelName,
          uid: 0,
          options: ChannelMediaOptions(
            channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
            clientRoleType: widget.clientRole,
            autoSubscribeAudio: true,
            publishMicrophoneTrack: widget.clientRole == ClientRoleType.clientRoleBroadcaster,
          ),
        );
        await enableAgoraSpeakerphone(_engine);
        DiagLog.send("VIDEO_ROOM", "after joinChannel");
        globalRoomManager.activeEngine = _engine;
        globalRoomManager.activeChannelName = widget.channelName;
        registerActiveAgoraChannel(_engine, widget.channelName);
      }
      if (mounted) setState(() => _isEngineInitialized = true);
    } catch (e) {
      log("Agora init error in VideoRoomScreen: $e");
      if (mounted) setState(() => _isEngineInitialized = true);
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
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .enableForceNew()
        .setQuery({"obj": obj});
    if (token.isNotEmpty) {
      builder
          .setAuth({'token': token})
          .setExtraHeaders({'Authorization': 'Bearer $token'});
    }
    final s = io.io(Constant.BASE_URL, builder.build());
    _mySocket = s;
    liveSocket = s;
    for (final ev in [
      "view",
      "comment",
      "chatCleared",
      "hostOfflineStatus",
      "roomEnded",
      "seatUpdate",
      "gift",
      "pkChallengeRequest",
      "pkBattleStarted",
      "pkScoreUpdate",
      "pkPunishmentAssigned",
      "pkBattleEnded",
      "pkChallengeDeclined",
      "roomSettingsUpdate",
      "roomExpUpdated",
      "roomModeChanged",
      "roomMusicState",
      "seatDenied",
      "videoUrlChanged",
      "roomDetailsUpdated",
      "userKickedByAdmin",
      "kickDenied",
      "kickUser",
      "kickedFromRoom",
      "blockUserFromRoom",
      "blockedFromRoom",
      "roomProfileUpdate",
    ]) {
      liveSocket.off(ev);
    }

    void emitJoinView() {
      try {
        liveSocket.emit("addView", {
          "liveStreamingId": widget.liveRoomId,
          "mongoId": widget.mongoID,
          "userId": userID,
          "name": userName.isNotEmpty ? userName : "User",
          "profileImage": userProfile.value,
        });
      } catch (_) {}
    }

    liveSocket.onConnect((_) {
      emitJoinView();
    });
    
    liveSocket.off("requestSeat");
    liveSocket.on("requestSeat", (data) {
      if (_isHostOrRoomAdmin && mounted) {
        final requesterId = data['userId']?.toString() ?? "";
        final requesterName = data['name']?.toString() ?? "A viewer";
        int requestedIndex = (data['seatIndex'] != null && data['seatIndex'] is int && data['seatIndex'] >= 0 && data['seatIndex'] < activeMicCount && data['seatIndex'] < seats.length)
            ? (data['seatIndex'] as int)
            : -1;
        showSeatRequestDialog(
          context: context,
          pendingUsers: _pendingSeatRequestUsers,
          requesterId: requesterId,
          requesterName: requesterName,
          seatLabel: requestedIndex >= 0 ? "Seat ${requestedIndex + 1}" : "a mic seat",
          onAccept: () {
            int emptyIndex = -1;
            if (requestedIndex >= 0) {
              final seatUser = seats[requestedIndex]["userId"];
              final bool isOccupied = seatUser != null && seatUser.toString().isNotEmpty && seatUser.toString() != "null";
              final bool isLocked = seats[requestedIndex]["isLocked"] == true;
              if (!isOccupied && !isLocked) {
                emptyIndex = requestedIndex;
              }
            }
            if (emptyIndex == -1) {
              for (int i = 0; i < activeMicCount && i < seats.length; i++) {
                final seatUser = seats[i]["userId"];
                final bool isOccupied = seatUser != null && seatUser.toString().isNotEmpty && seatUser.toString() != "null";
                final bool isLocked = seats[i]["isLocked"] == true;
                if (!isOccupied && !isLocked) {
                  emptyIndex = i;
                  break;
                }
              }
            }
            if (emptyIndex != -1) {
              liveSocket.emit("acceptSeat", {
                "userId": data['userId'],
                "seatIndex": emptyIndex,
                "liveRoom": widget.liveRoomId,
                "mongoId": widget.mongoID,
                "liveUserRoom": widget.liveHostId,
              });
              liveSocket.emit("joinSeat", {
                "liveRoom": widget.liveRoomId,
                "liveUserRoom": widget.liveHostId,
                "mongoId": widget.mongoID,
                "userId": data['userId'],
                "name": requesterName,
                "profileImage": data['image'] ?? data['profileImage'] ?? "",
                "seatIndex": emptyIndex,
                "agoraUID": data['agoraUID'] ?? 0,
              });
              Fluttertoast.showToast(msg: "Accepted seat request for $requesterName on Seat ${emptyIndex + 1}");
            } else {
              Fluttertoast.showToast(msg: "All mic seats are full or locked");
            }
          },
          onDecline: () {
            liveSocket.emit("declineSeat", {
              "userId": data['userId'],
              "liveRoom": widget.liveRoomId,
              "mongoId": widget.mongoID,
            });
          },
        );
      }
    });

    liveSocket.off("acceptSeat");
    liveSocket.on("acceptSeat", (data) async {
      if (data['userId'] != null && data['userId'].toString() == userID) {
        int targetIndex = data['seatIndex'] ?? 0;
        try {
          await promoteAgoraToBroadcasterSeat(_engine);
          setState(() {
            isMicMuted = false;
            if (targetIndex < seats.length) {
              seats[targetIndex]["userId"] = userID;
              seats[targetIndex]["uniqueId"] = userUniqueId;
              seats[targetIndex]["name"] = userName.isNotEmpty ? userName : "User";
              seats[targetIndex]["profileImage"] = userProfile.value;
              seats[targetIndex]["isMuted"] = false;
            }
          });
          liveSocket.emit("joinSeat", {
            "liveRoom": widget.liveRoomId,
            "liveUserRoom": widget.liveHostId,
            "mongoId": widget.mongoID,
            "userId": userID,
            "uniqueId": userUniqueId,
            "name": userName.isNotEmpty ? userName : "User",
            "profileImage": userProfile.value,
            "seatIndex": targetIndex,
            "agoraUID": 0,
          });
          Fluttertoast.showToast(msg: "Your seat request was accepted! You are now live on stage 🎙️");
        } catch (e) {
          log("Error joining accepted seat Agora: $e");
        }
      }
    });
    
    liveSocket.on("seatUpdate", (data) {
      if (mounted && data is List) {
        setState(() {
          List updated = List.from(data);
          while (updated.length < 20) {
            updated.add({
              "userId": null,
              "name": null,
              "isMuted": false,
              "isLocked": false,
              "profileImage": null,
            });
          }
          seats = updated;
        });
      }
    });

    liveSocket.on("view", (data) {
      final active = filterActiveViewers(data);
      if (mounted) {
        setState(() {
          _roomViewers = active;
        });
      }
    });

    liveSocket.off("giftRejected");
    liveSocket.on("giftRejected", (data) {
      if (!mounted) return;
      if (data is Map) {
        if (data["coin"] != null) userCoins.value = (data["coin"] as num).toInt();
        if (data["diamond"] != null) userDiamond.value = (data["diamond"] as num).toInt();
        if (data["vipCoinBalance"] != null) userVipCoins.value = (data["vipCoinBalance"] as num).toInt();
        if (data["starBalance"] != null) userVipStars.value = (data["starBalance"] as num).toInt();
        Fluttertoast.showToast(
          msg: (data["message"] ?? "Gift could not be sent").toString(),
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      }
    });

    liveSocket.on("gift", (data) {
      if (!mounted) return;
      try {
        if (data is List && data.isNotEmpty && data[0] == null) {
          final errMsg = (data.length > 1 ? data[1] : "Gift could not be sent").toString();
          Fluttertoast.showToast(msg: errMsg, backgroundColor: Colors.redAccent, textColor: Colors.white);
          return;
        }
        Map<String, dynamic> giftPayload = {};
        Map<String, dynamic> senderPayload = {};
        Map<String, dynamic> receiverPayload = {};

        if (data is List && data.isNotEmpty) {
          if (data[0] is Map) giftPayload = Map<String, dynamic>.from(data[0]);
          if (data.length > 1 && data[1] is Map) senderPayload = Map<String, dynamic>.from(data[1]);
          if (data.length > 2 && data[2] is Map) receiverPayload = Map<String, dynamic>.from(data[2]);
        } else if (data is Map) {
          giftPayload = Map<String, dynamic>.from(data);
        }
        if (giftPayload.isEmpty && senderPayload.isEmpty) return;

        String sName = giftPayload["senderUserName"] ?? senderPayload["name"] ?? giftPayload["user"] ?? "User";
        String sId = giftPayload["senderUserId"] ?? senderPayload["_id"]?.toString() ?? giftPayload["userID"] ?? "";
        String sImage = giftPayload["senderUserImage"] ?? senderPayload["profileImage"] ?? giftPayload["image"] ?? "";
        
        String rName = giftPayload["receiverUserName"] ?? receiverPayload["name"] ?? "Host";
        String rId = giftPayload["receiverUserId"] ?? receiverPayload["_id"]?.toString() ?? widget.liveHostId;
        
        var giftObj = giftPayload["gift"];
        String gName = (giftObj is Map ? giftObj["name"] : null) ?? "Gift";
        String gImage = (giftObj is Map ? giftObj["image"] : null) ?? "";
        String gAnim = (giftObj is Map ? giftObj["animation"]?.toString() : null) ?? "";
        String gAnimType = (giftObj is Map ? giftObj["animationType"]?.toString() : null) ?? "none";
        String gAnimStyle = (giftObj is Map ? giftObj["animationStyle"]?.toString() : null) ?? "pulse_aura";
        int gCoin = int.tryParse(giftPayload["coin"]?.toString() ?? "") ?? 10;
        int multiplier = int.tryParse(giftPayload["count"]?.toString() ?? "") ?? 1;

        setState(() {
          _roomScore += gCoin;

          if ((rId == userID || rId == "ALL_STAGE") && sId != userID) {
            final recMsg = "🎁 $sName sent you $gName x$multiplier!";
            Fluttertoast.showToast(
              msg: recMsg,
              backgroundColor: const Color(0xFF6B48FF),
              textColor: Colors.white,
              toastLength: Toast.LENGTH_LONG,
            );
            Get.snackbar(
              "🎁 Gift Received!",
              recMsg,
              snackPosition: SnackPosition.TOP,
              backgroundColor: const Color(0xFF6B48FF),
              colorText: Colors.white,
              duration: const Duration(seconds: 3),
            );
          } else if (sId == userID) {
            Fluttertoast.showToast(
              msg: "🎁 Sent $gName x$multiplier to $rName!",
              backgroundColor: const Color(0xFF7B3AF5),
              textColor: Colors.white,
            );
          }

          // Trigger luxury animation overlay for ALL participants in the room
          _activeGiftAnimation = GiftAnimationOverlay(
            senderName: sName,
            senderImage: sImage,
            recipientName: rName,
            giftName: gName,
            giftImage: gImage,
            animationUrl: gAnim,
            animationType: gAnimType,
            animationStyle: gAnimStyle,
            isAsset: gImage.startsWith("Images/") || gImage.startsWith("assets/"),
            multiplier: multiplier,
            onDismiss: () {
              if (mounted) setState(() => _activeGiftAnimation = null);
            },
          );

          // Add to chat list consistently (avoiding only back-to-back duplicate echo)
          final expectedText = "sent $gName x$multiplier to $rName 🎁💎";
          final recentSame = _roomComments.isNotEmpty &&
              _roomComments.first.userID == sId &&
              _roomComments.first.message == expectedText;
          if (!recentSame) {
            _addRoomComment(HostComment(
              image: sImage,
              user: sName,
              message: "sent $gName x$multiplier to $rName 🎁💎",
              userID: sId,
              totalViews: 0,
            ));
          }

          // PK Battle Integration
          if (_pkActive) {
            if (rId == _pkChallenger1Id || rId == widget.liveHostId) {
              _pkScore1 += gCoin;
            } else if (rId == _pkChallenger2Id) {
              _pkScore2 += gCoin;
            }
          }
        });
      } catch (e) {
        log("Error in VideoRoomScreen gift handler: $e");
      }
    });

    liveSocket.on("pkChallengeRequest", (data) {
      if (mounted && (userID == widget.liveHostId || userID == data['challengeeId'])) {
        _showHostPKApprovalDialog(Map<String, dynamic>.from(data));
      }
    });

    liveSocket.on("pkBattleStarted", (data) {
      if (mounted) {
        _startPKBattle(
          p1Name: data['p1Name'] ?? 'Host A',
          p1Id: data['p1Id'] ?? '',
          p1Image: data['p1Image'] ?? '',
          p2Name: data['p2Name'] ?? 'Host B',
          p2Id: data['p2Id'] ?? '',
          p2Image: data['p2Image'] ?? '',
          duration: int.tryParse(data['durationSeconds']?.toString() ?? '180') ?? 180,
          battleId: data['battleId']?.toString() ?? '',
        );
      }
    });

    liveSocket.on("pkScoreUpdate", (data) {
      if (mounted && _pkActive && data is Map) {
        final scores = AudioLiveScreen.parsePkScoreUpdate(data);
        setState(() {
          if (scores['score1'] != null) _pkScore1 = scores['score1']!;
          if (scores['score2'] != null) _pkScore2 = scores['score2']!;
        });
      }
    });

    liveSocket.on("pkPunishmentAssigned", (data) {
      if (mounted && data is Map) {
        setState(() {
          _pkPunishmentDare = AudioLiveScreen.parsePkPunishment(data);
        });
        Fluttertoast.showToast(msg: "Dare assigned: $_pkPunishmentDare 🎭", toastLength: Toast.LENGTH_LONG);
      }
    });

    liveSocket.on("pkBattleEnded", (data) {
      if (mounted) {
        if (data['winnerId'] == userID) {
          PkRewardDialog.show(context, diamondCount: 15);
        }
      }
    });

    liveSocket.on("pkChallengeDeclined", (data) {
      if (mounted) {
        setState(() => _pkPendingApproval = false);
        Fluttertoast.showToast(msg: "${data['declinedBy'] ?? 'Host'} declined the PK challenge.");
      }
    });

    liveSocket.off("roomEnded");
    liveSocket.on("roomEnded", (data) {
      log("Received roomEnded in VideoRoomScreen: $data");
      final endedId = (data is Map ? (data['liveStreamingId'] ?? data['mongoId'] ?? data['liveRoom'] ?? '') : '').toString().trim();
      if (endedId.isNotEmpty &&
          endedId != widget.liveRoomId &&
          endedId != widget.mongoID &&
          endedId != widget.channelName) {
        return;
      }
      if (widget.liveHostId != userID && mounted) {
        _safeExitRoom(toastMsg: "The host has ended this live room.");
      }
    });

    // Register this user as a real active viewer
    try {
      liveSocket.emit("addView", {
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
      });
    } catch (_) {}

    liveSocket.on("roomSettingsUpdate", (data) {
      if (mounted && data != null) {
        setState(() {
          if (data['roomSkin'] != null || data['backgroundSkin'] != null) {
            activeSkin = data['roomSkin'] ?? data['backgroundSkin'];
          }
          if (data['micCount'] != null) {
            final parsedMic = int.tryParse(data['micCount'].toString()) ?? activeMicCount;
            activeMicCount = parsedMic.clamp(1, RoomLevelRules.maxSeatsCap);
            while (seats.length < activeMicCount) {
              seats.add({
                "userId": null,
                "name": null,
                "isMuted": false,
                "isLocked": false,
                "profileImage": null,
              });
            }
          }
          if (data['micPermission'] != null) {
            _micPermission = data['micPermission'].toString();
          }
          if (data['roomEnterPermission'] != null) {
            _roomEnterPermission = data['roomEnterPermission'].toString();
          }
          if (data['roomLevel'] != null) {
            _roomLevel = int.tryParse(data['roomLevel'].toString()) ?? _roomLevel;
          }
          if (data['mode'] != null && data['mode'].toString().isNotEmpty) {
            _roomMode = data['mode'].toString();
          }
          if (data['roomFrame'] != null) {
            _roomFrame = data['roomFrame'].toString();
          }
          final rn = data['roomName']?.toString().trim() ?? "";
          final rt = data['roomTitle']?.toString().trim() ?? "";
          final resolved = rn.isNotEmpty ? rn : rt;
          if (resolved.isNotEmpty) {
            _currentRoomTitle = resolved;
            if (widget.liveHostId == userID && resolved.toLowerCase() != "hey!come and lets chat") {
              getstorage.write("RoomName", resolved);
            }
          }
        });
      }
    });

    liveSocket.on("roomExpUpdated", (data) {
      if (mounted && data != null) {
        setState(() {
          _roomLevel = int.tryParse((data['roomLevel'] ?? _roomLevel).toString()) ?? _roomLevel;
        });
      }
    });

    liveSocket.on("roomModeChanged", (data) {
      if (mounted && data != null) {
        final mode = data['mode']?.toString() ?? "";
        if (mode == "music") {
          setState(() {
            _roomMode = "music";
            if (data['trackName'] != null) _musicTrackName = data['trackName'].toString();
            _isMusicPlaying = data['isPlaying'] == true;
          });
        } else if (mode.isNotEmpty) {
          setState(() => _roomMode = mode);
        }
      }
    });

    liveSocket.on("roomMusicState", (data) {
      if (mounted && data != null) {
        setState(() {
          _roomMode = "music";
          _musicTrackName = (data['trackName'] ?? _musicTrackName).toString();
          _isMusicPlaying = data['isPlaying'] == true;
        });
      }
    });

    liveSocket.on("seatDenied", (data) {
      if (mounted && data != null) {
        Fluttertoast.showToast(
          msg: (data['message'] ?? "Mic permission restricted").toString(),
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      }
    });

    liveSocket.on("videoUrlChanged", (data) {
      if (mounted && data != null) {
        final vUrl = data['videoUrl']?.toString() ?? "";
        final ytId = data['youtubeVideoId']?.toString();
        if (vUrl.isNotEmpty &&
            (vUrl != _currentVideoUrl ||
                (ytId != null && ytId.isNotEmpty && ytId != _currentYoutubeVideoId))) {
          _initVideoPlayer(vUrl, ytId: ytId);
        } else if (ytId != null && ytId.isNotEmpty && ytId != _currentYoutubeVideoId) {
          _initVideoPlayer("https://www.youtube.com/watch?v=$ytId", ytId: ytId);
        }
      }
    });

    liveSocket.on("hostOfflineStatus", (data) {
      if (mounted) {
        setState(() {
          _isHostOffline = data != null && data["isHostOffline"] == true;
        });
        Fluttertoast.showToast(msg: "The host is offline. The room remains active under Admin supervision.");
      }
    });

    liveSocket.on("roomDetailsUpdated", (data) {
      if (mounted && data != null) {
        setState(() {
          final rt = data["roomTitle"]?.toString().trim() ?? "";
          if (rt.isNotEmpty) {
            _currentRoomTitle = rt;
            if (widget.liveHostId == userID && rt.toLowerCase() != "hey!come and lets chat") {
              getstorage.write("RoomName", rt);
            }
          }
        });
      }
    });

    liveSocket.on("userKickedByAdmin", (data) {
      if (mounted) {
        Fluttertoast.showToast(msg: data?["message"] ?? "You were removed from this room by the Admin.");
        Get.back();
      }
    });

    liveSocket.on("comment", (data) {
      if (mounted && data is Map) {
        final msgRoom = (data["liveStreamingId"] ?? data["liveRoom"] ?? "").toString();
        if (msgRoom.isNotEmpty && msgRoom != widget.liveRoomId && msgRoom != widget.mongoID) {
          return;
        }
        final senderName = (data["user"] ?? "").toString().trim();
        if (senderName.isEmpty || senderName.toLowerCase() == "system") {
          return;
        }
        setState(() {
          _addRoomComment(HostComment(
            message: (data["message"] ?? "").toString(),
            user: senderName,
            image: (data["image"] ?? "").toString(),
            userID: (data["userID"] ?? "").toString(),
            totalViews: int.tryParse((data["totalViews"] ?? 0).toString()) ?? 0,
            level: data["level"] ?? 1,
            vipLevel: int.tryParse((data["vipLevel"] ?? 0).toString()) ?? 0,
            chatBubble: (data["chatBubble"] ?? "").toString(),
            msgId: (data["msgId"] ?? data["clientMsgId"] ?? "").toString(),
          ));
        });
      }
    });
    liveSocket.connect();
    if (liveSocket.connected) {
      liveSocket.emit("addView", {
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
      });
    }

    liveSocket.on("chatCleared", (data) {
      if (mounted) {
        final msgRoom = data is Map ? (data["liveStreamingId"] ?? data["liveRoom"] ?? "").toString() : "";
        if (msgRoom.isNotEmpty && msgRoom != widget.liveRoomId && msgRoom != widget.mongoID) {
          return;
        }
        setState(() {
          _roomComments.clear();
          dummyCommentList.clear();
          _announcement = "";
        });
      }
    });

    liveSocket.on("kickDenied", (data) {
      if (mounted && data != null) {
        Fluttertoast.showToast(
          msg: (data["message"] ?? "Room owner cannot be kicked or blocked!").toString(),
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      }
    });

    liveSocket.on("kickUser", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null) {
        if (data["userId"].toString() == userID) {
          try {
            await _engine?.muteLocalAudioStream(true);
            await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
          } catch (_) {}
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
                seat["userName"] = null;
                seat["userImage"] = null;
                seat["isMute"] = false;
              }
            }
          });
        }
      }
    });

    liveSocket.on("kickedFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null && data["userId"].toString() == userID) {
        try {
          await _engine?.muteLocalAudioStream(true);
          await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
        } catch (_) {}
        Fluttertoast.showToast(
          msg: "You have been kicked from the room by the host.",
          backgroundColor: Colors.red,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
        Get.back();
      }
    });

    liveSocket.on("blockUserFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null) {
        if (data["userId"].toString() == userID) {
          try {
            await _engine?.muteLocalAudioStream(true);
            await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
          } catch (_) {}
          Fluttertoast.showToast(
            msg: "You have been blocked from this room by the host.",
            backgroundColor: Colors.red,
            textColor: Colors.white,
            toastLength: Toast.LENGTH_LONG,
          );
          Get.back();
        } else {
          Fluttertoast.showToast(msg: "${data["name"] ?? "A user"} was blocked and removed.");
          setState(() {
            for (var seat in seats) {
              if (seat["userId"] != null && seat["userId"].toString() == data["userId"].toString()) {
                seat["userId"] = null;
                seat["userName"] = null;
                seat["userImage"] = null;
                seat["isMute"] = false;
              }
            }
          });
        }
      }
    });

    liveSocket.on("blockedFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null && data["userId"].toString() == userID) {
        try {
          await _engine?.muteLocalAudioStream(true);
          await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
        } catch (_) {}
        Fluttertoast.showToast(
          msg: "You have been blocked from this room by the host.",
          backgroundColor: Colors.red,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
        Get.back();
      }
    });

    liveSocket.off("reaction");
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

    liveSocket.on("roomProfileUpdate", (data) {
      if (mounted && data != null) {
        setState(() {
          final rn = data["roomName"]?.toString().trim() ?? "";
          final rt = data["roomTitle"]?.toString().trim() ?? "";
          final resolved = rn.isNotEmpty ? rn : rt;
          if (resolved.isNotEmpty) {
            _currentRoomTitle = resolved;
            if (widget.liveHostId == userID && resolved.toLowerCase() != "hey!come and lets chat") {
              getstorage.write("RoomName", resolved);
            }
          }
          if (data["roomImage"] != null) _currentRoomImage = data["roomImage"].toString();
          if (data["announcement"] != null) _announcement = data["announcement"].toString();
        });
      }
    });
  }

  Future<void> _fetchHostDetailsIfNeeded() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        if (data['status'] == true && data['profile'] != null) {
          final p = data['profile'];
          if (mounted) {
            setState(() {
              final rNum = p['roomNumber']?.toString().trim() ?? "";
              if (rNum.isNotEmpty && rNum != "null") {
                _roomNumber = rNum;
              }
              final pName = p['roomName']?.toString().trim() ?? "";
              final pTitle = p['roomTitle']?.toString().trim() ?? "";
              final resolvedRoomTitle = pName.isNotEmpty ? pName : pTitle;
              if (resolvedRoomTitle.isNotEmpty &&
                  (resolvedRoomTitle.toLowerCase() != "hey!come and lets chat" ||
                      _currentRoomTitle == null ||
                      _currentRoomTitle!.trim().isEmpty)) {
                _currentRoomTitle = resolvedRoomTitle;
                if (widget.liveHostId == userID &&
                    resolvedRoomTitle.toLowerCase() != "hey!come and lets chat") {
                  getstorage.write("RoomName", resolvedRoomTitle);
                }
              }
              if (p['roomImage'] != null && p['roomImage'].toString().isNotEmpty) {
                _currentRoomImage = Constant.resolveImage(p['roomImage'].toString());
              }
              if (p['announcement'] != null && p['announcement'].toString().isNotEmpty) {
                _announcement = p['announcement'].toString();
              }
              if (p['roomLevel'] != null) {
                _roomLevel = (p['roomLevel'] as num).toInt().clamp(1, 999);
              }
              if (p['micCount'] != null) {
                final mc = int.tryParse(p['micCount'].toString()) ?? activeMicCount;
                activeMicCount = mc.clamp(1, RoomLevelRules.maxSeatsCap);
              } else {
                activeMicCount = activeMicCount.clamp(1, RoomLevelRules.maxMicsForLevel(_roomLevel));
              }
              if (p['micPermission'] != null && p['micPermission'].toString().isNotEmpty) {
                _micPermission = p['micPermission'].toString();
              }
              if (p['roomEnterPermission'] != null && p['roomEnterPermission'].toString().isNotEmpty) {
                _roomEnterPermission = p['roomEnterPermission'].toString();
              }
              if (p['mode'] != null && p['mode'].toString().isNotEmpty) {
                _roomMode = p['mode'].toString();
              }
              if (p['admins'] is List) {
                _roomAdmins = List.from(p['admins']);
              }
              if (p['roomFrame'] != null) {
                _roomFrame = p['roomFrame'].toString();
              }
            });
          }
          if (!_entryCheckRan && mounted) {
            _entryCheckRan = true;
            final allowed = await RoomPermissionHelper.verifyRoomEntry(
              liveStreamingId: widget.mongoID,
              hostId: widget.liveHostId,
              hostName: displayHostName,
            );
            if (!allowed && mounted) {
              _safeExitRoom();
            }
          }
        }
      }
    } catch (_) {}
  }

  void _handleRoomModeSwitch(String mode) {
    final norm = mode.trim().toLowerCase();
    setState(() => _roomMode = mode);
    if (norm == "chat" || norm == "audio") {
      _switchingToOtherRoom = true;
      globalRoomManager.clearLeaveHandler(callerWidget: widget);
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
        roomTitle: _currentRoomTitle ?? widget.roomTitle,
      ));
    } else if (norm == "music") {
      RoomMusicController.to.attachRoomContext(
        engine: _engine,
        liveRoomId: widget.liveRoomId,
        socket: liveSocket,
      );
      liveSocket.emit("changeRoomMode", {"mode": "music", "liveRoom": widget.liveRoomId});
      Get.bottomSheet(
        const RoomMusicBottomSheet(),
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
      );
    } else if (norm == "truthdare") {
      Get.to(() => TruthDareAudioScreen(
        token: widget.token,
        channelName: widget.channelName,
        mongoID: widget.mongoID,
        clientRole: widget.clientRole,
        liveRoomId: widget.liveRoomId,
        liveHostId: widget.liveHostId,
      ));
    }
  }

  void _takeSeat(int index) async {
    if (index >= seats.length) return;
    if (seats[index]["isLocked"] == true) {
      Fluttertoast.showToast(msg: "This seat is locked by admin");
      return;
    }
    final existingUser = seats[index]["userId"];
    if (existingUser != null && existingUser.toString().isNotEmpty && existingUser.toString() != "null") {
      Fluttertoast.showToast(msg: "Seat ${index + 1} is already occupied");
      return;
    }
    final action = await RoomPermissionHelper.checkMicJoinAction(
      liveStreamingId: widget.mongoID,
      hostId: widget.liveHostId,
      localMicPermission: _micPermission,
      admins: _roomAdmins,
    );
    if (action == "deny") return;
    if (action == "request") {
      liveSocket.emit("requestSeat", {
        "liveRoom": widget.liveRoomId,
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "liveUserRoom": widget.liveHostId,
        "userId": userID,
        "uniqueId": userUniqueId,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
        "seatIndex": index,
        "agoraUID": 0,
      });
      Fluttertoast.showToast(msg: "Seat request sent to host for Seat ${index + 1}");
      return;
    }
    // Prevent taking multiple seats: one user can join one seat only
    int currentSeatIndex = seats.indexWhere((s) => s["userId"] != null && s["userId"].toString() == userID);
    if (currentSeatIndex != -1 && currentSeatIndex != index) {
      _leaveSeat(currentSeatIndex);
    }
    setState(() {
      seats[index]["userId"] = userID;
      seats[index]["uniqueId"] = userUniqueId;
      seats[index]["name"] = userName.isNotEmpty ? userName : "User";
      seats[index]["profileImage"] = userProfile.value;
      seats[index]["isMuted"] = false;
      isMicMuted = false;
    });
    try {
      await promoteAgoraToBroadcasterSeat(_engine);
    } catch (e) {
      log("Error enabling mic on Agora: $e");
    }
    try {
      liveSocket.emit("seatUpdate", seats);
      liveSocket.emit("joinSeat", {
        "liveRoom": widget.liveRoomId,
        "liveUserRoom": widget.liveHostId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "uniqueId": userUniqueId,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
        "seatIndex": index,
        "agoraUID": 0,
      });
    } catch (_) {}
    Fluttertoast.showToast(msg: "Joined Seat ${index + 1}! Mic is live 🎙️");
  }

  void _leaveSeat(int index) {
    if (index >= seats.length) return;
    setState(() {
      seats[index]["userId"] = null;
      seats[index]["name"] = null;
      seats[index]["profileImage"] = null;
      seats[index]["isMuted"] = false;
    });
    if (widget.clientRole != ClientRoleType.clientRoleBroadcaster) {
      try {
        demoteAgoraToAudienceSeat(_engine);
      } catch (e) {
        log("Error muting mic on Agora: $e");
      }
    }
    try {
      liveSocket.emit("seatUpdate", seats);
      liveSocket.emit("leaveSeat", {
        "liveRoom": widget.liveRoomId,
        "liveUserRoom": widget.liveHostId,
        "mongoId": widget.mongoID,
        "seatIndex": index,
      });
    } catch (_) {}
    Fluttertoast.showToast(msg: "Left seat ${index + 1}");
  }

  @override
  void dispose() {
    _stayTimer?.cancel();
    _forfeitTimer?.cancel();
    _pkTimer?.cancel();
    try {
      _videoPlayerController?.dispose();
    } catch (_) {}
    commentController.dispose();
    if (!globalRoomManager.isMinimized.value && !_switchingToOtherRoom) {
      try {
        RoomMusicController.to.stopMusic();
      } catch (_) {}
      try {
        if (!_leaveSent) {
          _leaveSent = true;
          final s = _mySocket;
          if (s != null) {
            final mySeatIdx = seats.indexWhere((st) => st != null && st['userId'] != null && st['userId'].toString() == userID);
            if (mySeatIdx != -1) {
              s.emit("leaveSeat", {
                "liveRoom": widget.liveRoomId,
                "liveStreamingId": widget.liveRoomId,
                "mongoId": widget.mongoID,
                "userId": userID,
                "seatIndex": mySeatIdx,
              });
            }
            s.emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
            });
          }
        }
        _mySocket?.clearListeners();
        _mySocket?.disconnect();
        _mySocket?.dispose();
        _mySocket = null;
      } catch (_) {}
      if (_engine != null &&
          (globalRoomManager.activeEngine == null ||
              identical(globalRoomManager.activeEngine, _engine) ||
              identical(globalRoomManager.activeRoom.value, widget))) {
        releaseAgoraEngineSafely(_engine);
      }
      globalRoomManager.closeRoom(callerWidget: widget);
    } else if (_switchingToOtherRoom) {
      try {
        _mySocket?.clearListeners();
        _mySocket?.disconnect();
        _mySocket?.dispose();
        _mySocket = null;
      } catch (_) {}
      globalRoomManager.clearLeaveHandler(callerWidget: widget);
    }
    _users.clear();
    _roomComments.clear();
    dummyCommentList.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isEntryAuthorized) {
      return const Scaffold(
        backgroundColor: Color(0xFF140205),
        body: Center(
          child: CircularProgressIndicator(color: Colors.amberAccent),
        ),
      );
    }
    return WillPopScope(
      onWillPop: () async {
        Get.back();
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

                  if (_roomMode.toLowerCase() == "music")
                    Obx(() {
                      final ctrl = RoomMusicController.to;
                      final title = ctrl.currentTrackTitle.value.isNotEmpty
                          ? ctrl.currentTrackTitle.value
                          : _musicTrackName;
                      final playing = ctrl.isPlaying.value || _isMusicPlaying;
                      final isHostUser = widget.liveHostId == userID ||
                          isAppAdmin.value ||
                          parseSafeBool(getstorage.read("isAppAdmin"));
                      return LiveMusicModeBar(
                        trackTitle: title,
                        isPlaying: playing,
                        isHost: isHostUser,
                        onOpenPlaylist: () {
                          ctrl.attachRoomContext(
                            engine: _engine,
                            liveRoomId: widget.liveRoomId,
                            socket: liveSocket,
                          );
                          Get.bottomSheet(
                            const RoomMusicBottomSheet(),
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                          );
                        },
                        onTogglePlay: isHostUser ? () => ctrl.togglePlayPause() : null,
                        onExitMusicMode: isHostUser ? () => _handleRoomModeSwitch("videoRoom") : null,
                      );
                    }),
                    
                  // PK Battle active panel
                  if (_pkActive) _buildPKBattlePanel(),

                  // 3. Audio Seats (10 Cinema Armchairs arranged 2 rows of 5)
                  Expanded(
                    child: Stack(
                      children: [
                        // Dynamic Seats Grid (Up to 30 seats)
                        Padding(
                          padding: const EdgeInsets.only(left: 8, right: 60, top: 12),
                          child: GridView.builder(
                            physics: activeMicCount > 15 ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              childAspectRatio: 0.72,
                              crossAxisSpacing: 6,
                              mainAxisSpacing: 8,
                            ),
                            itemCount: activeMicCount,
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
                  
                  // Pinned Room Announcement (Image 5)
                  if (_announcement != null && _announcement!.trim().isNotEmpty)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.cyanAccent.withOpacity(0.4), width: 1),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.cyanAccent.withOpacity(0.1),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: const [
                                  Icon(Icons.campaign, color: Colors.cyanAccent, size: 16),
                                  SizedBox(width: 4),
                                  Text(
                                    "Announcement",
                                    style: TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.liveHostId == userID || (isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))))
                                GestureDetector(
                                  onTap: () {
                                    Get.to(() => RoomAnnouncementScreen(
                                          liveStreamingId: widget.liveRoomId,
                                          currentAnnouncement: _announcement ?? "",
                                          isHost: true,
                                          onAnnouncementUpdated: (newAnnounce) {
                                            setState(() => _announcement = newAnnounce);
                                          },
                                        ));
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [Color(0xFF7B3AF5), Color(0xFF9C27B0)],
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text(
                                      "Edit",
                                      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _announcement!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              height: 1.3,
                            ),
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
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
            if (_activeGiftAnimation != null) _activeGiftAnimation!,
          ],
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Host Luxury Profile Banner (Image 2) - wrapped in Flexible to avoid horizontal row overflow
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    Get.bottomSheet(
                      RoomProfileBottomSheet(
                        hostName: displayHostName,
                        hostId: widget.liveHostId,
                        hostImage: displayHostImage,
                        followerCount: _users.length,
                        mongoID: widget.mongoID,
                        currentMics: activeMicCount,
                        currentMode: _roomMode,
                        viewers: _roomViewers,
                        onModeChanged: (mode) => _handleRoomModeSwitch(mode),
                        onMicPermissionChanged: (perm) => setState(() => _micPermission = perm),
                        onRoomEnterPermissionChanged: (perm) => setState(() => _roomEnterPermission = perm),
                        onRoomFrameChanged: (rf) => setState(() => _roomFrame = rf),
                        onRoomProfileUpdated: (newName, newImage) {
                          setState(() {
                            _currentRoomTitle = newName;
                            _currentRoomImage = newImage;
                          });
                        },
                        onAnnouncementUpdated: (newAnnounce) {
                          setState(() {
                            _announcement = newAnnounce;
                          });
                        },
                        onFollowChanged: (val) {
                          if (mounted) {
                            setState(() => _isFollowingRoom = val);
                          }
                        },
                        onMicCountChanged: (val) {
                          setState(() {
                            activeMicCount = val;
                            while (seats.length < activeMicCount) {
                              seats.add({
                                "userId": null,
                                "name": null,
                                "isMuted": false,
                                "isLocked": false,
                                "profileImage": null,
                              });
                            }
                          });
                          try {
                            http.post(
                              Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                              headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
                              body: jsonEncode({"micCount": val}),
                            );
                          } catch (_) {}
                        },
                        onThemeChanged: (theme) async {
                          setState(() {
                            activeSkin = theme;
                          });
                          try {
                            await http.post(
                              Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                              headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
                              body: jsonEncode({"roomSkin": theme}),
                            );
                          } catch (_) {}
                        },
                      ),
                      isScrollControlled: true,
                    );
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      // Luxury Golden/Bronze Ribbon Banner
                      Container(
                        margin: const EdgeInsets.only(left: 18),
                        padding: const EdgeInsets.fromLTRB(24, 3, 8, 3),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFD4AF37), Color(0xFF996515)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFFFD700), width: 1.2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.4),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    displayHostName,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 11,
                                      shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 1))],
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                  Text(
                                    "ID:${formatNumericId(widget.liveRoomId.isNotEmpty ? widget.liveRoomId : widget.mongoID, preferredNumeric: _roomNumber)}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 9,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            // Level circle (green with gold border)
                            Container(
                              padding: const EdgeInsets.all(2.5),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(colors: [Color(0xFF00E676), Color(0xFF00B0FF)]),
                                border: Border.all(color: Colors.amber, width: 1),
                              ),
                              child: Text(
                                "${userLevel.value}",
                                style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.confirmation_num_rounded, color: Colors.amberAccent, size: 12),
                            const SizedBox(width: 1),
                            const Text("💎", style: TextStyle(fontSize: 9)),
                          ],
                        ),
                      ),

                      // Room DP with separate Room Frame
                      AvatarFrameWidget(
                        imageUrl: (displayHostImage.isNotEmpty && displayHostImage != "null")
                            ? (displayHostImage.startsWith("http")
                                ? displayHostImage
                                : Constant.resolveImage(displayHostImage))
                            : null,
                        size: 32,
                        frameId: _roomFrame.isNotEmpty ? _roomFrame : null,
                        placeholder: AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // Top Action Icons (Image 1 & Image 2)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      Get.bottomSheet(
                        MemberGroupBottomSheet(
                          hostName: userName.isNotEmpty ? userName : "Host",
                          hostImage: userProfile.value,
                          members: _users.length,
                        ),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amber, width: 1),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF7C4DFF).withOpacity(0.4), blurRadius: 4),
                        ],
                      ),
                      child: ClipOval(
                        child: AppMediaImage("Images/icon_members_3d.jpg", fit: BoxFit.cover),
                      ),
                    ),
                  ),

                  // 3D Room Tasks / Star button
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      RoomTasksDialog.show(
                        context,
                        liveStreamingId: widget.liveRoomId,
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amber, width: 1),
                        boxShadow: [
                          BoxShadow(color: Colors.amber.withOpacity(0.4), blurRadius: 4),
                        ],
                      ),
                      child: ClipOval(
                        child: AppMediaImage("Images/icon_tasks_star_3d.jpg", fit: BoxFit.cover),
                      ),
                    ),
                  ),

                  // Back to audio room button
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      _switchingToOtherRoom = true;
                      globalRoomManager.clearLeaveHandler(callerWidget: widget);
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
                        roomTitle: _currentRoomTitle ?? widget.roomTitle,
                      ));
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white38, width: 0.8),
                      ),
                      child: const Icon(Icons.reply_outlined, color: Colors.white, size: 17),
                    ),
                  ),

                  _buildPopupMenu(),

                  // Admin Controls Button (Visible ONLY to Admin, NOT Host)
                  if ((isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))) && (widget.liveHostId.toString().trim() != userID.toString().trim()))
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        Get.bottomSheet(
                          AdminRoomControlsBottomSheet(
                            liveStreamingId: widget.liveRoomId,
                            mongoID: widget.mongoID,
                            currentRoomTitle: _currentRoomTitle ?? (widget.liveHostName != null && widget.liveHostName!.isNotEmpty ? "${widget.liveHostName}'s Room" : "Live Room"),
                            currentSkin: activeSkin,
                            hostId: widget.liveHostId,
                            seats: seats,
                            viewers: _roomViewers,
                            socket: liveSocket,
                            onTitleUpdated: (newTitle) {
                              setState(() => _currentRoomTitle = newTitle);
                            },
                            onSkinUpdated: (newSkin) {
                              setState(() => activeSkin = newSkin);
                            },
                            onRoomClosed: () {
                              globalRoomManager.closeRoom();
                              Get.back();
                            },
                          ),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.35),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber, width: 1),
                        ),
                        child: const Icon(Icons.admin_panel_settings, color: Colors.amber, size: 17),
                      ),
                    ),

                  // Red-gold power exit button
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _onExitPressed,
                    child: Container(
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFE53935), Color(0xFFB71C1C)]),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white70, width: 1),
                        boxShadow: [
                          BoxShadow(color: Colors.red.withOpacity(0.6), blurRadius: 6),
                        ],
                      ),
                      child: const Icon(Icons.power_settings_new, color: Colors.white, size: 17),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Subrow: Trophy with real live score and real viewer avatars (Image 1)
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("🏆", style: TextStyle(fontSize: 11)),
                    const SizedBox(width: 4),
                    Text(
                      _formatScore(_roomScore),
                      style: const TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.chevron_right, color: Colors.amber, size: 12),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text("👑", style: TextStyle(fontSize: 12)),
              const SizedBox(width: 2),
              const Text("🥇", style: TextStyle(fontSize: 12)),
              if (widget.liveHostId.toString().trim() != userID.toString().trim()) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () async {
                    final nextFollow = !_isFollowingRoom;
                    setState(() => _isFollowingRoom = nextFollow);
                    try {
                      await FollowRequestServices().followRequestServices(widget.liveHostId);
                    } catch (_) {}
                    Fluttertoast.showToast(
                      msg: nextFollow ? "You are following this room!" : "Unfollowed room",
                      backgroundColor: nextFollow ? Colors.green : Colors.black87,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: _isFollowingRoom ? Colors.green.shade700 : const Color(0xFF821CED),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF821CED).withOpacity(0.4),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Text(
                      _isFollowingRoom ? "✓ Following" : "+ Follow room",
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],

              const Spacer(),
              // Dynamic Real Audience Avatars and Count
              _buildAudienceRow(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPopupMenu() {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      icon: const Icon(Icons.more_vert, color: Colors.white, size: 18),
      color: const Color(0xFF1E1B2E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      offset: const Offset(0, 40),
      onSelected: (value) {
        if (value == "Minimize") {
          globalRoomManager.minimizeRoom();
          Get.back();
        } else if (value == "Change video") {
          _changeVideoUrlDialog();
        } else if (value == "Share room") {
          Get.bottomSheet(ShareRoomBottomSheet(
            friendsList: const [],
            roomId: widget.liveRoomId,
            roomName: _currentRoomTitle ?? widget.roomTitle ?? "Video Room",
            hostName: widget.liveHostName ?? userName,
            hostImage: widget.liveHostImage ?? userProfile.value,
            onShare: (_) {},
          ));
        } else if (value == "Clean chat") {
          setState(() {
            _roomComments.clear();
            dummyCommentList.clear();
            _announcement = "";
          });
          try {
            liveSocket.emit("cleanChat", {
              "liveStreamingId": widget.liveRoomId,
              "userId": userID,
            });
          } catch (_) {}
          Fluttertoast.showToast(msg: "Chat board cleared");
        } else {
          Fluttertoast.showToast(msg: "$value enabled");
        }
      },
      itemBuilder: (BuildContext context) => [
        _popupItem("Minimize", Icons.picture_in_picture_alt),
        _popupItem("Change video", Icons.video_library),
        _popupItem("Announcement", Icons.campaign),
        _popupItem("Feedback", Icons.feedback),
        _popupItem("Share room", Icons.share),
        _popupItem("Clean chat", Icons.cleaning_services),
      ],
    );
  }

  PopupMenuItem<String> _popupItem(String text, IconData icon) {
    return PopupMenuItem<String>(
      value: text,
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 18),
          const SizedBox(width: 10),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildVideoArea() {
    if (_currentYoutubeVideoId != null && _currentYoutubeVideoId!.isNotEmpty) {
      return RoomYouTubePlayerWidget(
        youtubeVideoId: _currentYoutubeVideoId!,
        isHost: (widget.clientRole == ClientRoleType.clientRoleBroadcaster || _isHostOrRoomAdmin),
        onChangeVideo: _changeVideoUrlDialog,
      );
    }

    bool hasInitializedVideo = _videoPlayerController != null && 
        _videoPlayerController!.value.isInitialized && 
        !_videoPlayerController!.value.hasError &&
        _videoPlayerController!.value.aspectRatio > 0.0;

    return GestureDetector(
      onTap: () {
        if (_videoPlayerController != null && _videoPlayerController!.value.isInitialized) {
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
            if (hasInitializedVideo)
              RepaintBoundary(
                child: AspectRatio(
                  aspectRatio: _videoPlayerController!.value.aspectRatio,
                  child: VideoPlayer(_videoPlayerController!),
                ),
              )
            else
              // High-Definition Cinema Screen Placeholder (Image 5)
              Stack(
                alignment: Alignment.center,
                fit: StackFit.expand,
                children: [
                  AppMediaImage(
                    "Images/skin_nature.jpg",
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withOpacity(0.65),
                          Colors.black.withOpacity(0.25),
                          Colors.black.withOpacity(0.75),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF6B48FF).withOpacity(0.85),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6B48FF).withOpacity(0.5),
                              blurRadius: 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: const Icon(Icons.movie_creation_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Theater Video Room",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _isVideoPaused ? "Video Paused" : "Loading video stream...",
                        style: const TextStyle(color: Colors.white70, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
              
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
                      backgroundColor: const Color(0xFF2C2C3E),
                      child: ClipOval(
                        child: (userProfile.value.isNotEmpty && userProfile.value != "null")
                            ? CachedNetworkImage(
                                imageUrl: userProfile.value.startsWith("http")
                                    ? userProfile.value
                                    : Constant.resolveImage(userProfile.value),
                                width: 20,
                                height: 20,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                errorWidget: (context, url, error) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                              )
                            : AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                      ),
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
            if (widget.clientRole == ClientRoleType.clientRoleBroadcaster)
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
            if (_videoPlayerController != null && 
                _videoPlayerController!.value.isInitialized &&
                _videoPlayerController!.value.duration.inMilliseconds > 0)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: VideoProgressIndicator(
                  _videoPlayerController!,
                  allowScrubbing: widget.clientRole == ClientRoleType.clientRoleBroadcaster,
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
    var seat = seats.length > index ? seats[index] : null;
    bool isLocked = parseSafeBool(seat != null ? seat["isLocked"] : false);
    bool isEmpty = seat == null || seat["userId"] == null || seat["userId"].toString().isEmpty || seat["userId"].toString() == "null";
    
    return GestureDetector(
      onTap: () {
        if (isLocked) {
          if (widget.clientRole == ClientRoleType.clientRoleBroadcaster || widget.liveHostId == userID) {
            Get.defaultDialog(
              title: "Seat ${index + 1} Locked",
              titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              backgroundColor: const Color(0xFF1E1B2E),
              middleText: "This seat is currently locked. Would you like to unlock it?",
              middleTextStyle: const TextStyle(color: Colors.white70),
              textConfirm: "Unlock Seat",
              textCancel: "Cancel",
              confirmTextColor: Colors.black,
              buttonColor: Colors.amber,
              onConfirm: () {
                Get.back();
                setState(() {
                  seat["isLocked"] = false;
                });
                Fluttertoast.showToast(msg: "Seat ${index + 1} unlocked");
              },
            );
          } else {
            Fluttertoast.showToast(msg: "Seat ${index + 1} is locked by the host");
          }
          return;
        }

        if (isEmpty) {
          _takeSeat(index);
        } else {
          if (seat["userId"] != null && seat["userId"].toString() == userID) {
            Get.defaultDialog(
              title: "Leave Stage",
              titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              backgroundColor: const Color(0xFF1E1B2E),
              middleText: "Are you sure you want to leave Seat ${index + 1}?",
              middleTextStyle: const TextStyle(color: Colors.white70),
              textConfirm: "Leave",
              textCancel: "Cancel",
              confirmTextColor: Colors.white,
              buttonColor: Colors.redAccent,
              onConfirm: () {
                Get.back();
                _leaveSeat(index);
              },
            );
          } else if (seat["userId"] != null) {
            Get.bottomSheet(
              ProfileDailog(
                userId: seat["userId"].toString(),
                isBroadcaster: widget.clientRole == ClientRoleType.clientRoleBroadcaster || widget.liveHostId == userID,
                liveRoomId: widget.liveRoomId,
                hostId: widget.liveHostId,
                onKick: () {
                  liveSocket.emit("kickUser", {
                    "userId": seat["userId"],
                    "name": seat["userName"] ?? "User",
                    "liveRoom": widget.liveRoomId,
                  });
                },
                onBlock: () {
                  liveSocket.emit("blockUserFromRoom", {
                    "userId": seat["userId"],
                    "hostId": userID,
                    "name": seat["userName"] ?? "User",
                    "liveRoom": widget.liveRoomId,
                  });
                },
              ),
              isScrollControlled: true,
            );
          }
        }
      },
      onLongPress: () {
        // Only host can lock/unlock seats
        if (seat != null && (widget.clientRole == ClientRoleType.clientRoleBroadcaster || widget.liveHostId == userID)) {
          setState(() {
            bool curLocked = parseSafeBool(seat["isLocked"]);
            seat["isLocked"] = !curLocked;
            if (seat["isLocked"] == true && seat["userId"] != null) {
              seat["userId"] = null;
              seat["name"] = null;
            }
          });
          Fluttertoast.showToast(
            msg: seat["isLocked"] == true
                ? "Seat ${index + 1} locked by host (shows lock icon)"
                : "Seat ${index + 1} unlocked (shows mic icon)",
          );
          try {
            liveSocket.emit("seatLockToggle", {
              "room": widget.mongoID,
              "seatIndex": index,
              "isLocked": seat["isLocked"],
            });
          } catch (_) {}
        } else if (widget.clientRole != ClientRoleType.clientRoleBroadcaster && widget.liveHostId != userID) {
          Fluttertoast.showToast(msg: "Only the room host can lock or unlock seats");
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
              border: Border.all(
                color: isLocked ? Colors.amber : const Color(0xFFFF4444),
                width: isLocked ? 1.5 : 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Inner seat backrest cushion
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B0005),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isLocked 
                        ? const Icon(Icons.lock, color: Colors.amberAccent, size: 20)
                        : (isEmpty
                            ? const Icon(Icons.mic, color: Colors.white70, size: 20)
                            : const SizedBox.shrink()),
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
                // Seated User Avatar with Animated Frame Overlay
                if (!isEmpty && !isLocked)
                  Positioned(
                    child: AvatarFrameWidget(
                      imageUrl: (seat["profileImage"] != null && seat["profileImage"].toString().trim().isNotEmpty && seat["profileImage"].toString() != "null")
                          ? (seat["profileImage"].toString().startsWith("http")
                              ? seat["profileImage"].toString()
                              : Constant.resolveImage(seat["profileImage"].toString()))
                          : null,
                      size: 32,
                      frameScale: 1.26,
                      frameId: seat["currentFrame"] ?? seat["frame"] ?? (seat["userId"] == userID ? getstorage.read("currentFrame") : null),
                      vipLevel: seat["vipLevel"] is int ? seat["vipLevel"] : (seat["userId"] == userID ? userVipLevel.value : null),
                      placeholder: const Icon(Icons.person, color: Colors.white70, size: 20),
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
          if (!isEmpty)
            Text(
              () {
                final uq = (seat["uniqueId"] ?? "").toString().trim();
                if (uq.isNotEmpty && uq != "null") return "ID:$uq";
                final uid = (seat["userId"] ?? "").toString().trim();
                return uid.isNotEmpty ? "ID:${uid.length > 7 ? uid.substring(0, 7) : uid}" : "";
              }(),
              style: const TextStyle(color: Colors.amberAccent, fontSize: 7.5, fontWeight: FontWeight.w600),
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
      top: 6,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 1. Blue Chat Bubble Button (Working chat input)
          _actionCircle(
            icon: Icons.chat_bubble,
            color: const Color(0xFF1E88E5),
            onTap: _showChatInputDialog,
          ),
          const SizedBox(height: 8),

          // 2. PK Battle Button (3D Icon) - Starts active PK Battle
          GestureDetector(
            onTap: () {
              if (_pkActive) {
                Fluttertoast.showToast(msg: "A PK Battle is already active!");
              } else {
                _showStartPKDialog();
              }
            },
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.deepPurple.withOpacity(0.5),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: AppMediaImage("Images/icon_pk_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 2),
                const Text("PK Battle", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 3. Intimacy / Treasure Chest Button (3D Icon)
          GestureDetector(
            onTap: () {
              RoomTreasureChestBottomSheet.show(
                context,
                liveRoomId: widget.liveRoomId,
                mongoID: widget.mongoID,
                roomLevel: _roomLevel,
                currentPowerBar: _pkPowerBar > 0 ? _pkPowerBar : 60,
                onRewardClaimed: (added) {
                  setState(() {
                    _roomScore += added;
                  });
                },
              );
            },
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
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
                    child: AppMediaImage("Images/icon_chest_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 2),
                const Text("Treasure", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // 4. 3D Gift with 21s countdown timer
          GestureDetector(
            onTap: giftsheet,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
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
                    child: AppMediaImage("Images/icon_bond_3d.jpg", fit: BoxFit.cover),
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
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: color.withOpacity(0.4), blurRadius: 6, offset: const Offset(0, 2)),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          if (label != null) ...[
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
          ]
        ],
      ),
    );
  }

  Widget _buildNotifications() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Left side: Follow room banner & chat stream (Separated so it never overlaps with Take Mic)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Purple prompt card (Only for non-host viewers who are not yet following)
                if (widget.liveHostId.toString().trim() != userID.toString().trim() && !_isFollowingRoom)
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
                          onTap: () async {
                            setState(() => _isFollowingRoom = true);
                            try {
                              await FollowRequestServices().followRequestServices(widget.liveHostId);
                            } catch (_) {}
                            Fluttertoast.showToast(msg: "Following room notifications enabled!", backgroundColor: Colors.green);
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

                // Chat comment stream with clear high-contrast bubbles
                SizedBox(
                  height: 82,
                  child: ListView.builder(
                    reverse: true,
                    itemCount: _roomComments.length,
                    itemBuilder: (context, index) {
                      var comment = _roomComments[index];
                      if ((comment.user ?? "").toString().trim().toLowerCase() == "system") {
                        return const SizedBox.shrink();
                      }
                      final cImg = (comment.image ?? "").toString().trim();
                      final bubbleSpec = ChatBubbleStyle.resolve(comment.chatBubble);
                      final senderColor = bubbleSpec?.senderColor ?? const Color(0xFFFFD54F);
                      final msgColor = bubbleSpec?.textColor ?? Colors.white;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Row(
                          children: [
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: ChatBubbleStyle.roomDecoration(comment.chatBubble),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircleAvatar(
                                      radius: 9,
                                      backgroundColor: const Color(0xFF2C2C3E),
                                      child: ClipOval(
                                        child: (cImg.isNotEmpty && cImg != "null")
                                            ? CachedNetworkImage(
                                                imageUrl: cImg.startsWith("http") ? cImg : Constant.resolveImage(cImg),
                                                width: 18,
                                                height: 18,
                                                fit: BoxFit.cover,
                                                placeholder: (context, url) => const Icon(Icons.person, size: 9, color: Colors.white70),
                                                errorWidget: (context, url, error) => const Icon(Icons.person, size: 9, color: Colors.white70),
                                              )
                                            : const Icon(Icons.person, size: 9, color: Colors.white70),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            if (bubbleSpec != null && bubbleSpec.badge.isNotEmpty)
                                              TextSpan(text: "${bubbleSpec.badge} ", style: const TextStyle(fontSize: 11)),
                                            TextSpan(
                                              text: "${comment.user}: ",
                                              style: TextStyle(color: senderColor, fontWeight: FontWeight.bold, fontSize: 11),
                                            ),
                                            TextSpan(
                                              text: comment.message ?? "",
                                              style: TextStyle(color: msgColor, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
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
          ),

          const SizedBox(width: 8),

          // Right side: Dedicated Take Mic button with expand arrow (Completely non-overlapping & 100% clickable!)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _handleTakeMicAction,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF821CED),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.amberAccent, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF821CED).withOpacity(0.6),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.event_seat, color: Colors.white, size: 24),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      "Take Mic",
                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () {
                  Fluttertoast.showToast(msg: "Mic queue expanded");
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.keyboard_arrow_up, color: Colors.white, size: 18),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatScore(int score) {
    if (score >= 1000000) {
      return "${(score / 1000000).toStringAsFixed(1)}M";
    } else if (score >= 1000) {
      return "${(score / 1000).toStringAsFixed(1)}K";
    }
    return "$score";
  }

  Widget _buildAudienceRow() {
    int count = _roomViewers.isNotEmpty ? _roomViewers.length : (_users.isNotEmpty ? _users.length : 1);
    List<dynamic> displayAvatars = _roomViewers.take(3).toList();

    return GestureDetector(
      onTap: () {
        Get.bottomSheet(
          Container(
            height: 360,
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF17182B),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Joined Users ($count)",
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Divider(color: Colors.white12),
                Expanded(
                  child: _roomViewers.isEmpty
                      ? const Center(child: Text("Host is active in room", style: TextStyle(color: Colors.white60)))
                      : ListView.builder(
                          itemCount: _roomViewers.length,
                          itemBuilder: (_, idx) {
                            final v = _roomViewers[idx];
                            final vName = (v is Map ? (v['name'] ?? 'User') : 'User').toString();
                            final vImg = (v is Map ? (v['profileImage'] ?? v['image'] ?? '') : '').toString();
                            final vId = (v is Map ? (v['userId'] ?? v['_id'] ?? '') : '').toString();
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.purple,
                                backgroundImage: vImg.isNotEmpty ? CachedNetworkImageProvider(Constant.resolveImage(vImg)) : null,
                                child: vImg.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
                              ),
                              title: Text(vName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                              subtitle: Text("ID: ${formatNumericId(vId)}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
      child: Row(
        children: [
        if (displayAvatars.isNotEmpty) ...[
          for (var v in displayAvatars) ...[
            Builder(builder: (context) {
              final imgUrl = (v["profileImage"] ?? v["image"] ?? "").toString().trim();
              return Padding(
                padding: const EdgeInsets.only(right: 3),
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: const Color(0xFF2C2C3E),
                  child: ClipOval(
                    child: (imgUrl.isNotEmpty && imgUrl != "null")
                        ? CachedNetworkImage(
                            imageUrl: imgUrl.startsWith("http") ? imgUrl : Constant.resolveImage(imgUrl),
                            width: 20,
                            height: 20,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Icon(Icons.person, size: 10, color: Colors.white70),
                            errorWidget: (context, url, error) => const Icon(Icons.person, size: 10, color: Colors.white70),
                          )
                        : const Icon(Icons.person, size: 10, color: Colors.white70),
                  ),
                ),
              );
            }),
          ],
        ] else ...[
          CircleAvatar(
            radius: 10,
            backgroundColor: const Color(0xFF2C2C3E),
            child: ClipOval(
              child: (userProfile.value.isNotEmpty && userProfile.value != "null")
                  ? CachedNetworkImage(
                      imageUrl: userProfile.value.startsWith("http") ? userProfile.value : Constant.resolveImage(userProfile.value),
                      width: 20,
                      height: 20,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const Icon(Icons.person, size: 10, color: Colors.white70),
                      errorWidget: (context, url, error) => const Icon(Icons.person, size: 10, color: Colors.white70),
                    )
                  : const Icon(Icons.person, size: 10, color: Colors.white70),
            ),
          ),
        ],
        const SizedBox(width: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.5),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white30, width: 0.8),
          ),
          child: Text(
            "$count",
            style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
    );
  }

  void _handleTakeMicAction() {
    int mySeatIndex = -1;
    for (int i = 0; i < activeMicCount && i < seats.length; i++) {
      final seatUser = seats[i]["userId"];
      if (seatUser != null && seatUser.toString() == userID.toString()) {
        mySeatIndex = i;
        break;
      }
    }

    if (mySeatIndex != -1) {
      // User already has a seat - allow muting or leaving
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: const Color(0xFF1E1B2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text("Seat ${mySeatIndex + 1} Actions", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Text(
            isMicMuted ? "Your mic is currently muted. Unmute or leave seat?" : "Your mic is live. Mute or leave seat?",
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  isMicMuted = !isMicMuted;
                  seats[mySeatIndex]["isMuted"] = isMicMuted;
                });
                try {
                  _engine?.muteLocalAudioStream(isMicMuted);
                } catch (_) {}
                liveSocket.emit("seatUpdate", seats);
                Fluttertoast.showToast(msg: isMicMuted ? "Mic Muted 🔇" : "Mic Unmuted 🎙️");
              },
              child: Text(isMicMuted ? "Unmute Mic" : "Mute Mic", style: const TextStyle(color: Colors.amberAccent)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _leaveSeat(mySeatIndex);
              },
              child: const Text("Leave Seat", style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        ),
      );
    } else {
      // Take first empty unlocked seat among activeMicCount visible seats
      int emptyIndex = -1;
      for (int i = 0; i < activeMicCount && i < seats.length; i++) {
        final seatUser = seats[i]["userId"];
        final bool isOccupied = seatUser != null && seatUser.toString().isNotEmpty && seatUser.toString() != "null";
        final bool isLocked = parseSafeBool(seats[i]["isLocked"]);
        if (!isOccupied && !isLocked) {
          emptyIndex = i;
          break;
        }
      }
      if (emptyIndex != -1) {
        _takeSeat(emptyIndex);
      } else {
        Fluttertoast.showToast(msg: "All $activeMicCount mic seats are occupied or locked by the host.");
      }
    }
  }

  void _showStartPKDialog() {
    final List<Map<String, dynamic>> potentialOpponents = [];
    final Set<String> addedUserIds = {userID};

    // 1. Host (if not self)
    if (widget.liveHostId != userID && widget.liveHostId.isNotEmpty) {
      potentialOpponents.add({
        'userId': widget.liveHostId,
        'name': "Host",
        'profileImage': "",
        'role': 'Host',
        'liveStreamingId': widget.liveRoomId,
      });
      addedUserIds.add(widget.liveHostId);
    }

    // 2. Seated users on stage
    for (var seat in seats) {
      if (seat is Map && seat['userId'] != null && seat['userId'].toString().isNotEmpty && seat['userId'].toString() != "null") {
        final uId = seat['userId'].toString();
        if (!addedUserIds.contains(uId)) {
          potentialOpponents.add({
            'userId': uId,
            'name': seat['name'] ?? 'User',
            'profileImage': seat['profileImage'] ?? '',
            'role': 'Stage',
            'liveStreamingId': widget.liveRoomId,
          });
          addedUserIds.add(uId);
        }
      }
    }

    // 3. Viewers
    for (var v in _roomViewers) {
      if (v is Map && v['userId'] != null && v['userId'].toString().isNotEmpty) {
        final uId = v['userId'].toString();
        if (!addedUserIds.contains(uId)) {
          potentialOpponents.add({
            'userId': uId,
            'name': v['name'] ?? 'Viewer',
            'profileImage': v['profileImage'] ?? '',
            'role': 'Viewer',
            'liveStreamingId': widget.liveRoomId,
          });
          addedUserIds.add(uId);
        }
      }
    }

    PKBattleBottomSheet.show(
      context,
      currentPower: _pkPowerBar,
      canClaim: _pkPowerBar >= 100,
      isBattleActive: _pkActive,
      roomId: widget.liveRoomId,
      hostId: widget.liveHostId,
      hostName: userName,
      hostImage: userProfile.value,
      inRoomUsers: potentialOpponents,
      onChallengeSelected: (opponent) {
        _sendPKChallenge(
          challengeeName: opponent['name'] ?? 'Opponent',
          challengeeId: opponent['userId'] ?? '',
          challengeeImage: opponent['profileImage'] ?? '',
          challengeeRoomId: opponent['liveStreamingId'] ?? '',
          durationSeconds: opponent['durationSeconds'] ?? 180,
        );
      },
    );
  }

  void _sendPKChallenge({
    required String challengeeName,
    required String challengeeId,
    required String challengeeImage,
    String challengeeRoomId = '',
    int durationSeconds = 180,
  }) {
    final bool isHost = userID == widget.liveHostId;
    final String targetRoom = challengeeRoomId.isNotEmpty ? challengeeRoomId : widget.liveRoomId;

    http.post(
      Uri.parse("${Constant.BASE_URL}pkBattle/challenge"),
      headers: {
        "key": Constant.SECRET_KEY,
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "hostAId": userID,
        "hostAName": userName,
        "hostAImage": userProfile.value,
        "hostALiveRoomId": widget.liveRoomId,
        "hostBId": challengeeId,
        "hostBName": challengeeName,
        "hostBImage": challengeeImage,
        "hostBLiveRoomId": targetRoom,
        "durationSeconds": durationSeconds,
      }),
    ).then((res) {
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['status'] == true && data['data'] != null) {
          _pkBattleId = data['data']['_id']?.toString() ?? '';
        }
      }
    }).catchError((_) {});

    if (isHost && (challengeeRoomId.isEmpty || challengeeRoomId == widget.liveRoomId)) {
      _startPKBattle(
        p1Name: userName,
        p1Id: userID,
        p1Image: userProfile.value,
        p2Name: challengeeName,
        p2Id: challengeeId,
        p2Image: challengeeImage,
        duration: durationSeconds,
      );
      try {
        liveSocket.emit('pkBattleStarted', {
          'roomId': widget.liveRoomId,
          'mongoId': widget.mongoID,
          'battleId': _pkBattleId,
          'durationSeconds': durationSeconds,
          'p1Name': userName,
          'p1Id': userID,
          'p1Image': userProfile.value,
          'p2Name': challengeeName,
          'p2Id': challengeeId,
          'p2Image': challengeeImage,
        });
      } catch (_) {}
    } else {
      setState(() => _pkPendingApproval = true);
      _pkChallenger1 = userName;
      _pkChallenger1Id = userID;
      _pkChallenger1Image = userProfile.value;
      _pkChallenger2 = challengeeName;
      _pkChallenger2Id = challengeeId;
      _pkChallenger2Image = challengeeImage;

      try {
        liveSocket.emit('pkChallengeRequest', {
          'roomId': widget.liveRoomId,
          'targetRoomId': targetRoom,
          'challenger': userName,
          'challengerId': userID,
          'challengerImage': userProfile.value,
          'challengee': challengeeName,
          'challengeeId': challengeeId,
          'challengeeImage': challengeeImage,
          'durationSeconds': durationSeconds,
          'battleId': _pkBattleId,
        });
      } catch (_) {}
      Fluttertoast.showToast(msg: '⚔️ PK Challenge sent! Waiting for response...');
    }
  }

  void _showHostPKApprovalDialog(Map<String, dynamic> data) {
    if (!mounted) return;
    final challenger = data['challenger'] ?? 'Host';
    final challengerId = data['challengerId'] ?? '';
    final challengerImg = data['challengerImage'] ?? '';
    final dur = int.tryParse(data['durationSeconds']?.toString() ?? '180') ?? 180;
    final bId = data['battleId']?.toString() ?? '';

    Get.dialog(
      Dialog(
        backgroundColor: const Color(0xFF1E0E04),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: Color(0xFFFF9800), width: 1.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFFFF416C).withOpacity(0.5), blurRadius: 15),
                  ],
                ),
                child: const Center(child: Icon(Icons.sports_kabaddi, color: Colors.white, size: 32)),
              ),
              const SizedBox(height: 14),
              const Text(
                '⚔️ PK BATTLE CHALLENGE',
                style: TextStyle(color: Color(0xFFFFD700), fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.1),
              ),
              const SizedBox(height: 8),
              Text(
                '$challenger has challenged you to a ${dur ~/ 60}-minute PK face-off!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  TextButton(
                    onPressed: () {
                      Get.back();
                      try {
                        liveSocket.emit('pkChallengeResponse', {
                          'roomId': widget.liveRoomId,
                          'liveRoom': widget.liveRoomId,
                          'targetRoomId': widget.liveRoomId,
                          'challengerRoomId': (data['challengerRoomId'] ?? data['roomId'] ?? '').toString(),
                          'battleId': bId,
                          'accepted': false,
                          'challengerId': challengerId,
                          'targetId': userID,
                          'targetName': userName,
                          'declinedBy': userName,
                        });
                      } catch (_) {}
                      Fluttertoast.showToast(msg: 'PK challenge declined.');
                    },
                    child: const Text('Decline', style: TextStyle(color: Colors.white54, fontWeight: FontWeight.bold)),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      _startPKBattle(
                        p1Name: challenger,
                        p1Id: challengerId,
                        p1Image: challengerImg,
                        p2Name: userName,
                        p2Id: userID,
                        p2Image: userProfile.value,
                        duration: dur,
                        battleId: bId,
                      );
                      try {
                        liveSocket.emit('pkChallengeResponse', {
                          'roomId': widget.liveRoomId,
                          'liveRoom': widget.liveRoomId,
                          'targetRoomId': widget.liveRoomId,
                          'challengerRoomId': (data['challengerRoomId'] ?? data['roomId'] ?? '').toString(),
                          'battleId': bId,
                          'accepted': true,
                          'challengerId': challengerId,
                          'challengerName': challenger,
                          'challengerImage': challengerImg,
                          'targetId': userID,
                          'targetName': userName,
                          'targetImage': userProfile.value,
                          'p1Name': challenger,
                          'p1Id': challengerId,
                          'p1Image': challengerImg,
                          'p2Name': userName,
                          'p2Id': userID,
                          'p2Image': userProfile.value,
                          'durationSeconds': dur,
                        });
                      } catch (_) {}
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF416C),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: const Text('Accept ⚔️', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  void _startPKBattle({
    required String p1Name,
    String p1Id = '',
    required String p1Image,
    required String p2Name,
    String p2Id = '',
    required String p2Image,
    int duration = 180,
    String battleId = '',
  }) {
    _pkTimer?.cancel();
    _forfeitTimer?.cancel();
    setState(() {
      _pkActive = true;
      _pkPendingApproval = false;
      _pkInForfeit = false;
      _pkPunishmentDare = '';
      _pkBattleId = battleId.isNotEmpty ? battleId : _pkBattleId;
      _pkChallenger1 = p1Name;
      _pkChallenger1Id = p1Id;
      _pkChallenger1Image = p1Image;
      _pkChallenger2 = p2Name;
      _pkChallenger2Id = p2Id;
      _pkChallenger2Image = p2Image;
      _pkScore1 = 0;
      _pkScore2 = 0;
      _pkSecondsLeft = duration > 0 ? duration : 180;
    });

    _pkTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _pkSecondsLeft--;
        if (_pkSecondsLeft <= 0) {
          t.cancel();
          _endPKBattle();
        }
      });
    });

    Fluttertoast.showToast(msg: "🔥 PK Battle live! Send gifts to push the meter!");
  }

  void _endPKBattle() {
    _pkTimer?.cancel();
    final String winnerName;
    final String winnerId;
    final bool isDraw = _pkScore1 == _pkScore2;

    if (_pkScore1 > _pkScore2) {
      winnerName = _pkChallenger1;
      winnerId = _pkChallenger1Id;
    } else if (_pkScore2 > _pkScore1) {
      winnerName = _pkChallenger2;
      winnerId = _pkChallenger2Id;
    } else {
      winnerName = "Draw";
      winnerId = "";
    }

    final totalGifts = _pkScore1 + _pkScore2;
    setState(() {
      _pkActive = true;
      _pkInForfeit = true;
      _forfeitSecondsLeft = 60;
      _pkWinnerName = winnerName;
      _pkWinnerId = winnerId;
      _pkPowerBar = (_pkPowerBar + (totalGifts ~/ 10) + 15).clamp(0, 100);
    });

    // Award rewards & EXP in database
    http.post(
      Uri.parse("${Constant.BASE_URL}pkBattle/completeBattle"),
      headers: {
        "key": Constant.SECRET_KEY,
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "battleId": _pkBattleId,
        "winnerId": winnerId,
        "hostAScore": _pkScore1,
        "hostBScore": _pkScore2,
      }),
    ).then((_) {}, onError: (_) {});

    Fluttertoast.showToast(
      msg: isDraw ? "PK Battle Draw! 🤝" : "PK Ended! Winner: $winnerName 🏆",
      toastLength: Toast.LENGTH_LONG,
    );

    if (userID == winnerId && !isDraw) {
      _showPunishmentDarePicker();
    }

    _forfeitTimer?.cancel();
    _forfeitTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _forfeitSecondsLeft--;
        if (_forfeitSecondsLeft <= 0) {
          t.cancel();
          _pkActive = false;
          _pkInForfeit = false;
          if (userID == winnerId) {
            PkRewardDialog.show(context, diamondCount: 15);
          }
          Fluttertoast.showToast(msg: "PK Battle & Forfeit finished! 🏁");
        }
      });
    });
  }

  void _showPunishmentDarePicker() {
    http.get(
      Uri.parse("${Constant.BASE_URL}pkBattle/punishments"),
      headers: {"key": Constant.SECRET_KEY},
    ).then((res) {
      List<String> dares = [
        "Sing the chorus of a romantic song 🎤",
        "Do 10 pushups on camera / microphone 💪",
        "Speak in a cartoon voice for 60 seconds 🐥",
        "Tell your most embarrassing dating story 🙈",
        "Give 3 heartfelt compliments to the winner ❤️",
        "Do an impression of your favorite celebrity 🌟",
      ];
      if (res.statusCode == 200) {
        try {
          final data = jsonDecode(res.body);
          if (data['status'] == true && data['data'] != null) {
            dares = List<String>.from(data['data']);
          }
        } catch (_) {}
      }

      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) {
          final TextEditingController customDareCtrl = TextEditingController();
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF1E0E04),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(color: Color(0xFFFF9800), blurRadius: 20, spreadRadius: 1),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: const [
                    Text("👑", style: TextStyle(fontSize: 22)),
                    SizedBox(width: 8),
                    Text(
                      "CHOOSE FORFEIT / DARE",
                      style: TextStyle(color: Color(0xFFFFD700), fontSize: 16, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  "You won the PK Battle! Assign a dare for the loser:",
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 220,
                  child: ListView.separated(
                    itemCount: dares.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (c, i) {
                      final d = dares[i];
                      return InkWell(
                        onTap: () {
                          Navigator.pop(ctx);
                          _assignPunishmentDare(d);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2A1508),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFFF9800).withOpacity(0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.bolt, color: Color(0xFFFF9800), size: 18),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(d, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                              ),
                              const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 12),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customDareCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: "Or type a custom dare...",
                          hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                          filled: true,
                          fillColor: const Color(0xFF2A1508),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () {
                        final text = customDareCtrl.text.trim();
                        if (text.isNotEmpty) {
                          Navigator.pop(ctx);
                          _assignPunishmentDare(text);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF416C),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("Assign", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
            ),
          );
        },
      );
    }).catchError((_) {});
  }

  void _assignPunishmentDare(String dare) {
    setState(() => _pkPunishmentDare = dare);
    http.post(
      Uri.parse("${Constant.BASE_URL}pkBattle/selectPunishment"),
      headers: {
        "key": Constant.SECRET_KEY,
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "battleId": _pkBattleId,
        "punishment": dare,
      }),
    ).then((_) {}, onError: (_) {});

    try {
      liveSocket.emit('pkSelectPunishment', {
        'roomId': widget.liveRoomId,
        'battleId': _pkBattleId,
        'punishment': dare,
      });
    } catch (_) {}
    Fluttertoast.showToast(msg: "Dare assigned: $dare 🎭", toastLength: Toast.LENGTH_LONG);
  }

  Widget _buildPKBattlePanel() {
    if (_pkInForfeit) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E0854), Color(0xFF1B053A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFFF9800), width: 1.5),
          boxShadow: [
            BoxShadow(color: const Color(0xFFFF9800).withOpacity(0.4), blurRadius: 12),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer, color: Colors.white, size: 12),
                      const SizedBox(width: 4),
                      Text("FORFEIT: ${_forfeitSecondsLeft}s",
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                Text("🏆 Winner: $_pkWinnerName",
                    style: const TextStyle(color: Color(0xFFFFD700), fontSize: 11, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Text("🎭 DARE: ", style: TextStyle(color: Color(0xFFFFB300), fontSize: 10, fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      _pkPunishmentDare.isNotEmpty ? _pkPunishmentDare : "Waiting for winner to assign dare...",
                      style: TextStyle(
                        color: _pkPunishmentDare.isNotEmpty ? Colors.white : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (userID == _pkWinnerId)
                    GestureDetector(
                      onTap: _showPunishmentDarePicker,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF416C),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("Dare", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    int total = _pkScore1 + _pkScore2;
    double p1Ratio = total == 0 ? 0.5 : (_pkScore1 / total).clamp(0.1, 0.9);
    int mins = _pkSecondsLeft ~/ 60;
    int secs = _pkSecondsLeft % 60;
    String timerStr = "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF1B142B).withOpacity(0.92),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.deepOrangeAccent, width: 1.5),
        boxShadow: [
          BoxShadow(color: Colors.deepOrangeAccent.withOpacity(0.4), blurRadius: 10),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: const Color(0xFF2C2C3E),
                    child: ClipOval(
                      child: (_pkChallenger1Image.isNotEmpty && _pkChallenger1Image != "null")
                          ? CachedNetworkImage(
                              imageUrl: _pkChallenger1Image.startsWith("http") ? _pkChallenger1Image : Constant.resolveImage(_pkChallenger1Image),
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const Icon(Icons.person, size: 12, color: Colors.white70),
                              errorWidget: (context, url, error) => const Icon(Icons.person, size: 12, color: Colors.white70),
                            )
                          : const Icon(Icons.person, size: 12, color: Colors.white70),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(_pkChallenger1, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 6),
                  Text("$_pkScore1", style: const TextStyle(color: Colors.orangeAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.redAccent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text("PK $timerStr", style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
              Row(
                children: [
                  Text("$_pkScore2", style: const TextStyle(color: Colors.cyanAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 6),
                  Text(_pkChallenger2, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(width: 6),
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: const Color(0xFF2C2C3E),
                    child: ClipOval(
                      child: (_pkChallenger2Image.isNotEmpty && _pkChallenger2Image != "null")
                          ? CachedNetworkImage(
                              imageUrl: _pkChallenger2Image.startsWith("http") ? _pkChallenger2Image : Constant.resolveImage(_pkChallenger2Image),
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => const Icon(Icons.person, size: 12, color: Colors.white70),
                              errorWidget: (context, url, error) => const Icon(Icons.person, size: 12, color: Colors.white70),
                            )
                          : const Icon(Icons.person, size: 12, color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: (p1Ratio * 100).toInt(),
                    child: Container(color: Colors.deepOrangeAccent),
                  ),
                  Expanded(
                    flex: ((1 - p1Ratio) * 100).toInt(),
                    child: Container(color: Colors.cyanAccent),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChatInputDialog() {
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
                  if (msgText.isEmpty) return;
                  commentController.clear();
                  Get.back();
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
                },
              )
            ],
          ),
        ),
      ),
      isScrollControlled: false,
      backgroundColor: Colors.transparent,
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10), 
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 1. Speaker toggle
          _bottomCircleIcon(
            icon: muted ? Icons.volume_off : Icons.volume_up,
            onTap: () {
              setState(() {
                muted = !muted;
                _videoPlayerController?.setVolume(muted ? 0.0 : 1.0);
              });
              try {
                _engine?.muteAllRemoteAudioStreams(muted);
              } catch (_) {}
              Fluttertoast.showToast(msg: muted ? "Room audio muted" : "Room audio active");
            },
          ),

          // 2. Microphone mute/unmute toggle (Requested by user)
          _bottomCircleIcon(
            icon: isMicMuted ? Icons.mic_off : Icons.mic,
            color: isMicMuted ? Colors.red.withOpacity(0.35) : null,
            iconColor: isMicMuted ? Colors.redAccent : Colors.white,
            onTap: () {
              setState(() {
                isMicMuted = !isMicMuted;
              });
              try {
                _engine?.muteLocalAudioStream(isMicMuted);
              } catch (_) {}
              Fluttertoast.showToast(msg: isMicMuted ? "Microphone muted" : "Microphone active");
            },
          ),
          
          // 3. Emoji reaction
          _bottomCircleIcon(
            icon: Icons.emoji_emotions_outlined,
            onTap: _showEmojiPicker,
          ),
          
          // 4. Chat bubble input
          _bottomCircleIcon(
            icon: Icons.chat_bubble_outline,
            onTap: _showChatInputDialog,
          ),

          // 5. 3D Luxury Gift Button (Image 3)
          GestureDetector(
            onTap: giftsheet,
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
                        color: const Color(0xFF7C4DFF).withOpacity(0.6),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: AppMediaImage("Images/icon_gift_emerald_box.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 2),
                const Text("Gift",
                    style: TextStyle(color: Colors.amber, fontSize: 9, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomCircleIcon({required IconData icon, required VoidCallback onTap, Color? color, Color? iconColor}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color ?? Colors.black.withOpacity(0.55),
          border: Border.all(color: Colors.white.withOpacity(0.25), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: Icon(icon, color: iconColor ?? Colors.white, size: 22)),
      ),
    );
  }

  void _onExitPressed() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B2E),
        title: const Text("Exit Room", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text("Would you like to keep listening in the background or end your session?", style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              globalRoomManager.minimizeRoom();
              Get.back();
            },
            child: const Text("Keep (Minimize)", style: TextStyle(color: Color(0xFF6B48FF), fontWeight: FontWeight.bold)),
          ),
          TextButton(
            onPressed: () async {
              try {
                Navigator.of(context, rootNavigator: true).pop();
              } catch (_) {}
              if (_leaveSent) {
                _safeExitRoom();
                return;
              }
              _leaveSent = true;
              try {
                bool isCurrentUserAdmin = isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"));
                final bool isHostUser = widget.liveHostId == userID;
                final bool isAppAdminNotHost = isCurrentUserAdmin && !isHostUser;
                if (widget.clientRole == ClientRoleType.clientRoleBroadcaster || isHostUser || isAppAdminNotHost) {
                  _mySocket?.emit("endRoom", {
                    "liveRoom": widget.liveRoomId,
                    "liveStreamingId": widget.liveRoomId,
                    "mongoId": widget.mongoID,
                    "userId": userID,
                    "callerId": userID,
                    "isHostExit": isHostUser,
                    "isAdminClose": isAppAdminNotHost,
                  });
                  await liveStreamingController.closeLive(
                    widget.liveRoomId,
                    liveUserMongoId: widget.mongoID,
                    userId: userID,
                    isAdminClose: isAppAdminNotHost,
                  );
                } else {
                  _mySocket?.emit("lessView", {
                    "liveStreamingId": widget.liveRoomId,
                    "mongoId": widget.mongoID,
                    "userId": userID,
                  });
                }
              } catch (e) {
                debugPrint("Error closing live: $e");
              }
              _safeExitRoom();
            },
            child: const Text("End Session", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showReaction(String emoji) {
    if (!mounted) return;
    late ReactionItem reaction;
    reaction = ReactionItem(
      key: UniqueKey(),
      emoji: emoji,
      onComplete: () {
        if (mounted) {
          setState(() {
            _reactions.remove(reaction);
          });
        }
      },
    );
    setState(() {
      _reactions.add(reaction);
    });
  }

  void _showEmojiPicker() {
    LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
      final msgId = "emoji_${userID}_${DateTime.now().microsecondsSinceEpoch}";
      try {
        liveSocket.emit("reaction", {
          "liveRoom": widget.liveRoomId,
          "liveStreamingId": widget.liveRoomId,
          "emoji": emoji,
          'userID': userID,
          "msgId": msgId,
          "clientRendered": true,
        });
      } catch (_) {}
      _showReaction(emoji);
    });
  }

  void giftsheet() {
    Get.bottomSheet(
      LuxuryGiftSheet(
        hostName: widget.liveHostId == userID ? userName : "Host",
        hostImage: userProfile.value,
        hostId: widget.liveHostId,
        seats: seats,
        viewers: _roomViewers,
        onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
          _handleSendLuxuryGift(gift, recipientId, recipientName, recipientImage, multiplier);
        },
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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Align(
            alignment: Alignment.bottomRight,
            child: Transform.translate(
              offset: Offset(
                -startX + (math.sin(_controller.value * math.pi * 4) * 30),
                -100 - _positionAnimation.value,
              ),
              child: Opacity(
                opacity: _opacityAnimation.value,
                child: Text(widget.emoji, style: const TextStyle(fontSize: 32)),
              ),
            ),
          );
        },
      ),
    );
  }
}
