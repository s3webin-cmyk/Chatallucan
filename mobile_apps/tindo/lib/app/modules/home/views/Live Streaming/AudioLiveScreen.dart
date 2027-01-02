import 'LuxuryGiftSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'PkRewardDialog.dart';
import 'LuxuryEmojiSheet.dart';
import 'RoomTreasureChestBottomSheet.dart';
import 'RoomInAppChatBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/messages_controller.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:chat_all_u_can/app/services/diag_log.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/custom/seat_request_dialog.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';
import 'package:chat_all_u_can/app/custom/room_permission_helper.dart';
import 'package:chat_all_u_can/app/data/APP_variables/RoomLevelRules.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';

import 'package:agora_rtc_engine/agora_rtc_engine.dart' hide Rect;
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomProfileBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomModeBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomMusicBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LiveRoomOptionBottomSheets.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomTasksBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AdminRoomControlsBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/MemberGroupBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomShareBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/GiftPkOverlay.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomTasksDialog.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/RoomAnnouncementScreen.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/IntimacyTreasureBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/PKBattleBottomSheet.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/Backpack_View.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/custom/ChatBubbleStyle.dart';
import 'package:video_player/video_player.dart';
import 'package:file_picker/file_picker.dart';
import 'YouTubeSearchBottomSheet.dart';
import 'RoomYouTubePlayerWidget.dart';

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
import '../../../User_Profile/views/Refill_coin.dart';
import 'dart:ui' as ui;
import '../VerificationTick.dart';

ImageProvider? safeNetworkImage(dynamic url) {
  if (url == null) return null;
  String s = url.toString().trim();
  if (s.isEmpty || s == 'null') return null;
  String resolved = Constant.resolveImage(s);
  if (resolved.isEmpty || !resolved.startsWith('http')) return null;
  return NetworkImage(resolved);
}

class AudioLiveScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final String liveHostId;
  final String liveRoomId;
  final ClientRoleType clientRole;
  final String mongoID;
  final String? backgroundSkin;
  final String? liveHostImage;
  final String? liveHostName;
  final String? adminId;
  final String? adminName;
  final String? adminImage;
  final String? roomTitle;
  final String? roomNumber;
  final bool isPermanentAdminRoom;
  final bool isFamilyRoom;
  final String? familyId;
  final String? familyRoomAccess;

  const AudioLiveScreen({
    super.key,
    required this.token,
    required this.liveRoomId,
    required this.clientRole,
    required this.channelName,
    required this.liveHostId,
    required this.mongoID,
    this.backgroundSkin,
    this.liveHostImage,
    this.liveHostName,
    this.adminId,
    this.adminName,
    this.adminImage,
    this.roomTitle,
    this.roomNumber,
    this.isPermanentAdminRoom = false,
    this.isFamilyRoom = false,
    this.familyId,
    this.familyRoomAccess,
  });

  static bool isInviteForCurrentUser(dynamic data, String currentUserId) {
    if (data is! Map) return false;
    final targetId = (data['userId'] ?? '').toString().trim();
    return targetId.isNotEmpty && targetId == currentUserId;
  }

  static Map<String, int?> parsePkScoreUpdate(dynamic data) {
    if (data is! Map) return const {'score1': null, 'score2': null};
    final raw1 = data['hostAScore'] ?? data['score1'];
    final raw2 = data['hostBScore'] ?? data['score2'];
    return {
      'score1': raw1 != null ? num.tryParse(raw1.toString())?.toInt() : null,
      'score2': raw2 != null ? num.tryParse(raw2.toString())?.toInt() : null,
    };
  }

  static String parsePkPunishment(dynamic data) {
    if (data is! Map) return '';
    return (data['punishment'] ?? data['dareText'] ?? '').toString();
  }

  /// Reads cleared timestamp from either `clearedAt` or `chatClearedAt`.
  static String resolveClearedAt(dynamic data) {
    if (data is! Map) return '';
    final raw = data['clearedAt'] ?? data['chatClearedAt'] ?? '';
    final s = raw.toString().trim();
    return (s == 'null') ? '' : s;
  }

  /// Prefers explicit `data['seatIndex']` when accepting an invite if valid and unoccupied.
  static int resolveInviteSeatIndex(dynamic data, List seats, int activeMicCount) {
    if (data is Map && data['seatIndex'] != null) {
      final requested = int.tryParse(data['seatIndex'].toString());
      if (requested != null && requested >= 0 && requested < activeMicCount) {
        if (requested >= seats.length) {
          return requested;
        }
        final seat = seats[requested];
        if (seat == null || (seat is Map && seat['userId'] == null)) {
          return requested;
        }
      }
    }
    int emptyIndex = seats.indexWhere((element) => element != null && element['userId'] == null);
    if (emptyIndex == -1 && seats.length < activeMicCount) {
      emptyIndex = seats.length;
    }
    return emptyIndex;
  }

  @override
  State<AudioLiveScreen> createState() => _AudioLiveScreenState();
}

class _AudioLiveScreenState extends State<AudioLiveScreen>
    with SingleTickerProviderStateMixin {
  Widget? _activeGiftAnimation;
  bool _isHostOffline = false;
  bool _isPermanentAdminRoom = false;
  bool _isFamilyRoom = false;
  String? _familyId;
  String _familyRoomAccess = "Family Only";
  bool _isFamilyMember = false;
  bool _isTogglingFamilyAccess = false;
  String? _currentRoomTitle;
  String? _currentSkin;
  String? _roomNumber;
  io.Socket? _mySocket;
  final List<HostComment> _roomComments = [];
  final Set<String> _seenEmojiIds = {};
  final Map<String, int> _recentCommentKeys = {};
  String _lastSentCommentText = "";
  int _lastSentCommentAtMs = 0;

  void _addRoomComment(HostComment comment) {
    if (comment.msgId.isNotEmpty && _roomComments.any((c) => c.msgId == comment.msgId)) {
      return;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final contentKey = "${comment.userID ?? ''}_${comment.user ?? ''}_${comment.message}";
    final prevMs = _recentCommentKeys[contentKey];
    if (prevMs != null && (nowMs - prevMs) < 1500) {
      return;
    }
    _recentCommentKeys[contentKey] = nowMs;
    if (_recentCommentKeys.length > 80) {
      _recentCommentKeys.removeWhere((_, ts) => (nowMs - ts) > 5000);
    }
    _roomComments.insert(0, comment);
    if (_roomComments.length > 40) {
      _roomComments.removeRange(40, _roomComments.length);
    }
  }

  void _handleSendLuxuryGift(LuxuryGiftModel gift, String recipientId, String recipientName, String recipientImage, int multiplier) {
    if (recipientId.isEmpty) {
      Fluttertoast.showToast(msg: "Please select a recipient.");
      return;
    }
    final int diamondEq = gift.diamondEquivalentFor(gift.selectedCurrency, multiplier);
    try {
      liveSocket.emit("UserGift", {
        "liveStreamingId": widget.liveRoomId,
        "liveRoom": widget.liveRoomId,
        "mongoId": widget.mongoID,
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
        "coin": diamondEq,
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

    if (_pkActive) {
      setState(() {
        if (recipientId == _pkChallenger1Id) {
          _pkScore1 += diamondEq;
        } else {
          _pkScore2 += diamondEq;
        }
      });
    }

    Fluttertoast.showToast(msg: "Sent ${gift.name} x$multiplier!");
  }

  LiveUsercontroller liveUserController = Get.put(LiveUsercontroller());
  LiveStreamingController liveStreamingController =
      Get.put(LiveStreamingController());
  BranchIOController branchIOController = Get.put(BranchIOController());
  late RtcEngine _engine;
  bool _hasCreatedEngine = false;
  bool _isUiReady = false;
  bool _isExitingRoom = false;
  bool _leaveSent = false;

  RtcEngine? get _usableEngine =>
      (_hasCreatedEngine && isAgoraEngineUsable(_engine)) ? _engine : null;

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
      RoomMusicController.to.clearRoomContext();
    } catch (_) {}
    globalRoomManager.closeRoom(callerWidget: widget);
    globalRoomManager.exitRoomToApp(
      context: mounted ? context : null,
      fallbackHome: () => const MyApp(),
    );
  }
  int view = 0;
  List seats = [];
  List viewData = [];
  String activeSkin = "Nature";
  int activeMicCount = 10;
  String _roomMode = "chat";
  String _micPermission = "Everyone";
  String _roomEnterPermission = "Everyone";
  List<dynamic> _roomAdmins = [];
  String _musicTrackName = "";
  bool _isMusicPlaying = false;
  bool _entryCheckRan = false;
  String _roomFrame = "";
  bool _isFollowingRoom = false;
  bool _hideWelcomeNotice = false;
  bool _isEntryAuthorized = false;
  String currentHostName = "";
  String currentHostImage = "";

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
  bool _hasEngineError = false;
  final Set<String> _pendingSeatRequestUsers = {};
  String _engineErrorMsg = "";
  final _users = <int>[];
  Set<String> _speakingUserIds = {};
  Set<int> _speakingAgoraUids = {};
  Timer? _speakingClearTimer;
  bool isGiftShowing = false;
  String gift = "";
  String count = "";
  String senderUserName = "";
  TextEditingController commentController = TextEditingController();
  ScrollController scrollController = ScrollController();
  final Map<int, String> _seatActiveEmoji = {};
  final Map<int, Timer> _seatEmojiTimers = {};
  final MessagesController _messagesController = Get.put(MessagesController());

  // ── Intimacy Treasure ──────────────────────────────────────────────────────
  bool _intimacyActive = false;
  int _intimacySecondsLeft = 0;
  Timer? _intimacyTimer;
  int _pkPowerBar = 0; // 0-100

  // ── PK Battle ──────────────────────────────────────────────────────────────
  bool _pkActive = false;
  bool _pkPendingApproval = false;
  String _pkBattleId = '';
  bool _pkInForfeit = false;
  int _forfeitSecondsLeft = 60;
  Timer? _forfeitTimer;
  String _pkPunishmentDare = '';
  String _pkWinnerName = '';
  String _pkWinnerId = '';
  String _pkChallenger1 = '';
  String _pkChallenger1Id = '';
  String _pkChallenger1Image = '';
  String _pkChallenger2 = '';
  String _pkChallenger2Id = '';
  String _pkChallenger2Image = '';
  int _pkScore1 = 0;
  int _pkScore2 = 0;
  int _pkSecondsLeft = 0;
  Timer? _pkTimer;

  // In-Room Gift PK & Fan Level States
  bool _showGiftPkOverlay = false;
  Map<String, dynamic>? _currentGiftPkState;
  String _lastChatClearedAt = "";
  int _roomExp = 150;
  int _roomTargetExp = 5250;
  int _roomLevel = 1;
  Map<String, dynamic>? _activeFanLevelUp;

  String? _currentRoomImage;
  String? _announcement = "Welcome everyone! Let's chat and have fun together!";
  String _roomPresentation = "";
  int _staySeconds = 0;
  Timer? _stayTimer;
  Timer? _fanLevelUpDismissTimer;
  Timer? _roomSyncTimer;
  Timer? _uiSafetyTimer;
  int _chatMessagesCount = 0;
  int _giftCount = 0;
  int _shareCount = 0;
  bool _isVideoRoomMode = false;
  VideoPlayerController? _videoPlayerController;
  bool _isVideoPaused = false;
  String _currentVideoUrl = "https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4";
  String? _currentYoutubeVideoId;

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
      _currentVideoUrl = url;
      if (isLocal) {
        _videoPlayerController = VideoPlayerController.file(
          File(url),
          videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
        )
          ..initialize().then((_) {
            if (mounted) {
              setState(() {
                _videoPlayerController?.setLooping(true);
                _videoPlayerController?.play();
                _isVideoPaused = false;
              });
            }
          }).catchError((e) {
            log("Video file init error: $e");
          });
      } else {
        Uri? parsedUri = Uri.tryParse(url);
        if (parsedUri != null) {
          _videoPlayerController = VideoPlayerController.networkUrl(
            parsedUri,
            videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
          )
            ..initialize().then((_) {
              if (mounted) {
                setState(() {
                  _videoPlayerController?.setLooping(true);
                  _videoPlayerController?.play();
                  _isVideoPaused = false;
                });
              }
            }).catchError((e) {
              log("Video network init error: $e");
            });
        }
      }
    } catch (e) {
      log("Video setup error: $e");
    }
  }

  bool get _isHostOrRoomAdmin =>
      widget.liveHostId == userID ||
      isAppAdmin.value ||
      parseSafeBool(getstorage.read("isAppAdmin")) ||
      _roomAdmins.any((a) => a.toString() == userID.toString());

  void _changeVideoUrlDialog() {
    if (!_isHostOrRoomAdmin) {
      Fluttertoast.showToast(msg: "Only Host or Room Admins can play/watch videos in this room!");
      return;
    }
    YouTubeSearchBottomSheet.show(
      context,
      onVideoSelected: (vUrl, ytId, title, thumb) {
        _initVideoPlayer(vUrl, ytId: ytId);
        try {
          liveSocket.emit("changeVideoUrl", {
            "liveRoom": widget.liveRoomId,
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
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.video,
      );
      if (result != null && result.files.single.path != null) {
        String path = result.files.single.path!;
        _initVideoPlayer(path, isLocal: true);
        Fluttertoast.showToast(msg: "Playing selected local video!");
      }
    } catch (e) {
      log("Pick video error: $e");
    }
  }

  void _switchRoomMode(String mode) {
    if (!_isHostOrRoomAdmin) {
      Fluttertoast.showToast(msg: "Only Host or Room Admins can switch PK, Music, or Video mode!");
      return;
    }
    final normalized = mode.trim().isEmpty ? "chat" : mode.trim();
    if (normalized == "videoRoom") {
      setState(() {
        _roomMode = "videoRoom";
        _isVideoRoomMode = true;
      });
      _initVideoPlayer(_currentVideoUrl);
      try {
        liveSocket.emit("changeRoomMode", {
          "mode": "videoRoom",
          "videoUrl": _currentVideoUrl,
          "liveRoom": widget.liveRoomId,
        });
      } catch (_) {}
      Fluttertoast.showToast(
        msg: "Switched to Cinema Video Room Mode!",
        backgroundColor: Colors.purple,
        textColor: Colors.white,
      );
    } else if (normalized == "music") {
      setState(() {
        _roomMode = "music";
        _isVideoRoomMode = false;
      });
      _videoPlayerController?.pause();
      _videoPlayerController?.dispose();
      _videoPlayerController = null;
      final eng = _usableEngine;
      if (eng != null) {
        RoomMusicController.to.attachRoomContext(
          engine: eng,
          liveRoomId: widget.liveRoomId,
          socket: liveSocket,
        );
      }
      try {
        liveSocket.emit("changeRoomMode", {
          "mode": "music",
          "liveRoom": widget.liveRoomId,
          "trackName": RoomMusicController.to.currentTrackTitle.value,
          "isPlaying": RoomMusicController.to.isPlaying.value,
        });
      } catch (_) {}
      Fluttertoast.showToast(
        msg: "Music Mode Activated!",
        backgroundColor: const Color(0xFF7B3AF5),
        textColor: Colors.white,
      );
      if (RoomMusicController.to.playlist.isEmpty && _isHostOrRoomAdmin) {
        Get.bottomSheet(
          const RoomMusicBottomSheet(),
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
        );
      }
    } else if (normalized == "truthDare" || normalized == "pk") {
      setState(() {
        _roomMode = normalized;
        _isVideoRoomMode = false;
      });
      try {
        liveSocket.emit("changeRoomMode", {
          "mode": normalized,
          "liveRoom": widget.liveRoomId,
        });
      } catch (_) {}
    } else {
      setState(() {
        _roomMode = "chat";
        _isVideoRoomMode = false;
      });
      _videoPlayerController?.pause();
      _videoPlayerController?.dispose();
      _videoPlayerController = null;
      if (_isMusicPlaying) {
        RoomMusicController.to.stopMusic();
        _isMusicPlaying = false;
      }
      try {
        liveSocket.emit("changeRoomMode", {
          "mode": "audio",
          "liveRoom": widget.liveRoomId,
        });
      } catch (_) {}
      Fluttertoast.showToast(msg: "Switched to Chat / Audio Room Mode");
    }
    try {
      http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
        headers: _authHeaders(json: true),
        body: jsonEncode({"userId": userID, "mode": _roomMode}),
      );
    } catch (_) {}
  }

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  Future<void> _refreshWalletFromServer() async {
    if (userID.isEmpty) return;
    try {
      final uri = Uri.parse("${Constant.BASE_URL}${Constant.walletStats}")
          .replace(queryParameters: {"userId": userID});
      final res = await http.get(uri, headers: _authHeaders());
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data["status"] == true) {
          final wallet = data["wallet"] ?? data["stats"] ?? data;
          if (wallet is Map) {
            if (wallet["coin"] != null) {
              userCoins.value = num.tryParse(wallet["coin"].toString())?.toInt() ?? userCoins.value;
              getstorage.write("UserCoins", userCoins.value);
            }
            if (wallet["diamond"] != null) {
              userDiamond.value = num.tryParse(wallet["diamond"].toString())?.toInt() ?? userDiamond.value;
              getstorage.write("UserDiamond", userDiamond.value);
            }
          }
        }
      }
    } catch (_) {}
  }

  Widget _buildCinemaVideoArea() {
    if (_currentYoutubeVideoId != null && _currentYoutubeVideoId!.isNotEmpty) {
      return RoomYouTubePlayerWidget(
        youtubeVideoId: _currentYoutubeVideoId!,
        isHost: _isHostOrRoomAdmin,
        onChangeVideo: _changeVideoUrlDialog,
      );
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
      height: 215,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.black,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Video Player
          if (_videoPlayerController != null && _videoPlayerController!.value.isInitialized)
            GestureDetector(
              onTap: () {
                if (_isHostOrRoomAdmin) {
                  setState(() {
                    if (_videoPlayerController!.value.isPlaying) {
                      _videoPlayerController!.pause();
                      _isVideoPaused = true;
                    } else {
                      _videoPlayerController!.play();
                      _isVideoPaused = false;
                    }
                  });
                }
              },
              child: SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: _videoPlayerController!.value.size.width,
                    height: _videoPlayerController!.value.size.height,
                    child: RepaintBoundary(
                      child: VideoPlayer(_videoPlayerController!),
                    ),
                  ),
                ),
              ),
            )
          else
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  CircularProgressIndicator(color: Colors.amber),
                  SizedBox(height: 8),
                  Text(
                    "Loading HD Video...",
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),

          // Top right Change Video button (Host only)
          if (widget.liveHostId == userID || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin")))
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

          // Bottom-left "HD VIDEO" tag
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

          // Paused Indicator
          if (_isVideoPaused)
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pause_circle_filled, color: Colors.amber, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      "${userName.isNotEmpty ? userName : 'Host'} ... paused video",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),

          // Video Progress Bar Indicator
          if (_videoPlayerController != null &&
              _videoPlayerController!.value.isInitialized &&
              _videoPlayerController!.value.duration.inMilliseconds > 0)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: VideoProgressIndicator(
                _videoPlayerController!,
                allowScrubbing: widget.liveHostId == userID || isAppAdmin.value,
                colors: const VideoProgressColors(
                  playedColor: Colors.redAccent,
                  bufferedColor: Colors.white38,
                  backgroundColor: Colors.black54,
                ),
              ),
            ),
        ],
      ),
    );
  }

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

  Widget _buildRedChairSeat(int index, {double cellWidth = 54.0}) {
    var seat = seats.length > index ? seats[index] : null;
    bool isLocked = seat != null ? parseSafeBool(seat["isLocked"]) : false;
    bool isEmpty = seat == null || seat["userId"] == null || seat["userId"].toString().isEmpty || seat["userId"].toString() == "null";
    bool isMe = seat != null && seat["userId"] == userID;
    bool isHost = _isHostOrRoomAdmin;
    bool isSpeaking = !isEmpty && _isSeatSpeaking(seat);
    bool isSeatMuted = seat != null && seat["isMuted"] == true;
    final double chairW = (cellWidth * 0.78).clamp(32.0, 46.0);
    final double chairH = (chairW * 1.13).clamp(36.0, 52.0);
    final double innerW = (chairW * 0.65).clamp(22.0, 30.0);
    final double innerH = (chairH * 0.69).clamp(25.0, 36.0);
    final double labelW = (cellWidth - 2).clamp(34.0, 70.0);

    return GestureDetector(
      onTap: () async {
        if (isLocked && !isHost) {
          Fluttertoast.showToast(msg: "Seat ${index + 1} is locked by host");
          return;
        }
        if (isEmpty) {
          if (!isHost) {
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
          }
          int currentSeat = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == userID);
          if (currentSeat != -1 && currentSeat != index) {
            liveSocket.emit("leaveSeat", {
              "liveRoom": widget.liveRoomId,
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
              "seatIndex": currentSeat,
            });
          }
          liveSocket.emit("joinSeat", {
            "liveRoom": widget.liveRoomId,
            "liveStreamingId": widget.liveRoomId,
            "mongoId": widget.mongoID,
            "userId": userID,
            "uniqueId": userUniqueId,
            "name": userName,
            "profileImage": userProfile.value,
            "seatIndex": index,
          });
          try {
            final eng = _usableEngine;
            if (eng != null) {
              await eng.enableAudio();
              await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
              await enableAgoraSpeakerphone(eng);
              await eng.muteLocalAudioStream(false);
            }
          } catch (_) {}
          Fluttertoast.showToast(msg: "Joined Seat ${index + 1}!");
        } else if (isMe || isHost) {
          Get.bottomSheet(
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF1F1F2C),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("Seat ${index + 1} Options", style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: const Icon(Icons.exit_to_app, color: Colors.redAccent),
                    title: Text(isMe ? "Leave Seat" : "Remove from Seat", style: const TextStyle(color: Colors.white)),
                    onTap: () {
                      Get.back();
                      if (isMe) {
                        liveSocket.emit("leaveSeat", {
                          "liveRoom": widget.liveRoomId,
                          "liveStreamingId": widget.liveRoomId,
                          "mongoId": widget.mongoID,
                          "userId": userID,
                          "seatIndex": index,
                        });
                        demoteAgoraToAudienceSeat(_usableEngine);
                        Fluttertoast.showToast(msg: "Left Seat ${index + 1}");
                      } else {
                        liveSocket.emit("removeSeat", {
                          "liveRoom": widget.liveRoomId,
                          "liveStreamingId": widget.liveRoomId,
                          "mongoId": widget.mongoID,
                          "seatIndex": index,
                        });
                        Fluttertoast.showToast(msg: "Removed from Seat ${index + 1}");
                      }
                    },
                  ),
                  if (isHost)
                    ListTile(
                      leading: Icon(isLocked ? Icons.lock_open : Icons.lock, color: Colors.amber),
                      title: Text(isLocked ? "Unlock Seat" : "Lock Seat", style: const TextStyle(color: Colors.white)),
                      onTap: () {
                        Get.back();
                        liveSocket.emit("lockSeat", {
                          "liveStreamingId": widget.mongoID,
                          "seatIndex": index,
                          "lock": !isLocked,
                        });
                        setState(() {
                          if (seat != null) seat["isLocked"] = !isLocked;
                        });
                        Fluttertoast.showToast(msg: isLocked ? "Seat ${index + 1} unlocked" : "Seat ${index + 1} locked");
                      },
                    ),
                ],
              ),
            ),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: chairH,
            width: chairW,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFEE2222),
                  Color(0xFF880008),
                ],
              ),
              boxShadow: [
                if (isSpeaking)
                  BoxShadow(
                    color: const Color(0xFF2979FF).withOpacity(0.7),
                    spreadRadius: 2,
                    blurRadius: 10,
                  )
                else
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    spreadRadius: 1,
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
              ],
              border: Border.all(
                color: isSpeaking
                    ? const Color(0xFF2979FF)
                    : (isLocked ? Colors.amber : const Color(0xFFFF4444)),
                width: isSpeaking ? 2.0 : (isLocked ? 1.5 : 1),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: innerW,
                  height: innerH,
                  decoration: BoxDecoration(
                    color: const Color(0xFF6B0005),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isLocked
                        ? const Icon(Icons.lock, color: Colors.amberAccent, size: 16)
                        : (isEmpty
                            ? const Icon(Icons.mic, color: Colors.white70, size: 16)
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: (seat != null && seat["profileImage"] != null && seat["profileImage"].toString().trim().isNotEmpty && seat["profileImage"].toString() != "null")
                                    ? CachedNetworkImage(
                                        imageUrl: Constant.resolveImage(seat["profileImage"].toString()),
                                        fit: BoxFit.cover,
                                        width: innerW,
                                        height: innerH,
                                        errorWidget: (c, u, e) => const Icon(Icons.person, color: Colors.white, size: 16),
                                      )
                                    : const Icon(Icons.person, color: Colors.white, size: 16),
                              )),
                  ),
                ),
                Positioned(
                  left: 2,
                  top: 13,
                  bottom: 13,
                  child: Container(
                    width: 3.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5555),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 13,
                  bottom: 13,
                  child: Container(
                    width: 3.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5555),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (!isEmpty && isSeatMuted)
                  Positioned(
                    bottom: 2,
                    right: 2,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.mic_off, color: Colors.white, size: 10),
                    ),
                  )
                else if (isSpeaking)
                  Positioned(
                    bottom: 2,
                    right: 2,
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
                      child: const Icon(Icons.mic, color: Colors.white, size: 10),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            width: labelW,
            child: Text(
              isEmpty ? "◂ ${index + 1} ▸" : (seat?["name"] ?? "◂ ${index + 1} ▸"),
              style: const TextStyle(color: Colors.white70, fontSize: 9.5, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!isEmpty)
            SizedBox(
              width: labelW,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  () {
                    final uq = (seat?["uniqueId"] ?? "").toString().trim();
                    final uid = (seat?["userId"] ?? "").toString().trim();
                    if (uq.isEmpty && uid.isEmpty) return "";
                    return "ID:${formatNumericId(uid, preferredNumeric: uq)}";
                  }(),
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 10.0, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVideoRoomRightOverlays() {
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // 1. Blue Chat Bubble
          GestureDetector(
            onTap: () => RoomInAppChatBottomSheet.show(context),
            child: Container(
              width: 38,
              height: 38,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF1E88E5),
                boxShadow: [BoxShadow(color: Colors.blueAccent, blurRadius: 4)],
              ),
              child: const Icon(Icons.chat_bubble, color: Colors.white, size: 20),
            ),
          ),
          // 2. PK Battle Button
          GestureDetector(
            onTap: () {
              if (_pkActive) {
                Fluttertoast.showToast(msg: "A PK Battle is already active!");
              } else {
                _showStartPKDialog();
              }
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [
                      BoxShadow(color: Colors.deepPurple.withOpacity(0.5), blurRadius: 6),
                    ],
                  ),
                  child: ClipOval(
                    child: AppMediaImage("Images/icon_pk_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 1),
                const Text("PK Battle", style: TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          // 3. Room Treasure Chest Button
          GestureDetector(
            onTap: () {
              int powerBar = _pkPowerBar > 0 ? _pkPowerBar : ((_roomExp / (_roomTargetExp > 0 ? _roomTargetExp : 5250)) * 100).round().clamp(0, 100);
              RoomTreasureChestBottomSheet.show(
                context,
                liveRoomId: widget.liveRoomId,
                mongoID: widget.mongoID,
                roomLevel: _roomLevel,
                currentPowerBar: powerBar,
                onRewardClaimed: (diamonds) {
                  setState(() {
                    thisLiveCoin += diamonds;
                  });
                },
              );
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 1.5),
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 6),
                    ],
                  ),
                  child: ClipOval(
                    child: AppMediaImage("Images/icon_chest_3d.jpg", fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(height: 1),
                const Text("Treasure", style: TextStyle(color: Colors.white, fontSize: 7.5, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _startIntimacyEvent(String gift, int durationMinutes) {
    _intimacyTimer?.cancel();
    setState(() {
      _intimacyActive = true;
      _intimacySecondsLeft = durationMinutes * 60;
    });
    _intimacyTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _intimacySecondsLeft--;
        if (_intimacySecondsLeft <= 0) {
          _intimacyActive = false;
          t.cancel();
          Fluttertoast.showToast(msg: 'Intimacy Bond ended!');
        }
      });
    });

    // Notify others in room if host
    if (userID == widget.liveHostId) {
      try {
        liveSocket.emit('intimacyEventStarted', {
          'roomId': widget.liveRoomId,
          'mongoId': widget.mongoID,
          'gift': gift,
          'duration': durationMinutes,
        });
      } catch (_) {}
    }
  }

  void _showStartPKDialog() {
    if (!_isHostOrRoomAdmin) {
      Fluttertoast.showToast(msg: "Only Host or Room Admins can start PK in PK Room!");
      return;
    }
    final List<Map<String, dynamic>> potentialOpponents = [];
    final Set<String> addedUserIds = {userID};

    // 1. Host (if not self)
    if (widget.liveHostId != userID && widget.liveHostId.isNotEmpty) {
      potentialOpponents.add({
        'userId': widget.liveHostId,
        'name': currentHostName.isNotEmpty ? currentHostName : 'Host',
        'profileImage': currentHostImage,
        'role': 'Host',
        'liveStreamingId': widget.liveRoomId,
      });
      addedUserIds.add(widget.liveHostId);
    }

    // 2. Seated users on stage
    for (var seat in seats) {
      if (seat is Map && seat['userId'] != null && seat['userId'].toString().isNotEmpty) {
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
    for (var v in viewData) {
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
      hostName: currentHostName.isNotEmpty ? currentHostName : userName,
      hostImage: currentHostImage.isNotEmpty ? currentHostImage : userProfile.value,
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

  Future<void> _sendPKChallenge({
    required String challengeeName,
    required String challengeeId,
    required String challengeeImage,
    String challengeeRoomId = '',
    int durationSeconds = 180,
  }) async {
    final bool isHost = userID == widget.liveHostId;
    final String targetRoom = challengeeRoomId.isNotEmpty ? challengeeRoomId : widget.liveRoomId;

    // Call backend API to initiate PK Battle and wait for battleId before emitting socket events
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}pkBattle/challenge"),
        headers: _authHeaders(json: true),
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
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data is Map && data['status'] == true) {
          _pkBattleId = (data['battleId'] ?? data['battle']?['_id'] ?? data['data']?['_id'])?.toString() ?? '';
        }
      }
    } catch (_) {}

    if (!mounted) return;

    if (isHost && (challengeeRoomId.isEmpty || challengeeRoomId == widget.liveRoomId)) {
      // Host starts in-room PK immediately
      _startPKBattle(
        p1Name: userName,
        p1Id: userID,
        p1Image: userProfile.value,
        p2Name: challengeeName,
        p2Id: challengeeId,
        p2Image: challengeeImage,
        durationSeconds: durationSeconds,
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
      // Non-host in-room or cross-room challenge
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
          'targetId': challengeeId,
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
                        durationSeconds: dur,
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
    required String p1Name, required String p1Id, required String p1Image,
    required String p2Name, required String p2Id, required String p2Image,
    int durationSeconds = 180,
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
      _pkSecondsLeft = durationSeconds > 0 ? durationSeconds : 180;
    });

    _pkTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _pkSecondsLeft--;
        if (_pkSecondsLeft <= 0) {
          t.cancel();
          _endPKBattle();
        }
      });
    });
    Fluttertoast.showToast(msg: '🔥 PK Battle live! Send gifts to push the meter!');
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

    // Notify backend completeBattle to credit Diamonds & PK EXP in real time
    http.post(
      Uri.parse("${Constant.BASE_URL}pkBattle/completeBattle"),
      headers: _authHeaders(json: true),
      body: jsonEncode({
        "battleId": _pkBattleId,
        "winnerId": winnerId,
        "hostAScore": _pkScore1,
        "hostBScore": _pkScore2,
      }),
    ).then((res) {
      if (res.statusCode == 200) {
        log("PK completeBattle: ${res.body}");
      }
    }).catchError((_) {});

    Fluttertoast.showToast(
      msg: isDraw ? "PK Battle Draw! 🤝" : "PK Ended! Winner: $winnerName 🏆",
      toastLength: Toast.LENGTH_LONG,
    );

    // If current user won, pop up dare / punishment picker
    if (userID == winnerId && !isDraw) {
      _showPunishmentDarePicker();
    }

    // Start 60-second forfeit countdown
    _forfeitTimer?.cancel();
    _forfeitTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        _forfeitSecondsLeft--;
        if (_forfeitSecondsLeft <= 0) {
          t.cancel();
          _pkActive = false;
          _pkInForfeit = false;
          _refreshWalletFromServer();
          Fluttertoast.showToast(msg: "PK Battle & Forfeit finished! 🏁");
        }
      });
    });
  }

  void _showPunishmentDarePicker() {
    http.get(
      Uri.parse("${Constant.BASE_URL}pkBattle/punishments"),
      headers: _authHeaders(),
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
      headers: _authHeaders(json: true),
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

  void _triggerSeatEmoji({
    required int seatIndex,
    required String emoji,
    String? senderName,
    String? senderImage,
    String? senderId,
    String? msgId,
  }) {
    if (!mounted) return;
    final resolvedMsgId = (msgId != null && msgId.isNotEmpty)
        ? msgId
        : "emoji_${senderId ?? userID}_${DateTime.now().microsecondsSinceEpoch}";
    if (!_seenEmojiIds.add(resolvedMsgId)) {
      return;
    }
    if (_seenEmojiIds.length > 100) {
      _seenEmojiIds.remove(_seenEmojiIds.first);
    }
    if (seatIndex >= 0) {
      _seatEmojiTimers[seatIndex]?.cancel();
      setState(() {
        _seatActiveEmoji[seatIndex] = emoji;
      });
      _seatEmojiTimers[seatIndex] = Timer(const Duration(milliseconds: 2800), () {
        if (mounted) {
          setState(() {
            _seatActiveEmoji.remove(seatIndex);
          });
        }
      });
    }

    if (senderName != null && senderName.isNotEmpty) {
      setState(() {
        _addRoomComment(HostComment(
          image: senderImage ?? userProfile.value,
          user: senderName,
          message: emoji,
          userID: senderId ?? userID,
          totalViews: 0,
          chatBubble: (getstorage.read("chatBubble") ?? "").toString(),
          msgId: resolvedMsgId,
        ));
      });
    }
  }

  void _handleIncomingEmoji(dynamic data) {
    if (!mounted || data == null) return;
    String emoji = data["emoji"]?.toString() ?? "";
    if (emoji.isEmpty) return;
    String sId = data["userID"]?.toString() ?? data["userId"]?.toString() ?? "";
    String sName = data["userName"]?.toString() ?? data["name"]?.toString() ?? "";
    String sImage = data["userImage"]?.toString() ?? data["profileImage"]?.toString() ?? "";
    String? msgId = data["msgId"]?.toString();

    int sIndex = -1;
    if (data["seatIndex"] != null && data["seatIndex"] is int) {
      sIndex = data["seatIndex"];
    } else if (sId.isNotEmpty) {
      sIndex = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == sId);
      if (sIndex == -1 && (sId == widget.liveHostId || sId == widget.mongoID)) {
        sIndex = 0;
      }
    }

    _triggerSeatEmoji(
      seatIndex: sIndex,
      emoji: emoji,
      senderName: sName,
      senderImage: sImage,
      senderId: sId,
      msgId: msgId,
    );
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
      child: ListView.builder(
        reverse: true,
        padding: const EdgeInsets.only(top: 24),
        controller: scrollController,
        itemCount: _roomComments.length,
          itemBuilder: (context, index) {
            var comment = _roomComments[index];
            if ((comment.user ?? "").toString().trim().toLowerCase() == "system") {
              return const SizedBox.shrink();
            }
            final bubbleSpec = ChatBubbleStyle.resolve(comment.chatBubble);
            final senderColor = bubbleSpec?.senderColor ?? const Color(0xFFFFD54F);
            final msgColor = bubbleSpec?.textColor ?? Colors.white;
            return Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: ChatBubbleStyle.roomDecoration(comment.chatBubble),
                      child: RichText(
                        text: TextSpan(
                          children: [
                            if (bubbleSpec != null && bubbleSpec.badge.isNotEmpty)
                              TextSpan(
                                text: "${bubbleSpec.badge} ",
                                style: const TextStyle(fontSize: 12),
                              ),
                            TextSpan(
                              text: "${comment.user}: ",
                              style: TextStyle(
                                color: senderColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            WidgetSpan(child: VerificationTick(totalViews: comment.totalViews, size: 13)),
                            const TextSpan(text: " "),
                            TextSpan(
                              text: comment.message,
                              style: TextStyle(color: msgColor, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ],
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
      "view",
      "comment",
      "chatCleared",
      "hostOfflineStatus",
      "roomEnded",
      "seatUpdate",
      "roomAdminsUpdated",
      "roomSettingsUpdate",
      "familyRoomAccessUpdated",
      "roomAccessDenied",
      "roomModeChanged",
      "roomMusicState",
      "roomProfileUpdate",
      "roomDetailsUpdated",
      "userKickedByAdmin",
      "seatDenied",
      "videoUrlChanged",
      "pkStarted",
      "pkScoreUpdated",
      "pkEnded",
      "roomExpUpdated",
      "fanLevelUp",
      "pkChallengeRequest",
      "pkBattleStarted",
      "pkScoreUpdate",
      "pkPunishmentAssigned",
      "pkBattleEnded",
      "pkChallengeDeclined",
      "intimacyEventStarted",
      "kickDenied",
      "kickUser",
      "kickedFromRoom",
      "blockUserFromRoom",
      "blockedFromRoom",
      "roomEmoji",
      "reaction",
      "gift",
      "giftRejected",
    ]) {
      liveSocket.off(ev);
    }

    _stayTimer?.cancel();
    _stayTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        _staySeconds++;
      }
    });

    void emitJoinView() {
      try {
        liveSocket.emit("addView", {
          "liveStreamingId": widget.liveRoomId,
          "mongoId": widget.mongoID,
          "userId": userID,
          "uniqueId": userUniqueId,
          "name": userName.isNotEmpty ? userName : "User",
          "profileImage": userProfile.value,
        });
      } catch (_) {}
    }

    _roomSyncTimer?.cancel();
    _roomSyncTimer = Timer.periodic(const Duration(seconds: 18), (_) {
      if (!mounted || _isExitingRoom || _leaveSent) return;
      try {
        final s = _mySocket;
        if (s != null && s.connected) {
          s.emit("syncRoomState", {
            "liveStreamingId": widget.liveRoomId,
            "mongoId": widget.mongoID,
            "userId": userID,
          });
        }
      } catch (_) {}
    });

    liveSocket.off("roomStateSynced");
    liveSocket.on("roomStateSynced", (data) {
      if (!mounted || data is! Map) return;
      final syncMongo = (data["mongoId"] ?? "").toString();
      final syncStream = (data["liveStreamingId"] ?? "").toString();
      if (syncMongo.isNotEmpty && widget.mongoID.isNotEmpty && syncMongo != widget.mongoID && syncStream != widget.liveRoomId) {
        return;
      }
      final vUrl = data["videoUrl"]?.toString() ?? "";
      final ytId = data["youtubeVideoId"]?.toString();
      final syncedMode = data["mode"]?.toString() ?? "";
      setState(() {
        if (data["seats"] is List && (data["seats"] as List).isNotEmpty) {
          seats = List.from(data["seats"]);
        }
        if (data["view"] is List) {
          final active = filterActiveViewers(data["view"]);
          viewData = active;
          liveStreamingController.viewerList.assignAll(active);
          view = active.length;
        }
        if (data["admins"] is List) {
          _roomAdmins = List.from(data["admins"]);
        }
        if (data["micCount"] != null) {
          final parsedMic = int.tryParse(data["micCount"].toString()) ?? activeMicCount;
          activeMicCount = parsedMic.clamp(1, RoomLevelRules.maxSeatsCap);
        }
        if (data["roomLevel"] != null) {
          _roomLevel = int.tryParse(data["roomLevel"].toString()) ?? _roomLevel;
        }
        if (syncedMode.isNotEmpty) {
          _roomMode = syncedMode;
          _isVideoRoomMode = syncedMode == "video" || syncedMode == "videoRoom";
        }
        if (data["trackName"] != null && data["trackName"].toString().isNotEmpty) {
          _musicTrackName = data["trackName"].toString();
        }
        if (data["isPlaying"] != null) {
          _isMusicPlaying = data["isPlaying"] == true;
        }
        final syncedClearedAt = AudioLiveScreen.resolveClearedAt(data);
        if (syncedClearedAt.isNotEmpty && syncedClearedAt != _lastChatClearedAt) {
          _lastChatClearedAt = syncedClearedAt;
          _roomComments.clear();
          dummyCommentList.clear();
          _announcement = "";
          _hideWelcomeNotice = true;
        }
        if (data["pkState"] is Map) {
          final pkMap = Map<String, dynamic>.from(data["pkState"] as Map);
          final parsedRemaining = num.tryParse((pkMap["remainingTime"] ?? "").toString())?.toInt();
          if (parsedRemaining != null) {
            pkMap["remainingTime"] = parsedRemaining;
          }
          _currentGiftPkState = pkMap;
          if (pkMap["isActive"] == true && (parsedRemaining == null || parsedRemaining > 0)) {
            _showGiftPkOverlay = true;
          } else if (pkMap["isActive"] == false) {
            _showGiftPkOverlay = false;
          }
        }
      });
      if (_isVideoRoomMode &&
          ((vUrl.isNotEmpty && vUrl != _currentVideoUrl) ||
              (ytId != null && ytId.isNotEmpty && ytId != _currentYoutubeVideoId))) {
        _initVideoPlayer(
          vUrl.isNotEmpty ? vUrl : "https://www.youtube.com/watch?v=$ytId",
          ytId: ytId,
        );
      }
    });

    liveSocket.off("roomAdminRoleUpdated");
    liveSocket.on("roomAdminRoleUpdated", (data) {
      if (!mounted || data is! Map) return;
      final promoted = data["isAdmin"] == true;
      Fluttertoast.showToast(
        msg: promoted ? "You were assigned as Room Admin!" : "Your Room Admin role was removed.",
        backgroundColor: promoted ? Colors.green : Colors.orangeAccent,
      );
      _fetchHostDetailsIfNeeded();
    });

    liveSocket.on("view", (data) {
      final active = filterActiveViewers(data);
      viewData = active;
      liveStreamingController.viewerList.assignAll(active);
      if (mounted) {
        setState(() {
          view = active.length;
        });
      }
    });

    liveSocket.onConnect((data1) {
      emitJoinView();
    });

    liveSocket.on("roomSettingsUpdate", (data) {
      if (mounted && data is Map) {
        setState(() {
          if (data['roomSkin'] != null || data['backgroundSkin'] != null) {
            activeSkin = data['roomSkin'] ?? data['backgroundSkin'];
          }
          if (data['micCount'] != null) {
            final parsedMic = int.tryParse(data['micCount'].toString()) ?? activeMicCount;
            activeMicCount = parsedMic.clamp(1, RoomLevelRules.maxSeatsCap);
          }
          if (data['micPermission'] != null) {
            _micPermission = data['micPermission'].toString();
          }
          if (data['roomEnterPermission'] != null) {
            _roomEnterPermission = data['roomEnterPermission'].toString();
          }
          if (data['familyRoomAccess'] != null) {
            _familyRoomAccess = data['familyRoomAccess'].toString();
          } else if (_isFamilyRoom && data['roomEnterPermission'] != null) {
            _familyRoomAccess = data['roomEnterPermission'].toString();
          }
          if (data['roomLevel'] != null) {
            _roomLevel = int.tryParse(data['roomLevel'].toString()) ?? _roomLevel;
          }
          if (data['mode'] != null && data['mode'].toString().isNotEmpty) {
            _roomMode = data['mode'].toString();
          }
          if (data['announcement'] != null) {
            _announcement = data['announcement'].toString();
          }
          if (data['roomPresentation'] != null) {
            _roomPresentation = data['roomPresentation'].toString();
          }
          if (data['roomFrame'] != null) {
            _roomFrame = data['roomFrame'].toString();
          }
          final rawRoomName = data['roomName']?.toString().trim() ?? "";
          final rawRoomTitle = data['roomTitle']?.toString().trim() ?? "";
          final nextTitle = rawRoomName.isNotEmpty ? rawRoomName : rawRoomTitle;
          if (nextTitle.isNotEmpty) {
            _currentRoomTitle = nextTitle;
            if (widget.liveHostId == userID && nextTitle.toLowerCase() != "hey!come and lets chat") {
              getstorage.write("RoomName", nextTitle);
            }
          }
        });
      }
    });

    liveSocket.on("familyRoomAccessUpdated", (data) {
      if (mounted && data is Map) {
        final nextAccess = (data["familyRoomAccess"] ?? data["roomEnterPermission"] ?? "").toString();
        if (nextAccess.isNotEmpty) {
          setState(() {
            _familyRoomAccess = nextAccess;
            _roomEnterPermission = nextAccess;
          });
          Fluttertoast.showToast(
            msg: nextAccess.toLowerCase() == "family only"
                ? "Room switched to Family Members Only 🔒"
                : "Room opened to Any Users 🌐",
          );
        }
      }
    });

    liveSocket.on("roomAccessDenied", (data) {
      if (mounted && data is Map) {
        _safeExitRoom(toastMsg: (data["message"] ?? "Entry restricted").toString());
      }
    });

    liveSocket.on("roomModeChanged", (data) {
      if (mounted && data is Map) {
        final mode = data['mode']?.toString() ?? "";
        final vUrl = data['videoUrl']?.toString();
        if (mode == "video" || mode == "videoRoom") {
          setState(() {
            _roomMode = "videoRoom";
            _isVideoRoomMode = true;
            if (vUrl != null && vUrl.isNotEmpty) {
              _currentVideoUrl = vUrl;
            }
          });
          _initVideoPlayer(_currentVideoUrl);
        } else if (mode == "music") {
          setState(() {
            _roomMode = "music";
            _isVideoRoomMode = false;
            if (data['trackName'] != null && data['trackName'].toString().isNotEmpty) {
              _musicTrackName = data['trackName'].toString();
            }
            _isMusicPlaying = data['isPlaying'] == true;
          });
          _videoPlayerController?.pause();
        } else if (mode == "audio" || mode == "chat") {
          setState(() {
            _roomMode = "chat";
            _isVideoRoomMode = false;
            _isMusicPlaying = false;
          });
          _videoPlayerController?.pause();
        } else if (mode.isNotEmpty) {
          setState(() {
            _roomMode = mode;
            _isVideoRoomMode = false;
          });
        }
      }
    });

    liveSocket.on("roomMusicState", (data) {
      if (mounted && data is Map) {
        setState(() {
          _roomMode = "music";
          _musicTrackName = (data['trackName'] ?? _musicTrackName).toString();
          _isMusicPlaying = data['isPlaying'] == true;
        });
      }
    });

    liveSocket.on("seatDenied", (data) {
      if (mounted && data is Map) {
        Fluttertoast.showToast(
          msg: (data['message'] ?? "Mic permission restricted").toString(),
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      }
    });

    liveSocket.on("videoUrlChanged", (data) {
      if (mounted && data is Map) {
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

    liveSocket.on("pkStarted", (data) {
      if (mounted && data is Map) {
        setState(() {
          _currentGiftPkState = Map<String, dynamic>.from(data);
          _showGiftPkOverlay = true;
        });
      }
    });

    liveSocket.on("pkScoreUpdated", (data) {
      if (mounted && data is Map) {
        setState(() {
          _currentGiftPkState = Map<String, dynamic>.from(data);
        });
      }
    });

    liveSocket.on("pkEnded", (data) {
      if (mounted) {
        setState(() {
          if (data is Map && data["pkState"] is Map) {
            _currentGiftPkState = Map<String, dynamic>.from(data["pkState"] as Map);
          }
        });
      }
    });

    liveSocket.on("roomExpUpdated", (data) {
      if (mounted && data is Map) {
        setState(() {
          _roomExp = data["roomExp"] ?? _roomExp;
          _roomTargetExp = data["roomTargetExp"] ?? _roomTargetExp;
          _roomLevel = data["roomLevel"] ?? _roomLevel;
        });
      }
    });

    liveSocket.on("fanLevelUp", (data) {
      if (mounted && data is Map) {
        _fanLevelUpDismissTimer?.cancel();
        setState(() {
          _activeFanLevelUp = Map<String, dynamic>.from(data);
        });
        _fanLevelUpDismissTimer = Timer(const Duration(seconds: 4), () {
          if (mounted) setState(() => _activeFanLevelUp = null);
        });
      }
    });

    liveSocket.on("hostOfflineStatus", (data) {
      if (mounted && widget.liveHostId != userID) {
        setState(() {
          _isHostOffline = data is Map && data["isHostOffline"] == true;
        });
        Fluttertoast.showToast(msg: "The host is offline. The room remains active under Admin supervision.");
      }
    });

    liveSocket.on("roomDetailsUpdated", (data) {
      if (mounted && data is Map) {
        setState(() {
          final rt = data["roomTitle"]?.toString().trim() ?? "";
          if (rt.isNotEmpty) {
            _currentRoomTitle = rt;
            if (widget.liveHostId == userID && rt.toLowerCase() != "hey!come and lets chat") {
              getstorage.write("RoomName", rt);
            }
          }
          if (data["roomSkin"] != null) activeSkin = data["roomSkin"].toString();
        });
      }
    });

    liveSocket.on("roomProfileUpdate", (data) {
      if (mounted && data is Map) {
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

    liveSocket.on("userKickedByAdmin", (data) {
      if (mounted) {
        _safeExitRoom(toastMsg: (data is Map ? (data["message"] ?? "You were removed from this room by the Admin.") : "You were removed from this room by the Admin.").toString());
      }
    });

    liveSocket.on("roomAdminsUpdated", (data) {
      if (mounted && data is Map && data['admins'] is List) {
        setState(() {
          _roomAdmins = List.from(data['admins']);
        });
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
            image: (data["image"] ?? "").toString(),
            user: senderName,
            message: (data["message"] ?? "").toString(),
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

    liveSocket.on("chatCleared", (data) {
      if (mounted) {
        final msgRoom = data is Map ? (data["liveStreamingId"] ?? data["liveRoom"] ?? "").toString() : "";
        if (msgRoom.isNotEmpty && msgRoom != widget.liveRoomId && msgRoom != widget.mongoID) {
          return;
        }
        final clearedAt = AudioLiveScreen.resolveClearedAt(data);
        setState(() {
          if (clearedAt.isNotEmpty) {
            _lastChatClearedAt = clearedAt;
          }
          _roomComments.clear();
          dummyCommentList.clear();
          _announcement = "";
          _hideWelcomeNotice = true;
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
        final targetId = data["userId"].toString();
        if (targetId == userID) {
          try {
            if (!_leaveSent) {
              _leaveSent = true;
              _mySocket?.emit("lessView", {
                "liveStreamingId": widget.liveRoomId,
                "mongoId": widget.mongoID,
                "userId": userID,
              });
            }
            await _usableEngine?.muteLocalAudioStream(true);
            await _usableEngine?.setClientRole(role: ClientRoleType.clientRoleAudience);
          } catch (_) {}
          _safeExitRoom(toastMsg: "You have been kicked from the room by the host.");
        } else {
          Fluttertoast.showToast(msg: "${data["name"] ?? "A user"} was kicked from the room.");
          setState(() {
            for (var seat in seats) {
              if (seat["userId"] != null && seat["userId"].toString() == targetId) {
                seat["userId"] = null;
                seat["name"] = null;
                seat["profileImage"] = null;
                seat["image"] = null;
                seat["isMute"] = false;
                seat["isMuted"] = false;
              }
            }
            viewData = viewData.where((v) {
              final vid = (v is Map ? (v["userId"] ?? v["_id"] ?? "") : "").toString();
              return vid != targetId;
            }).toList();
            liveStreamingController.viewerList.assignAll(viewData);
            view = viewData.length;
          });
        }
      }
    });

    liveSocket.on("kickedFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null && data["userId"].toString() == userID) {
        try {
          if (!_leaveSent) {
            _leaveSent = true;
            _mySocket?.emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
            });
          }
          await _usableEngine?.muteLocalAudioStream(true);
          await _usableEngine?.setClientRole(role: ClientRoleType.clientRoleAudience);
        } catch (_) {}
        _safeExitRoom(toastMsg: "You have been kicked from the room by the host.");
      }
    });

    liveSocket.on("blockUserFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null) {
        final targetId = data["userId"].toString();
        if (targetId == userID) {
          try {
            if (!_leaveSent) {
              _leaveSent = true;
              _mySocket?.emit("lessView", {
                "liveStreamingId": widget.liveRoomId,
                "mongoId": widget.mongoID,
                "userId": userID,
              });
            }
            await _usableEngine?.muteLocalAudioStream(true);
            await _usableEngine?.setClientRole(role: ClientRoleType.clientRoleAudience);
          } catch (_) {}
          _safeExitRoom(toastMsg: "You have been blocked from this room by the host.");
        } else {
          Fluttertoast.showToast(msg: "${data["name"] ?? "A user"} was blocked and removed.");
          setState(() {
            for (var seat in seats) {
              if (seat["userId"] != null && seat["userId"].toString() == targetId) {
                seat["userId"] = null;
                seat["name"] = null;
                seat["profileImage"] = null;
                seat["image"] = null;
                seat["isMute"] = false;
                seat["isMuted"] = false;
              }
            }
            viewData = viewData.where((v) {
              final vid = (v is Map ? (v["userId"] ?? v["_id"] ?? "") : "").toString();
              return vid != targetId;
            }).toList();
            liveStreamingController.viewerList.assignAll(viewData);
            view = viewData.length;
          });
        }
      }
    });

    liveSocket.on("blockedFromRoom", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null && data["userId"].toString() == userID) {
        try {
          if (!_leaveSent) {
            _leaveSent = true;
            _mySocket?.emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
            });
          }
          await _usableEngine?.muteLocalAudioStream(true);
          await _usableEngine?.setClientRole(role: ClientRoleType.clientRoleAudience);
        } catch (_) {}
        _safeExitRoom(toastMsg: "You have been blocked from this room by the host.");
      }
    });

    liveSocket.on("roomEmoji", _handleIncomingEmoji);
    liveSocket.on("reaction", _handleIncomingEmoji);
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
          thisLiveCoin += gCoin;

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

          // Add to chat list consistently (dedup only against very latest duplicate within 1.5s via _addRoomComment)
          final expectedText = "sent $gName x$multiplier to $rName 🎁💎";
          final recentSame = _roomComments.isNotEmpty &&
              _roomComments.first.userID == sId &&
              _roomComments.first.message == expectedText;
          if (!recentSame) {
            _addRoomComment(HostComment(
              image: sImage,
              user: sName,
              message: expectedText,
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
        log("Error in AudioLiveScreen gift handler: $e");
      }
    });

    liveSocket.on("roomEnded", (data) {
      log("Received roomEnded in AudioLiveScreen: $data");
      if (_isPermanentAdminRoom || _isFamilyRoom) return;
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

    liveSocket.on("pkChallengeRequest", (data) {
      if (mounted && data is Map && (_isHostOrRoomAdmin || userID == (data['targetId'] ?? data['challengeeId']))) {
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
          durationSeconds: int.tryParse(data['durationSeconds']?.toString() ?? '180') ?? 180,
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
        _refreshWalletFromServer();
        final winnerId = data is Map ? data['winnerId']?.toString() : null;
        final serverReward = data is Map
            ? (num.tryParse((data['rewardDiamonds'] ?? 0).toString())?.toInt() ?? 0)
            : 0;
        if (winnerId != null && winnerId == userID && serverReward > 0) {
          PkRewardDialog.show(context, diamondCount: serverReward);
        }
      }
    });

    liveSocket.on("pkChallengeDeclined", (data) {
      if (mounted) {
        setState(() => _pkPendingApproval = false);
        Fluttertoast.showToast(msg: "${data['declinedBy'] ?? 'Host'} declined the PK challenge.");
      }
    });

    liveSocket.on("intimacyEventStarted", (data) {
      if (mounted && !_isHostOrRoomAdmin) {
        _startIntimacyEvent(data['gift'], data['duration']);
      }
    });

    liveSocket.off("requestSeat");
    liveSocket.on("requestSeat", (data) {
      log("Seat Request Received (AudioLiveScreen): $data");
      if (_isHostOrRoomAdmin && mounted) {
        final requesterId = data['userId']?.toString() ?? "";
        final requesterName = data['name']?.toString() ?? "A viewer";
        int emptyIndex = (data['seatIndex'] != null && data['seatIndex'] is int && data['seatIndex'] > 0 && seats.length > data['seatIndex'] && seats[data['seatIndex']]['userId'] == null)
            ? data['seatIndex']
            : seats.indexWhere((element) => element['userId'] == null);
        showSeatRequestDialog(
          context: context,
          pendingUsers: _pendingSeatRequestUsers,
          requesterId: requesterId,
          requesterName: requesterName,
          seatLabel: emptyIndex >= 0 ? "Seat ${emptyIndex + 1}" : "the stage",
          onAccept: () {
            int targetIndex = (data['seatIndex'] != null && data['seatIndex'] is int && data['seatIndex'] > 0 && seats.length > data['seatIndex'] && seats[data['seatIndex']]['userId'] == null)
                ? data['seatIndex']
                : seats.indexWhere((element) => element['userId'] == null);
            if (targetIndex != -1) {
              liveSocket.emit("acceptSeat", {
                "liveRoom": widget.liveRoomId,
                "mongoId": widget.mongoID,
                "userId": data['userId'],
                "name": requesterName,
                "profileImage": data['profileImage'],
                "seatIndex": targetIndex,
              });
              liveSocket.emit("joinSeat", {
                "mongoId": widget.mongoID,
                "userId": data['userId'],
                "agoraUID": 0,
                "name": requesterName,
                "profileImage": data['profileImage'] ?? "",
                "seatIndex": targetIndex,
              });
            } else {
              Fluttertoast.showToast(msg: "All seats are full");
            }
          },
          onDecline: () {
            liveSocket.emit("declineSeat", {
              "liveRoom": widget.liveRoomId,
              "userId": data['userId'],
            });
          },
        );
      }
    });

    liveSocket.on("seatUpdate", (data) {
      if (mounted && data is List) {
        setState(() {
          seats = List.from(data);
          if (seats.length > activeMicCount) {
            activeMicCount = seats.length.clamp(1, RoomLevelRules.maxSeatsCap);
          }
          if (seats.isNotEmpty && seats[0] != null) {
            if (currentHostName.isEmpty && seats[0]['name'] != null && seats[0]['name'].toString().isNotEmpty) {
              currentHostName = seats[0]['name'].toString();
            }
            if (currentHostImage.isEmpty && seats[0]['profileImage'] != null && seats[0]['profileImage'].toString().isNotEmpty) {
              currentHostImage = seats[0]['profileImage'].toString();
            }
          }
        });
      }
    });


    liveSocket.off("acceptSeat");
    liveSocket.on("acceptSeat", (data) async {
      log("Seat Request Accepted: $data");
      if (data['userId'] != null && data['userId'].toString() != userID) {
        return;
      }
      try {
        await promoteAgoraToBroadcasterSeat(_usableEngine);
        if (mounted) setState(() => isMicMuted = false);
      } catch (e) {
        log("Agora error on acceptSeat: $e");
      }
      liveSocket.emit("joinSeat", {
        "liveRoom": widget.liveRoomId,
        "liveStreamingId": widget.liveRoomId,
        "mongoId": widget.mongoID,
        "userId": userID,
        "uniqueId": userUniqueId,
        "agoraUID": 0,
        "name": userName.isNotEmpty ? userName : "User",
        "profileImage": userProfile.value,
        "seatIndex": data['seatIndex'],
      });
      Fluttertoast.showToast(msg: "You joined the stage! Mic is live 🎙️");
    });

    liveSocket.off("declineSeat");
    liveSocket.on("declineSeat", (data) {
      if (!mounted) return;
      if (data is Map && data['userId'] != null && data['userId'].toString() != userID) {
        return;
      }
      Fluttertoast.showToast(msg: "Host declined your seat request");
    });

    liveSocket.off("removedFromSeat");
    liveSocket.on("removedFromSeat", (data) async {
      if (!mounted) return;
      if (data is Map && data['userId'] != null && data['userId'].toString() != userID) {
        return;
      }
      try {
        await demoteAgoraToAudienceSeat(_usableEngine);
      } catch (_) {}
      if (mounted) {
        setState(() => isMicMuted = true);
      }
      Fluttertoast.showToast(msg: "You were removed from the seat");
    });

    liveSocket.off("muteUpdate");
    liveSocket.on("muteUpdate", (data) {
      if (!mounted || data == null) return;
      if (data is Map && data['userId'] != null && data['userId'].toString() != userID) {
        return;
      }
      bool mute = data['mute'] == true;
      try {
        _usableEngine?.muteLocalAudioStream(mute);
      } catch (_) {}
      if (mounted) {
        setState(() => isMicMuted = mute);
      }
      Fluttertoast.showToast(msg: mute ? "Host muted you" : "Host unmuted you");
    });

    liveSocket.off("inviteSeat");
    liveSocket.on("inviteSeat", (data) {
      if (!mounted || !AudioLiveScreen.isInviteForCurrentUser(data, userID)) return;
      showSeatRequestDialog(
        context: context,
        pendingUsers: _pendingSeatRequestUsers,
        requesterId: "invite_${data['userId'] ?? ''}",
        requesterName: "Host ${data['name'] ?? ''}",
        seatLabel: "the stage",
        onAccept: () async {
          final int targetSeatIndex =
              AudioLiveScreen.resolveInviteSeatIndex(data, seats, activeMicCount);
          if (targetSeatIndex != -1) {
            try {
              await promoteAgoraToBroadcasterSeat(_usableEngine);
              if (mounted) setState(() => isMicMuted = false);
            } catch (_) {}
            liveSocket.emit("joinSeat", {
              "liveRoom": widget.liveRoomId,
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
              "uniqueId": userUniqueId,
              "agoraUID": 0,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": targetSeatIndex,
            });
          } else {
            Fluttertoast.showToast(msg: "No empty seats available");
          }
        },
        onDecline: () {},
      );
    });

    liveSocket.connect();
    if (liveSocket.connected) {
      emitJoinView();
    }
  }

  Future<void> _fetchHostDetailsIfNeeded() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.mongoID}&viewerId=$userID"),
        headers: _authHeaders(),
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
              if (p['roomPresentation'] != null) {
                _roomPresentation = p['roomPresentation'].toString();
              }
              if (p['name'] != null && p['name'].toString().isNotEmpty) {
                currentHostName = p['name'].toString();
              }
              if (p['profileImage'] != null && p['profileImage'].toString().isNotEmpty) {
                currentHostImage = Constant.resolveImage(p['profileImage'].toString());
              }
              if (p['roomLevel'] != null) {
                _roomLevel = (p['roomLevel'] as num).toInt().clamp(1, 999);
              }
              if (p['roomExp'] != null) {
                _roomExp = (p['roomExp'] as num).toInt();
              }
              if (p['roomTargetExp'] != null) {
                _roomTargetExp = (p['roomTargetExp'] as num).toInt();
              }
              if (p['seats'] is List && (p['seats'] as List).isNotEmpty) {
                seats = List.from(p['seats']);
              }
              if (p['micCount'] != null) {
                final mc = int.tryParse(p['micCount'].toString()) ?? activeMicCount;
                activeMicCount = math.max(mc, seats.length).clamp(1, RoomLevelRules.maxSeatsCap);
              } else if (seats.isNotEmpty) {
                activeMicCount = seats.length.clamp(1, RoomLevelRules.maxSeatsCap);
              } else {
                activeMicCount = activeMicCount.clamp(1, RoomLevelRules.maxSeatsCap);
              }
              if (p['view'] is List) {
                final active = filterActiveViewers(p['view']);
                if (active.isNotEmpty) {
                  viewData = active;
                  view = active.length;
                  liveStreamingController.viewerList.assignAll(active);
                }
              }
              if (p['micPermission'] != null && p['micPermission'].toString().isNotEmpty) {
                _micPermission = p['micPermission'].toString();
              }
              if (p['roomEnterPermission'] != null && p['roomEnterPermission'].toString().isNotEmpty) {
                _roomEnterPermission = p['roomEnterPermission'].toString();
              }
              if (p['mode'] != null && p['mode'].toString().isNotEmpty) {
                _roomMode = p['mode'].toString();
                _isVideoRoomMode = _roomMode == "videoRoom";
              }
              if (p['admins'] is List) {
                _roomAdmins = List.from(p['admins']);
              }
              if (p['roomFrame'] != null) {
                _roomFrame = p['roomFrame'].toString();
              }
              if (p['isFollowing'] == true) {
                _isFollowingRoom = true;
              }
              if (p['isPermanentAdminRoom'] == true) {
                _isPermanentAdminRoom = true;
              }
              if (p['isFamilyRoom'] == true) {
                _isFamilyRoom = true;
              }
              if (p['familyId'] != null && p['familyId'].toString().isNotEmpty) {
                _familyId = p['familyId'].toString();
              }
              if (p['familyRoomAccess'] != null && p['familyRoomAccess'].toString().isNotEmpty) {
                _familyRoomAccess = p['familyRoomAccess'].toString();
              } else if (_isFamilyRoom && p['roomEnterPermission'] != null) {
                _familyRoomAccess = p['roomEnterPermission'].toString();
              }
            });
          }
          if (_isFamilyRoom && _familyId != null && _familyId!.isNotEmpty) {
            _checkMyFamilyMembership(_familyId!);
          }
          if (!_entryCheckRan && mounted) {
            _entryCheckRan = true;
            final allowed = await RoomPermissionHelper.verifyRoomEntry(
              liveStreamingId: widget.mongoID,
              hostId: widget.liveHostId,
              hostName: currentHostName,
            );
            if (!allowed && mounted) {
              _safeExitRoom();
            }
          }
        }
      }
    } catch (e) {
      log("Error fetching room profile on start: $e");
    }
  }

  Future<void> _checkMyFamilyMembership(String familyId) async {
    if (userID.isEmpty || familyId.isEmpty) return;
    if (widget.liveHostId == userID || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin"))) {
      if (mounted && !_isFamilyMember) {
        setState(() => _isFamilyMember = true);
      }
      return;
    }
    try {
      final res = await http
          .get(
            Uri.parse("${Constant.BASE_URL}family/my?userId=$userID"),
            headers: {"key": Constant.SECRET_KEY},
          )
          .timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["family"] is Map) {
          final myFamId = (data["family"]["_id"] ?? "").toString();
          if (myFamId == familyId && mounted) {
            setState(() => _isFamilyMember = true);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _toggleFamilyAccessInRoom(String targetMode) async {
    if (_isTogglingFamilyAccess) return;
    if (!_isFamilyMember && !_isHostOrRoomAdmin) {
      Fluttertoast.showToast(
        msg: "Only family members can toggle this setting.",
        backgroundColor: Colors.deepOrange,
        textColor: Colors.white,
      );
      return;
    }
    setState(() => _isTogglingFamilyAccess = true);
    try {
      final res = await http
          .post(
            Uri.parse("${Constant.BASE_URL}family/toggleRoomAccess"),
            headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
            body: jsonEncode({
              "userId": userID,
              "familyId": _familyId ?? "",
              "liveStreamingId": widget.mongoID,
              "accessMode": targetMode,
            }),
          )
          .timeout(const Duration(seconds: 6));
      final data = jsonDecode(res.body);
      if (data["status"] == true && mounted) {
        setState(() {
          _familyRoomAccess = (data["familyRoomAccess"] ?? targetMode).toString();
          _roomEnterPermission = _familyRoomAccess;
        });
        Fluttertoast.showToast(
          msg: data["message"] ?? "Room access updated",
          backgroundColor: Colors.green,
          textColor: Colors.white,
        );
      } else {
        Fluttertoast.showToast(msg: data["message"] ?? "Unable to update room access");
      }
    } catch (_) {
      Fluttertoast.showToast(msg: "Network error toggling access mode");
    } finally {
      if (mounted) setState(() => _isTogglingFamilyAccess = false);
    }
  }

  Widget _buildFamilyAccessTogglePill() {
    final bool isFamOnly = _familyRoomAccess.trim().toLowerCase() == "family only";
    final bool canToggle = _isFamilyMember || _isHostOrRoomAdmin;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white24, width: 0.8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: canToggle ? () => _toggleFamilyAccessInRoom("Family Only") : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: isFamOnly ? const Color(0xFF7C4DFF) : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                "🔒 Family",
                style: TextStyle(
                  color: isFamOnly ? Colors.white : Colors.white60,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          GestureDetector(
            onTap: canToggle ? () => _toggleFamilyAccessInRoom("Any Users") : null,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: !isFamOnly ? const Color(0xFF00897B) : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(
                "🌐 Any Users",
                style: TextStyle(
                  color: !isFamOnly ? Colors.white : Colors.white60,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _isPermanentAdminRoom = widget.isPermanentAdminRoom;
    _isFamilyRoom = widget.isFamilyRoom;
    _familyId = widget.familyId;
    if (widget.familyRoomAccess != null && widget.familyRoomAccess!.isNotEmpty) {
      _familyRoomAccess = widget.familyRoomAccess!;
    }
    if (widget.liveHostId == userID) {
      _isFamilyMember = true;
    }
    if (_isFamilyRoom && _familyId != null && _familyId!.isNotEmpty) {
      _checkMyFamilyMembership(_familyId!);
    }
    DiagLog.send("AUDIO_LIVE", "initState start channel=${widget.channelName}");
    _roomComments.clear();
    dummyCommentList.clear();
    if (widget.roomTitle != null &&
        widget.roomTitle!.trim().isNotEmpty &&
        widget.roomTitle!.trim().toLowerCase() != (widget.liveHostName ?? "").trim().toLowerCase()) {
      _currentRoomTitle = widget.roomTitle!.trim();
    } else if (widget.liveHostId == userID) {
      final savedName = (getstorage.read("RoomName") ?? "").toString().trim();
      if (savedName.isNotEmpty && savedName.toLowerCase() != userName.trim().toLowerCase()) {
        _currentRoomTitle = savedName;
      }
    }
    if (widget.roomNumber != null && widget.roomNumber!.trim().isNotEmpty) {
      _roomNumber = widget.roomNumber!.trim();
    }
    if (widget.liveHostId == userID) {
      _isHostOffline = false;
      isMicMuted = false;
      currentHostName = userName.isNotEmpty ? userName : (widget.liveHostName ?? "Host");
      currentHostImage = userProfile.value.isNotEmpty ? userProfile.value : (widget.liveHostImage ?? "");
    } else {
      currentHostName = widget.liveHostName ?? "";
      currentHostImage = widget.liveHostImage ?? "";
    }
    if (widget.backgroundSkin != null && widget.backgroundSkin!.isNotEmpty) {
      activeSkin = widget.backgroundSkin!;
    }
    globalRoomManager.openRoom(
      widget,
      roomId: widget.mongoID.isNotEmpty ? widget.mongoID : widget.liveRoomId,
      image: (_currentRoomImage != null && _currentRoomImage!.isNotEmpty) ? _currentRoomImage! : "",
      name: (_currentRoomTitle != null && _currentRoomTitle!.isNotEmpty) ? _currentRoomTitle! : "Party Room",
      onLeave: () {
        try {
          if (_leaveSent) return;
          _leaveSent = true;
          RoomMusicController.to.stopMusic();
          if (widget.liveHostId == userID && !_isPermanentAdminRoom && !_isFamilyRoom) {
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
        } catch (e) {
          log("Error in AudioLiveScreen onLeave: $e");
        }
        if (_hasCreatedEngine) {
          releaseAgoraEngineSafely(_engine);
        }
      },
    );
    _startRoomAfterEntryGate();
  }

  Future<void> _startRoomAfterEntryGate() async {
    final bool isPrivileged = widget.liveHostId == userID ||
        isAppAdmin.value ||
        parseSafeBool(getstorage.read("isAppAdmin"));
    if (isPrivileged) {
      _isEntryAuthorized = true;
      _entryCheckRan = true;
      _fetchHostDetailsIfNeeded();
      initialize();
      connect();
      return;
    }

    final targetId = widget.mongoID.isNotEmpty ? widget.mongoID : widget.liveRoomId;
    final allowed = await RoomPermissionHelper.verifyRoomEntry(
      liveStreamingId: targetId,
      hostId: widget.liveHostId,
      hostName: currentHostName.isNotEmpty ? currentHostName : widget.liveHostName,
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
    initialize();
    connect();
  }

  Future<void> initialize() async {
    // Safety fallback so UI never gets stuck on Initializing Stream indefinitely
    _uiSafetyTimer?.cancel();
    _uiSafetyTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && !_isEngineInitialized && !_isUiReady) {
        log("[AudioLiveScreen] Agora init safety timer triggered");
        setState(() => _isUiReady = true);
      }
    });

    if (appId.isEmpty) {
      appId = getstorage.read("agoraKey") ?? "1157aaab348246c98c316680d6e8ebac";
    }
    
    // Check if we are resuming an active stream that was minimized
    final String targetChannel = widget.channelName.trim();
    if (isAgoraEngineUsable(globalRoomManager.activeEngine) &&
        globalRoomManager.activeChannelName == targetChannel) {
      _engine = globalRoomManager.activeEngine!;
      _hasCreatedEngine = true;
      addAgoraEventHandlers();
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
          _isUiReady = true;
          _hasEngineError = false;
        });
      }
      return;
    }

    // If an old engine was active on another channel, cleanly leave & release it BEFORE creating a new engine
    if (globalRoomManager.activeEngine != null) {
      final oldEngine = globalRoomManager.activeEngine;
      globalRoomManager.activeEngine = null;
      globalRoomManager.activeChannelName = null;
      await releaseAgoraEngineSafely(oldEngine);
      if (!mounted) return;
    }

    try {
      // Request permissions before accessing mic
      DiagLog.send("AUDIO_LIVE", "before Permission.microphone");
      await requestPermissionsSafely([Permission.microphone], timeout: const Duration(seconds: 4));
      if (!mounted) return;
      DiagLog.send("AUDIO_LIVE", "after Permission.microphone appIdLen=${appId.length}");

      if (appId.isNotEmpty) {
        DiagLog.send("AUDIO_LIVE", "before RtcEngine.create");
        final RtcEngine createdEngine = await createAndInitAgoraEngine(appId, channelId: targetChannel);
        if (!mounted) {
          await releaseAgoraEngineSafely(createdEngine);
          return;
        }
        _engine = createdEngine;
        _hasCreatedEngine = true;
        globalRoomManager.activeEngine = _engine;
        globalRoomManager.activeChannelName = targetChannel;
        registerActiveAgoraChannel(_engine, targetChannel);
        DiagLog.send("AUDIO_LIVE", "after RtcEngine.create");
        await _engine.enableAudio();
        await _engine.enableLocalAudio(true);
        await _engine.disableVideo();
        await _engine.enableAudioVolumeIndication(
          interval: 250,
          smooth: 3,
          reportVad: true,
        );
        await _engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await _engine.setClientRole(role: widget.clientRole);
        await enableAgoraSpeakerphone(_engine);
        addAgoraEventHandlers();
        if (!mounted) {
          if (identical(globalRoomManager.activeEngine, _engine)) {
            globalRoomManager.activeEngine = null;
            globalRoomManager.activeChannelName = null;
          }
          await releaseAgoraEngineSafely(_engine);
          return;
        }
        final String safeToken = (widget.token == "null") ? "" : widget.token;
        await _engine.joinChannel(
          token: safeToken,
          channelId: targetChannel,
          uid: 0,
          options: ChannelMediaOptions(
            channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
            clientRoleType: widget.clientRole,
            autoSubscribeAudio: true,
            publishMicrophoneTrack: widget.clientRole == ClientRoleType.clientRoleBroadcaster,
          ),
        );
        if (!mounted) {
          if (identical(globalRoomManager.activeEngine, _engine)) {
            globalRoomManager.activeEngine = null;
            globalRoomManager.activeChannelName = null;
          }
          await releaseAgoraEngineSafely(_engine);
          return;
        }
        await enableAgoraSpeakerphone(_engine);
        DiagLog.send("AUDIO_LIVE", "after joinChannel channel=$targetChannel");

        RoomMusicController.to.attachRoomContext(
          engine: _engine,
          liveRoomId: widget.liveRoomId,
          socket: liveSocket,
        );
      }
    } catch (e) {
      log("Error initializing Agora in AudioLiveScreen: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isEngineInitialized = _hasCreatedEngine;
          _isUiReady = true;
          _hasEngineError = false;
        });
      }
    }
  }

  void addAgoraEventHandlers() {
    final eng = _usableEngine;
    if (eng == null) return;
    eng.registerEventHandler(RtcEngineEventHandler(
      onError: (err, msg) {
        log("Agora Error: $err $msg");
      },
      onJoinChannelSuccess: (connection, elapsed) {
        enableAgoraSpeakerphone(_usableEngine);
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          try {
            _usableEngine?.muteLocalAudioStream(isMicMuted);
          } catch (_) {}
        }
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
            if (!isMicMuted && !muted && userID.isNotEmpty) {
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
            if (widget.liveHostId.isNotEmpty && widget.liveHostId == uidStr) {
              nextUsers.add(widget.liveHostId);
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

  @override
  void dispose() {
    _speakingClearTimer?.cancel();
    _stayTimer?.cancel();
    _intimacyTimer?.cancel();
    _pkTimer?.cancel();
    _fanLevelUpDismissTimer?.cancel();
    _roomSyncTimer?.cancel();
    _uiSafetyTimer?.cancel();
    for (var t in _seatEmojiTimers.values) {
      t.cancel();
    }
    _seatEmojiTimers.clear();
    if (!globalRoomManager.isMinimized.value) {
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
      } catch (_) {}
      if (_hasCreatedEngine) {
        if (identical(globalRoomManager.activeEngine, _engine)) {
          globalRoomManager.activeEngine = null;
          globalRoomManager.activeChannelName = null;
        }
        releaseAgoraEngineSafely(_engine);
      }
      try {
        _mySocket?.clearListeners();
        _mySocket?.disconnect();
        _mySocket?.dispose();
        _mySocket = null;
      } catch (_) {}
      globalRoomManager.closeRoom(callerWidget: widget);
    }
    _roomComments.clear();
    dummyCommentList.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_hasEngineError) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 50),
              const SizedBox(height: 20),
              const Text("Failed to initialize stream",
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(_engineErrorMsg,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14)),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => _safeExitRoom(),
                style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink),
                child: const Text("Go Back"),
              )
            ],
          ),
        ),
      );
    }
    
    if (!_isEntryAuthorized || (!_isEngineInitialized && !_isUiReady)) {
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
    return WillPopScope(
      onWillPop: () async {
        if (_isVideoRoomMode) {
          _switchRoomMode("audio");
          return false;
        }
        showDialog(context: context, builder: (context) => backDialog());
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
        children: [
          // Room Theme / Skin Background
          Positioned.fill(
            child: _isVideoRoomMode
                ? Container(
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
                // Top Header matching Image 2
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: GestureDetector(
                              onTap: () {
                                Get.bottomSheet(
                                  RoomProfileBottomSheet(
                                    hostName: (_currentRoomTitle != null && _currentRoomTitle!.trim().isNotEmpty)
                                        ? _currentRoomTitle!.trim()
                                        : "Party Room",
                                    hostId: widget.liveHostId,
                                    hostImage: _currentRoomImage ?? "",
                                    followerCount: viewData.length,
                                    mongoID: widget.mongoID,
                                    currentMics: activeMicCount,
                                    currentMode: _roomMode,
                                    viewers: viewData,
                                    onModeChanged: (mode) => _switchRoomMode(mode),
                                    onMicPermissionChanged: (perm) {
                                      setState(() => _micPermission = perm);
                                    },
                                    onRoomEnterPermissionChanged: (perm) {
                                      setState(() => _roomEnterPermission = perm);
                                    },
                                    onRoomFrameChanged: (rf) {
                                      setState(() => _roomFrame = rf);
                                    },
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
                                            "seatIndex": seats.length,
                                            "isMuted": false,
                                            "isLocked": false,
                                          });
                                        }
                                      });
                                      try {
                                        http.post(
                                          Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                                          headers: _authHeaders(json: true),
                                          body: jsonEncode({"userId": userID, "micCount": val}),
                                        );
                                      } catch (e) {
                                        log("Failed to update mic count: $e");
                                      }
                                    },
                                    onThemeChanged: (theme) async {
                                      setState(() {
                                        activeSkin = theme;
                                      });
                                      try {
                                        await http.post(
                                          Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                                          headers: _authHeaders(json: true),
                                          body: jsonEncode({"userId": userID, "roomSkin": theme}),
                                        );
                                      } catch (e) {
                                        log("Failed to update theme: $e");
                                      }
                                    },
                                  ),
                                  isScrollControlled: true,
                                );
                              },
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.centerLeft,
                                children: [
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
                                                () {
                                                  if (_currentRoomTitle != null && _currentRoomTitle!.trim().isNotEmpty) {
                                                    return _currentRoomTitle!.trim();
                                                  }
                                                  return "Party Room";
                                                }(),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                  fontStyle: FontStyle.italic,
                                                  fontSize: 11,
                                                  shadows: [Shadow(color: Colors.black54, blurRadius: 4, offset: Offset(1, 1))],
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                "ID:${formatNumericId(widget.liveRoomId.isNotEmpty ? widget.liveRoomId : widget.mongoID, preferredNumeric: _roomNumber)}",
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 11.5,
                                                  shadows: [Shadow(color: Colors.black45, blurRadius: 2, offset: Offset(0.5, 0.5))],
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 4),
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
                                  () {
                                    String rImg = (_currentRoomImage != null && _currentRoomImage!.trim().isNotEmpty)
                                        ? _currentRoomImage!.trim()
                                        : "";
                                    return AvatarFrameWidget(
                                      imageUrl: rImg.isNotEmpty ? Constant.resolveImage(rImg) : null,
                                      size: 32,
                                      frameId: _roomFrame.isNotEmpty ? _roomFrame : null,
                                      placeholder: AppMediaImage("Images/icon_members_3d.jpg", width: 32, height: 32, fit: BoxFit.cover),
                                    );
                                  }(),
                                  if (_seatActiveEmoji[0] != null && _seatActiveEmoji[0]!.isNotEmpty)
                                    Positioned(
                                      left: 0,
                                      top: 0,
                                      child: TweenAnimationBuilder<double>(
                                        key: ValueKey('top_host_${_seatActiveEmoji[0]}'),
                                        duration: const Duration(milliseconds: 350),
                                        curve: Curves.elasticOut,
                                        tween: Tween<double>(begin: 0.1, end: 1.0),
                                        builder: (context, scale, child) {
                                          return Transform.scale(
                                            scale: scale,
                                            child: Container(
                                              width: 38,
                                              height: 38,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Colors.black.withOpacity(0.4),
                                              ),
                                              alignment: Alignment.center,
                                              child: Text(
                                                _seatActiveEmoji[0]!,
                                                style: const TextStyle(fontSize: 24),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(width: 4),

                          // Top Action Icons (Image 3 & Image 5: Members, Share, 3-Dots Menu, Power/Exit)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_isVideoRoomMode)
                                GestureDetector(
                                  onTap: () => _switchRoomMode("audio"),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 1),
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.white38, width: 0.8),
                                    ),
                                    child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 16),
                                  ),
                                ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  Get.bottomSheet(
                                    MemberGroupBottomSheet(
                                      hostName: currentHostName.isNotEmpty ? currentHostName : (widget.liveHostId == userID ? userName : "Host"),
                                      hostImage: currentHostImage.isNotEmpty ? currentHostImage : (widget.liveHostId == userID ? userProfile.value : (widget.liveHostImage ?? userProfile.value)),
                                      members: viewData.length,
                                      roomId: widget.liveRoomId,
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
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  RoomShareBottomSheet.show(
                                    context,
                                    liveStreamingId: widget.liveRoomId,
                                    roomName: _currentRoomTitle ?? (currentHostName.isNotEmpty ? currentHostName : "Live Room"),
                                    hostName: currentHostName.isNotEmpty ? currentHostName : userName,
                                    hostImage: currentHostImage.isNotEmpty ? currentHostImage : userProfile.value,
                                  );
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white38, width: 0.8),
                                  ),
                                  child: const Icon(Icons.reply_outlined, color: Colors.white, size: 17),
                                ),
                              ),
                              _buildPopupMenu(),
                              if ((isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin")) || _isHostOrRoomAdmin) && (widget.liveHostId.toString().trim() != userID.toString().trim() || _isPermanentAdminRoom))
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    Get.bottomSheet(
                                      AdminRoomControlsBottomSheet(
                                        liveStreamingId: widget.liveRoomId,
                                        mongoID: widget.mongoID,
                                        currentRoomTitle: _currentRoomTitle ?? (currentHostName.isNotEmpty ? "$currentHostName's Party" : "Live Room"),
                                        currentSkin: _currentSkin ?? (widget.backgroundSkin ?? "Nature"),
                                        hostId: widget.liveHostId,
                                        seats: seats,
                                        viewers: viewData,
                                        socket: liveSocket,
                                        onTitleUpdated: (newTitle) {
                                          setState(() => _currentRoomTitle = newTitle);
                                        },
                                        onSkinUpdated: (newSkin) {
                                          setState(() => _currentSkin = newSkin);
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
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.amber, width: 1),
                                    ),
                                    child: const Icon(Icons.admin_panel_settings, color: Colors.amber, size: 17),
                                  ),
                                ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () {
                                  globalRoomManager.minimizeRoom();
                                  Get.back();
                                },
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 4),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white38, width: 0.8),
                                  ),
                                  child: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white, size: 17),
                                ),
                              ),
                              GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => showDialog(context: context, builder: (context) => backDialog()),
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

                      // Subrow: Room EXP ★ 150/5,250 & Trophy & Click here to get room task!
                      Row(
                        children: [
                          if (_isPermanentAdminRoom) ...[
                            Container(
                              margin: const EdgeInsets.only(right: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(colors: [Color(0xFFFFB300), Color(0xFFFF6F00)]),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.podcasts_rounded, color: Colors.white, size: 11),
                                  SizedBox(width: 3),
                                  Text(
                                    "24/7 LIVE",
                                    style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_isFamilyRoom) ...[
                            _buildFamilyAccessTogglePill(),
                            const SizedBox(width: 6),
                          ],
                          if (_isVideoRoomMode) ...[
                            // Trophy < 0 >
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.black45,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.amber.withOpacity(0.5)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.emoji_events, color: Colors.amber, size: 12),
                                  const SizedBox(width: 3),
                                  Text(
                                    "$_roomExp >",
                                    style: const TextStyle(color: Colors.amber, fontSize: 9.5, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Text("👑 🥇", style: TextStyle(fontSize: 10)),
                            if (widget.liveHostId.toString().trim() != userID.toString().trim()) ...[
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: () async {
                                  final nextFollow = !_isFollowingRoom;
                                  setState(() => _isFollowingRoom = nextFollow);
                                  try {
                                    await FollowRequestServices().followRequestServices(widget.liveHostId);
                                  } catch (_) {}
                                  Fluttertoast.showToast(
                                    msg: nextFollow ? "Following room!" : "Unfollowed room",
                                    backgroundColor: nextFollow ? Colors.green : Colors.black87,
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _isFollowingRoom
                                          ? [Colors.green.shade600, Colors.teal.shade600]
                                          : [const Color(0xFF7B3AF5), const Color(0xFF9C27B0)],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _isFollowingRoom ? "✓ Following" : "+ Follow room",
                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                          ] else ...[
                            if (widget.liveHostId.toString().trim() != userID.toString().trim()) ...[
                              GestureDetector(
                                onTap: () async {
                                  final nextFollow = !_isFollowingRoom;
                                  setState(() => _isFollowingRoom = nextFollow);
                                  try {
                                    await FollowRequestServices().followRequestServices(widget.liveHostId);
                                  } catch (_) {}
                                  Fluttertoast.showToast(
                                    msg: nextFollow ? "Following room!" : "Unfollowed room",
                                    backgroundColor: nextFollow ? Colors.green : Colors.black87,
                                  );
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(right: 6),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: _isFollowingRoom
                                          ? [Colors.green.shade600, Colors.teal.shade600]
                                          : [const Color(0xFF7B3AF5), const Color(0xFF9C27B0)],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _isFollowingRoom ? "✓ Following" : "+ Follow",
                                    style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                            ],
                            // ★ 150/5,250 Room EXP Badge
                            GestureDetector(
                              onTap: () {
                                RoomTasksDialog.show(
                                  context,
                                  liveStreamingId: widget.liveRoomId,
                                  stayDurationSeconds: _staySeconds,
                                  messagesCount: _chatMessagesCount,
                                  giftCount: _giftCount,
                                  shareCount: _shareCount,
                                  onExpClaimed: (exp) {
                                    setState(() => _roomExp += exp);
                                  },
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1B5E20).withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFF69F0AE), width: 0.8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.star, color: Color(0xFF69F0AE), size: 12),
                                    const SizedBox(width: 3),
                                    Text(
                                      "$_roomExp/$_roomTargetExp",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),

                            // Shield Badge
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFFB300), Color(0xFFFF6D00)],
                                ),
                                boxShadow: [
                                  BoxShadow(color: Colors.amber.withOpacity(0.5), blurRadius: 4),
                                ],
                              ),
                              child: const Icon(Icons.shield, color: Colors.white, size: 10),
                            ),
                            const SizedBox(width: 6),

                            // Click here to get room task! banner (Image 2)
                            Flexible(
                              child: GestureDetector(
                                onTap: () {
                                  RoomTasksDialog.show(
                                    context,
                                    liveStreamingId: widget.liveRoomId,
                                    stayDurationSeconds: _staySeconds,
                                    messagesCount: _chatMessagesCount,
                                    giftCount: _giftCount,
                                    shareCount: _shareCount,
                                    onExpClaimed: (exp) {
                                      setState(() => _roomExp += exp);
                                    },
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFF8F00), Color(0xFFFF6F00)],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: [
                                      BoxShadow(color: Colors.amber.withOpacity(0.4), blurRadius: 6),
                                    ],
                                  ),
                                  child: const Text(
                                    "Click here to get room task!",
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],

                          const Spacer(),

                          // Viewer avatars and count (Image 4 reference)
                          GestureDetector(
                            onTap: () {
                              Get.bottomSheet(
                                Container(
                                  height: 380,
                                  padding: const EdgeInsets.all(16),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF17182B),
                                    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Joined Users (${viewData.isNotEmpty ? viewData.length : 1})",
                                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                      ),
                                      const Divider(color: Colors.white12),
                                      Expanded(
                                        child: viewData.isEmpty
                                            ? const Center(child: Text("Host is active in room", style: TextStyle(color: Colors.white60)))
                                            : ListView.builder(
                                                itemCount: viewData.length,
                                                itemBuilder: (_, idx) {
                                                  final v = viewData[idx];
                                                  final vName = (v is Map ? (v['name'] ?? 'User') : 'User').toString();
                                                  final vImg = (v is Map ? (v['profileImage'] ?? v['image'] ?? '') : '').toString();
                                                  final vId = (v is Map ? (v['userId'] ?? v['_id'] ?? '') : '').toString();
                                                  final vUnique = (v is Map ? (v['uniqueId'] ?? '') : '').toString().trim();
                                                  final shownId = (vUnique.isNotEmpty && vUnique != 'null') ? vUnique : formatNumericId(vId);
                                                  return ListTile(
                                                    onTap: () {
                                                      if (vId.isEmpty) return;
                                                      Get.back();
                                                      Get.bottomSheet(
                                                        ProfileDailog(
                                                          userId: vId,
                                                          isBroadcaster: widget.liveHostId == userID || isAppAdmin.value || parseSafeBool(getstorage.read("isAppAdmin")) || _roomAdmins.any((a) => a.toString() == userID),
                                                          liveRoomId: widget.liveRoomId,
                                                          hostId: widget.liveHostId,
                                                          onKick: () {
                                                            liveSocket.emit("kickUser", {
                                                              "userId": vId,
                                                              "name": vName,
                                                              "liveRoom": widget.liveRoomId,
                                                              "mongoId": widget.mongoID,
                                                            });
                                                          },
                                                          onBlock: () {
                                                            liveSocket.emit("blockUserFromRoom", {
                                                              "userId": vId,
                                                              "hostId": userID,
                                                              "name": vName,
                                                              "liveRoom": widget.liveRoomId,
                                                              "mongoId": widget.mongoID,
                                                            });
                                                          },
                                                        ),
                                                        isScrollControlled: true,
                                                      );
                                                    },
                                                    leading: CircleAvatar(
                                                      backgroundImage: safeNetworkImage(vImg),
                                                      backgroundColor: Colors.purple,
                                                      child: safeNetworkImage(vImg) == null ? const Icon(Icons.person, color: Colors.white) : null,
                                                    ),
                                                    title: Text(vName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                                                    subtitle: Text("ID: $shownId", style: const TextStyle(color: Colors.white54, fontSize: 11)),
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
                                if (viewData.isNotEmpty)
                                  for (int i = 0; i < math.min(3, viewData.length); i++)
                                    Builder(
                                      builder: (context) {
                                        dynamic item = viewData[i];
                                        dynamic rawImg;
                                        if (item is Map) {
                                          rawImg = item['profileImage'] ?? item['image'];
                                        } else if (item != null) {
                                          try {
                                            rawImg = item.profileImage ?? item.image;
                                          } catch (_) {}
                                        }
                                        final imgProvider = safeNetworkImage(rawImg);
                                        return Align(
                                          widthFactor: 0.7,
                                          child: CircleAvatar(
                                            radius: 10,
                                            backgroundImage: imgProvider,
                                            backgroundColor: Colors.purple,
                                            child: imgProvider == null
                                                ? const Icon(Icons.person, color: Colors.white, size: 10)
                                                : null,
                                          ),
                                        );
                                      },
                                    )
                                else
                                  CircleAvatar(
                                    radius: 10,
                                    backgroundImage: safeNetworkImage(currentHostImage.isNotEmpty ? currentHostImage : userProfile.value),
                                    backgroundColor: Colors.purple,
                                    child: safeNetworkImage(currentHostImage.isNotEmpty ? currentHostImage : userProfile.value) == null
                                        ? const Icon(Icons.person, color: Colors.white, size: 10)
                                        : null,
                                  ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.45),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white24, width: 0.7),
                                  ),
                                  child: Text(
                                    "${viewData.isNotEmpty ? viewData.length : 1}",
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (_isVideoRoomMode) ...[
                  _buildCinemaVideoArea(),
                  // Glowing red divider line
                  Container(
                    height: 1.5,
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.transparent, Color(0xFFFF2222), Colors.transparent],
                      ),
                    ),
                  ),
                  // Red Armchair Seats (responsive 5-column grid; zero overflow on narrow screens) + Right Side Overlays
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Stack(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 52),
                          child: LayoutBuilder(
                            builder: (context, seatBox) {
                              final double screenH = MediaQuery.of(context).size.height;
                              final double cellW = ((seatBox.maxWidth - 4) / 5).clamp(36.0, 68.0);
                              final double maxGridH = (screenH * (activeMicCount > 10 ? 0.24 : 0.21)).clamp(125.0, 190.0);
                              return ConstrainedBox(
                                constraints: BoxConstraints(maxHeight: maxGridH),
                                child: SingleChildScrollView(
                                  physics: activeMicCount > 10
                                      ? const AlwaysScrollableScrollPhysics()
                                      : const NeverScrollableScrollPhysics(),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(
                                      ((activeMicCount / 5).ceil()).clamp(2, 6),
                                      (rowIdx) {
                                        int startIdx = rowIdx * 5;
                                        int endIdx = math.min(startIdx + 5, activeMicCount.clamp(10, RoomLevelRules.maxSeatsCap));
                                        return Padding(
                                          padding: const EdgeInsets.only(bottom: 5),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                            children: List.generate(
                                              endIdx - startIdx,
                                              (colIdx) => SizedBox(
                                                width: cellW,
                                                child: Center(child: _buildRedChairSeat(startIdx + colIdx, cellWidth: cellW)),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        _buildVideoRoomRightOverlays(),
                      ],
                    ),
                  ),
                ] else ...[
                  // Normal Audio Room Seats (responsive 5-column layout; supports 10, 15, 20, 25, 30 seats cleanly without overflow)
                  LayoutBuilder(
                    builder: (context, seatBox) {
                      final double screenH = MediaQuery.of(context).size.height;
                      final double availW = (seatBox.maxWidth - 12).clamp(240.0, 600.0);
                      final double cellW = (availW / 5).floorToDouble();
                      final double maxAllowedSize = activeMicCount >= 16 ? 46.0 : (activeMicCount >= 12 ? 50.0 : 54.0);
                      final double dynamicSeatSize = (cellW * 0.72).clamp(32.0, maxAllowedSize);
                      final double maxGridH = (screenH * (activeMicCount > 10 ? 0.34 : 0.28)).clamp(200.0, 310.0);
                      return ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: maxGridH),
                        child: SingleChildScrollView(
                          physics: activeMicCount > 10 ? const AlwaysScrollableScrollPhysics() : const NeverScrollableScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: () {
                                int seatsPerRow = 5;
                                int totalRows = (activeMicCount / seatsPerRow).ceil();
                                if (totalRows < 1) totalRows = 1;
                                return List.generate(totalRows, (rowIndex) {
                                  int startIdx = rowIndex * seatsPerRow;
                                  int endIdx = math.min(startIdx + seatsPerRow, activeMicCount);
                                  return Padding(
                                    padding: EdgeInsets.symmetric(
                                      vertical: activeMicCount >= 16 ? 2.5 : 4.5,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: List.generate(endIdx - startIdx, (colIndex) {
                                        return SizedBox(
                                          width: cellW,
                                          child: RepaintBoundary(
                                            child: _getSeat(
                                              startIdx + colIndex,
                                              customSize: dynamicSeatSize,
                                              maxCellWidth: cellW,
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  );
                                });
                              }(),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                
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
                      isHost: _isHostOrRoomAdmin,
                      onOpenPlaylist: () {
                        if (!_isHostOrRoomAdmin) {
                          Fluttertoast.showToast(msg: "Only Host or Room Admins can control room music!");
                          return;
                        }
                        ctrl.attachRoomContext(
                          engine: _usableEngine,
                          liveRoomId: widget.liveRoomId,
                          socket: liveSocket,
                        );
                        Get.bottomSheet(
                          const RoomMusicBottomSheet(),
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                        );
                      },
                      onTogglePlay: _isHostOrRoomAdmin ? () => ctrl.togglePlayPause() : null,
                      onExitMusicMode: _isHostOrRoomAdmin ? () => _switchRoomMode("chat") : null,
                    );
                  }),

                const SizedBox(height: 4),

                // Pinned Room Announcement (Image 2)
                if (_announcement != null && _announcement!.trim().isNotEmpty)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                            if (_isHostOrRoomAdmin)
                              GestureDetector(
                                onTap: () {
                                  Get.to(() => RoomAnnouncementScreen(
                                        liveStreamingId: widget.mongoID,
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
                        const SizedBox(height: 3),
                        Text(
                          _announcement!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (_roomPresentation.trim().isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            _roomPresentation,
                            style: const TextStyle(
                              color: Colors.amberAccent,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                // Purple Follow Room Banner (Viewers only - never shown to host)
                if (_isVideoRoomMode && widget.liveHostId.toString().trim() != userID.toString().trim() && !_isFollowingRoom)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6A1B9A), Color(0xFF8E24AA)],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withOpacity(0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            "Follow the room to receive party news!",
                            style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        GestureDetector(
                          onTap: () async {
                            setState(() => _isFollowingRoom = true);
                            try {
                              await FollowRequestServices().followRequestServices(widget.liveHostId);
                            } catch (_) {}
                            Fluttertoast.showToast(msg: "Following room!", backgroundColor: Colors.green);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              "Follow",
                              style: TextStyle(color: Color(0xFF6A1B9A), fontSize: 10, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Chat / Comment Section (Rendered with ample vertical space in BOTH modes)
                Expanded(
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: commentSection(),
                    ),
                  ),
                ),

                // Floating Welcome Message (hidden when Clear Chat is used)
                if (!_hideWelcomeNotice)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.teal.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text(
                      "Welcome to Chat All U Can! Please respect each other and chat in a decent manner.",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500),
                      textAlign: TextAlign.center,
                    ),
                  ),

                // Bottom UI
                renderBottomUI(),
              ],
            ),
          ),

          // Right Floating Column — Chest & In-App Chat (Image 1)
          if (!_isVideoRoomMode)
            Positioned(
              right: 12,
              bottom: 140,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Chest / Intimacy Treasure & Room Tasks Reward tracker icon
                  _floatingRightIconCustom(
                    icon: Icons.emoji_events,
                    color: const Color(0xFFCD853F),
                    assetImage: "Images/icon_chest_3d.jpg",
                    label: 'Chest',
                    labelColor: Colors.white,
                    badge: _pkPowerBar > 0 ? '$_pkPowerBar%' : null,
                    badgeColor: Colors.amber,
                    onTap: () {
                      int powerBar = _pkPowerBar > 0 ? _pkPowerBar : ((_roomExp / (_roomTargetExp > 0 ? _roomTargetExp : 5250)) * 100).round().clamp(0, 100);
                      RoomTreasureChestBottomSheet.show(
                        context,
                        liveRoomId: widget.liveRoomId,
                        mongoID: widget.mongoID,
                        roomLevel: _roomLevel,
                        currentPowerBar: powerBar,
                        onRewardClaimed: (added) {
                          setState(() {
                            thisLiveCoin += added;
                          });
                        },
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  // In-App Chat Floating Button (Image 1 & 2)
                  _buildInAppChatFloatingButton(),
                ],
              ),
            ),

          // PK Battle live panel (shown between mics and chat when active)
          if (_pkActive)
            Positioned(
              left: 0,
              right: 0,
              bottom: 230,
              child: _buildPKBattlePanel(),
            ),

          // In-Room Gift PK Overlay (Full View or Minimized Floating View)
          if (_showGiftPkOverlay && _currentGiftPkState != null)
            GiftPkOverlay(
              liveStreamingId: widget.liveRoomId,
              isHost: _isHostOrRoomAdmin,
              initialPkState: _currentGiftPkState,
            ),

          // Dynamic Fan Level Up Banner (Image 4 & 5)
          if (_activeFanLevelUp != null) _buildFanLevelUpBanner(),

          if (isGiftShowing) renderGiftOverlay(),
          if (_activeGiftAnimation != null) _activeGiftAnimation!,
        ],
      ),
    ),
  );
  }

  Widget _buildInAppChatFloatingButton() {
    return Obx(() {
      int displayCount = _messagesController.unreadTotal.value;
      if (displayCount == 0 && _messagesController.chatList.isNotEmpty) {
        displayCount = _messagesController.chatList.length;
      }
      if (displayCount == 0) displayCount = 16;

      return GestureDetector(
        onTap: () {
          RoomInAppChatBottomSheet.show(context);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.chat_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            if (displayCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF3B30),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  child: Center(
                    child: Text(
                      displayCount > 99 ? '99+' : '$displayCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _getSeat(int index, {double? customSize, double? maxCellWidth}) {
    double seatSize = customSize ?? 54.0;
    double seatFontSize = seatSize < 44.0 ? 8.0 : 9.0;
    if (customSize == null) {
      if (activeMicCount >= 16) {
        seatSize = 46.0;
        seatFontSize = 8.5;
      } else if (activeMicCount >= 12) {
        seatSize = 50.0;
        seatFontSize = 8.5;
      }
    }

    if (index == 0) {
      bool hostSeatedElsewhere = false;
      for (int i = 1; i < seats.length; i++) {
        if (seats[i] != null && seats[i]['userId'] != null && seats[i]['userId'].toString() == widget.liveHostId.toString()) {
          hostSeatedElsewhere = true;
          break;
        }
      }
      Map<String, dynamic> hostSeatData;
      if (seats.isNotEmpty && seats[0] != null && seats[0]['userId'] != null && seats[0]['userId'].toString().isNotEmpty) {
        hostSeatData = Map<String, dynamic>.from(seats[0]);
      } else if (!hostSeatedElsewhere && !_isPermanentAdminRoom && !_isFamilyRoom) {
        hostSeatData = {
          "userId": widget.liveHostId,
          "uniqueId": (widget.liveHostId == userID && userUniqueId.isNotEmpty) ? userUniqueId : "",
          "agoraUID": null,
          "name": currentHostName.isNotEmpty ? currentHostName : (widget.liveHostId == userID ? userName : "Host"),
          "profileImage": currentHostImage.isNotEmpty ? currentHostImage : (widget.liveHostId == userID ? userProfile.value : (widget.liveHostImage ?? userProfile.value)),
          "isMuted": false,
          "isLocked": (seats.isNotEmpty && seats[0] != null && seats[0]['isLocked'] == true),
        };
      } else {
        hostSeatData = {
          "userId": null,
          "agoraUID": null,
          "name": null,
          "profileImage": null,
          "isMuted": false,
          "isLocked": (seats.isNotEmpty && seats[0] != null && seats[0]['isLocked'] == true),
        };
      }
      if (widget.liveHostId == userID) {
        _isHostOffline = false;
      }
      if (widget.liveHostId == userID && hostSeatData["userId"] == userID) {
        hostSeatData["isMuted"] = isMicMuted;
      }
      if (_isHostOffline && hostSeatData["userId"] != null && widget.liveHostId != userID) {
        hostSeatData["name"] = "${hostSeatData["name"] ?? "Host"} (Offline)";
        hostSeatData["isMuted"] = true;
      }
      return SeatWidget(
        index: 0,
        seat: hostSeatData,
        seats: seats,
        engine: _usableEngine,
        mongoId: widget.mongoID,
        role: widget.clientRole,
        liveRoomId: widget.liveRoomId,
        hostId: widget.liveHostId,
        micPermission: _micPermission,
        roomAdmins: _roomAdmins,
        onInvite: _showViewerList,
        size: seatSize,
        fontSize: seatFontSize,
        maxCellWidth: maxCellWidth,
        activeEmoji: _seatActiveEmoji[0],
        isSpeaking: _isSeatSpeaking(hostSeatData),
      );
    }
    var seatData = seats.length > index
        ? Map<String, dynamic>.from(seats[index])
        : {
            "userId": null,
            "agoraUID": null,
            "name": null,
            "profileImage": null,
            "isMuted": false,
            "isLocked": false
          };
    if (seatData['userId'] != null && seatData['userId'].toString() == userID) {
      seatData['isMuted'] = isMicMuted;
    }
    return SeatWidget(
      index: index,
      seat: seatData,
      seats: seats,
      engine: _usableEngine,
      mongoId: widget.mongoID,
      role: widget.clientRole,
      liveRoomId: widget.liveRoomId,
      hostId: widget.liveHostId,
      micPermission: _micPermission,
      roomAdmins: _roomAdmins,
      onInvite: _showViewerList,
      size: seatSize,
      fontSize: seatFontSize,
      maxCellWidth: maxCellWidth,
      activeEmoji: _seatActiveEmoji[index],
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
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      icon: const Icon(Icons.more_vert, color: Colors.white, size: 18),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      offset: const Offset(0, 40),
      onSelected: (value) {
        if (value == "Minimize") {
          globalRoomManager.minimizeRoom();
          Get.back();
        } else if (value == "Clean chat") {
          setState(() {
            _roomComments.clear();
            dummyCommentList.clear();
            _announcement = "";
            _hideWelcomeNotice = true;
          });
          try {
            liveSocket.emit("cleanChat", {
              "liveStreamingId": widget.liveRoomId,
              "userId": userID,
            });
          } catch (_) {}
          Fluttertoast.showToast(msg: "Chat board cleared");
        } else if (value == "Room skin") {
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
        _popupItem("Minimize", Icons.picture_in_picture_alt),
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

  
  Widget _topLuxuryButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.25),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.6), width: 1.2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.3), blurRadius: 6),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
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

  Widget _floatingRightIconCustom({
    required IconData icon,
    required Color color,
    String? label,
    Color? labelColor,
    String? badge,
    Color? badgeColor,
    String? assetImage,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (assetImage != null)
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber.withOpacity(0.8), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.5),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: AppMediaImage(assetImage, fit: BoxFit.cover),
                  ),
                )
              else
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
                      color: badgeColor ?? Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(badge,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
          if (label != null) ...[
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    color: labelColor ?? Colors.yellow,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    shadows: const [Shadow(color: Colors.black, blurRadius: 2)])),
          ],
        ],
      ),
    );
  }

  Widget _buildPKBattlePanel() {
    if (_pkInForfeit) {
      // ── Forfeit / Punishment Phase (60-second dare banner) ──
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF2E0854), Color(0xFF1B053A)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFFF9800), width: 1.8),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFF9800).withOpacity(0.45),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.timer, color: Colors.white, size: 13),
                      const SizedBox(width: 4),
                      Text("FORFEIT TIME: ${_forfeitSecondsLeft}s",
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.amber, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text("🏆", style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      Text("Winner: $_pkWinnerName",
                          style: const TextStyle(color: Color(0xFFFFD700), fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text("🎭", style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      const Text("PUNISHMENT DARE:",
                          style: TextStyle(color: Color(0xFFFFB300), fontSize: 10, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      if (userID == _pkWinnerId)
                        GestureDetector(
                          onTap: _showPunishmentDarePicker,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF416C),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text("Change Dare",
                                style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _pkPunishmentDare.isNotEmpty
                        ? _pkPunishmentDare
                        : (userID == _pkWinnerId ? "Tap 'Choose Dare' to assign a dare to loser!" : "Winner is choosing a forfeit dare..."),
                    style: TextStyle(
                      color: _pkPunishmentDare.isNotEmpty ? Colors.white : Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      fontStyle: _pkPunishmentDare.isNotEmpty ? FontStyle.normal : FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // ── Active Battle Phase (Dual progress bar & side-by-side avatars) ──
    final total = _pkScore1 + _pkScore2;
    final int mins = _pkSecondsLeft ~/ 60;
    final int secs = _pkSecondsLeft % 60;
    final String timerStr = "${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";

    return GestureDetector(
      onTap: () {
        PkRewardDialog.show(context, diamondCount: 4);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF1B142B).withOpacity(0.94),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF9C27B0), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF6A1B9A).withOpacity(0.55),
              blurRadius: 16,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF7B1FA2), Color(0xFF512DA8)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.calculate_outlined, color: Colors.white, size: 12),
                      SizedBox(width: 4),
                      Text("PK LIVE DUEL", style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text("⏱ $timerStr", style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Avatars facing each other: Orange Flaming Ring vs Cyan Glowing Ring with VS in center
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Challenger 1 (Left) with flaming orange border
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFFF6D00), width: 2.5),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFFFF6D00).withOpacity(0.6), blurRadius: 10, spreadRadius: 1),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundImage: safeNetworkImage(_pkChallenger1Image),
                        backgroundColor: Colors.purple,
                        child: safeNetworkImage(_pkChallenger1Image) == null ? const Icon(Icons.person, color: Colors.white) : null,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      left: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("+20%", style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),

                // Center glowing VS
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD54F), Color(0xFFFF6F00)]),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 8),
                    ],
                  ),
                  child: const Text(
                    "VS",
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 13, fontStyle: FontStyle.italic),
                  ),
                ),

                // Challenger 2 (Right) with cyan glowing border
                Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF00E5FF), width: 2.5),
                        boxShadow: [
                          BoxShadow(color: const Color(0xFF00E5FF).withOpacity(0.6), blurRadius: 10, spreadRadius: 1),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 22,
                        backgroundImage: safeNetworkImage(_pkChallenger2Image),
                        backgroundColor: Colors.blueAccent,
                        child: safeNetworkImage(_pkChallenger2Image) == null ? const Icon(Icons.person, color: Colors.white) : null,
                      ),
                    ),
                    Positioned(
                      top: -6,
                      right: -6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD600),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text("+20%", style: TextStyle(color: Colors.black, fontSize: 8, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Progress Bar with dynamic shifting scores
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 14,
                color: Colors.black38,
                child: Row(
                  children: [
                    Expanded(
                      flex: total <= 0 ? 1 : math.max(1, _pkScore1),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF3949AB)]),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          "PK ${_pkScore1 >= 1000 ? '${(_pkScore1 / 1000).toStringAsFixed(1)}K' : '$_pkScore1'}",
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Container(width: 2, color: Colors.white),
                    Expanded(
                      flex: total <= 0 ? 1 : math.max(1, _pkScore2),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [Color(0xFF00BCD4), Color(0xFF0097A7)]),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.centerRight,
                        child: Text(
                          "${_pkScore2 >= 1000 ? '${(_pkScore2 / 1000).toStringAsFixed(1)}K' : '$_pkScore2'} PK",
                          style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  Widget _bottomControl(IconData icon, VoidCallback onTap) {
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

  Widget renderBottomUI() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _bottomControl(isSpeakerMuted ? Icons.volume_off : Icons.volume_up, () {
              setState(() {
                isSpeakerMuted = !isSpeakerMuted;
              });
              try {
                _usableEngine?.muteAllRemoteAudioStreams(isSpeakerMuted);
              } catch (_) {}
              Fluttertoast.showToast(msg: isSpeakerMuted ? "Speaker muted" : "Speaker unmuted");
            }),
            _bottomControl(isMicMuted ? Icons.mic_off : Icons.mic, () {
              setState(() {
                isMicMuted = !isMicMuted;
                if (isMicMuted && userID.isNotEmpty) {
                  _speakingUserIds.remove(userID);
                }
              });
              try {
                _usableEngine?.muteLocalAudioStream(isMicMuted);
              } catch (_) {}
              Fluttertoast.showToast(msg: isMicMuted ? "Mic muted" : "Mic unmuted");
            }),
            _bottomControl(Icons.emoji_emotions, () {
              LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
                int mySeat = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == userID);
                if (mySeat == -1 && (widget.liveHostId == userID || widget.clientRole == ClientRoleType.clientRoleBroadcaster)) {
                  mySeat = 0;
                }
                final emojiMsgId = "emoji_${userID}_${DateTime.now().microsecondsSinceEpoch}";
                _triggerSeatEmoji(
                  seatIndex: mySeat,
                  emoji: emoji,
                  senderName: userName,
                  senderImage: userProfile.value,
                  senderId: userID,
                  msgId: emojiMsgId,
                );
                try {
                  liveSocket.emit("reaction", {
                    "liveRoom": widget.liveRoomId,
                    "liveStreamingId": widget.liveRoomId,
                    "emoji": emoji,
                    "userID": userID,
                    "userName": userName,
                    "userImage": userProfile.value,
                    "seatIndex": mySeat,
                    "msgId": emojiMsgId,
                    "clientRendered": true,
                  });
                } catch (_) {}
              });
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
                            if (msgText.isEmpty) return;
                            final nowMs = DateTime.now().millisecondsSinceEpoch;
                            if (msgText == _lastSentCommentText && (nowMs - _lastSentCommentAtMs) < 1200) {
                              return;
                            }
                            _lastSentCommentText = msgText;
                            _lastSentCommentAtMs = nowMs;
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
                              "msgId": "${userID}_$nowMs",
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
            }),

            // 3D Luxury Gift Button (Image 3)
            GestureDetector(
              onTap: () {
                Get.bottomSheet(
                  LuxuryGiftSheet(
                    hostName: currentHostName.isNotEmpty ? currentHostName : (widget.liveHostId == userID ? userName : "Host"),
                    hostImage: currentHostImage.isNotEmpty ? currentHostImage : (widget.liveHostId == userID ? userProfile.value : (widget.liveHostImage ?? userProfile.value)),
                    hostId: widget.liveHostId,
                    seats: seats,
                    viewers: viewData,
                    onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                      _handleSendLuxuryGift(gift, recipientId, recipientName, recipientImage, multiplier);
                    },
                  ),
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                );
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

            _bottomControl(Icons.grid_view_rounded, () {
                Get.bottomSheet(
                  RoomModeBottomSheet(
                    token: widget.token,
                    channelName: widget.channelName,
                    mongoID: widget.mongoID,
                    clientRole: widget.clientRole,
                    liveRoomId: widget.liveRoomId,
                    liveHostId: widget.liveHostId,
                    liveHostName: widget.liveHostName ?? currentHostName,
                    liveHostImage: widget.liveHostImage ?? currentHostImage,
                    adminId: widget.adminId,
                    adminName: widget.adminName,
                    adminImage: widget.adminImage,
                    roomTitle: widget.roomTitle,
                    backgroundSkin: widget.backgroundSkin,
                    currentMode: _roomMode,
                    onStartPK: _showStartPKDialog,
                    onSwitchMode: _switchRoomMode,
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
                                isBroadcaster: _isHostOrRoomAdmin,
                                liveRoomId: widget.liveRoomId,
                                hostId: widget.liveHostId,
                                onKick: () {
                                  liveSocket.emit("kickUser", {
                                    "userId": user['userId'],
                                    "name": user['name'] ?? "User",
                                    "liveRoom": widget.liveRoomId,
                                    "mongoId": widget.mongoID,
                                  });
                                },
                                onBlock: () {
                                  liveSocket.emit("blockUserFromRoom", {
                                    "userId": user['userId'],
                                    "hostId": userID,
                                    "name": user['name'] ?? "User",
                                    "liveRoom": widget.liveRoomId,
                                    "mongoId": widget.mongoID,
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
                                    "liveRoom": widget.liveRoomId,
                                    "liveStreamingId": widget.liveRoomId,
                                    "mongoId": widget.mongoID,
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
                            if (_isHostOrRoomAdmin && user['userId'] != userID && user['userId'] != widget.liveHostId) ...[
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
                                        "mongoId": widget.mongoID,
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
                    backgroundImage: safeNetworkImage(s['profileImage']),
                    backgroundColor: Colors.purple,
                    child: safeNetworkImage(s['profileImage']) == null
                        ? const Icon(Icons.person, color: Colors.white)
                        : null,
                  ),
                  title: Text(s['name'] ?? "User"),
                  onTap: () {
                    final int price = giftItem.coin ?? 0;
                    if (userCoins.value >= price || userDiamond.value >= price) {
                      final bool useDiamond = userDiamond.value >= price && userCoins.value < price;
                      liveSocket.emit("UserGift", {
                        "senderUserId": userID,
                        "receiverUserId": s['userId'],
                        "gift": giftItem.toJson(),
                        "liveStreamingId": widget.liveRoomId,
                        "liveRoom": widget.liveRoomId,
                        "mongoId": widget.mongoID,
                        "coin": price,
                        "count": 1,
                        "isDiamond": useDiamond,
                      });
                      if (useDiamond) {
                        userDiamond.value = (userDiamond.value - price).toInt();
                        getstorage.write("UserDiamond", userDiamond.value);
                      } else {
                        userCoins.value = (userCoins.value - price).toInt();
                        getstorage.write("UserCoins", userCoins.value);
                      }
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
                                  color: Colors.amber, width: 1.2),
                              borderRadius: BorderRadius.circular(100)),
                          alignment: Alignment.center,
                          child: const Text(
                            "+ Recharge 💎",
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 11,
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
                      // Minimize to floating overlay safely without popping root navigator
                      if (Navigator.of(context).canPop()) {
                        Navigator.of(context).pop();
                      }
                      globalRoomManager.minimizeRoom();
                      if (Get.key.currentState?.canPop() == true) {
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
                          child: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white, size: 35),
                        ),
                        const SizedBox(height: 15),
                        const Text("Minimize", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () async {
                      // Exit
                      try {
                        Navigator.of(context, rootNavigator: true).pop(); // close the dialog safely using dialog builder context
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
                        if (!_isPermanentAdminRoom && !_isFamilyRoom && (isHostUser || isAppAdminNotHost)) {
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
                          final mySeatIdx = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == userID);
                          if (mySeatIdx != -1) {
                            _mySocket?.emit("leaveSeat", {
                              "liveRoom": widget.liveRoomId,
                              "liveStreamingId": widget.liveRoomId,
                              "mongoId": widget.mongoID,
                              "userId": userID,
                              "seatIndex": mySeatIdx,
                            });
                          }
                          _mySocket?.emit("lessView", {
                            "liveStreamingId": widget.liveRoomId,
                            "mongoId": widget.mongoID,
                            "userId": userID,
                          });
                        }
                      } catch (e) {
                        log("Error closing live: $e");
                      }
                      _safeExitRoom();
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
              const SizedBox(height: 24),
              const Text(
                "Follow the user, join next time!",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),

              // Users List with Avatar Frames & Follow Buttons (Image 4)
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // Deduplicated list of other in-room users (EXCLUDING self)
                      ...(() {
                        final List<Widget> userWidgets = [];
                        final Set<String> seenUserIds = {};
                        // Always exclude the logged-in user
                        if (userID.isNotEmpty) {
                          seenUserIds.add(userID);
                        }

                        // Host (only if user is NOT the host)
                        final hostId = widget.liveHostId;
                        if (hostId.isNotEmpty && hostId != userID) {
                          seenUserIds.add(hostId);
                          userWidgets.add(_buildExitUserTile(
                            name: (widget.liveHostName != null && widget.liveHostName!.isNotEmpty) ? widget.liveHostName! : "Host",
                            image: widget.liveHostImage,
                            isVip: true,
                            frameId: "frame_royal_gold",
                          ));
                        }

                        // Other seated users
                        for (var s in seats) {
                          if (s is Map && s['userId'] != null && s['userId'].toString().isNotEmpty) {
                            final uid = s['userId'].toString();
                            if (!seenUserIds.contains(uid)) {
                              seenUserIds.add(uid);
                              userWidgets.add(_buildExitUserTile(
                                name: (s['name'] ?? 'User').toString(),
                                image: (s['image'] ?? s['profileImage'])?.toString(),
                                isVip: s['isVIP'] == true,
                                frameId: (s['currentFrame'] ?? s['frame'])?.toString(),
                              ));
                            }
                          }
                        }

                        // Other connected viewers
                        for (var v in viewData) {
                          if (v is Map && v['userId'] != null && v['userId'].toString().isNotEmpty) {
                            final uid = v['userId'].toString();
                            if (!seenUserIds.contains(uid)) {
                              seenUserIds.add(uid);
                              userWidgets.add(_buildExitUserTile(
                                name: (v['name'] ?? 'Viewer').toString(),
                                image: (v['image'] ?? v['profileImage'])?.toString(),
                                isVip: v['isVIP'] == true,
                                frameId: v['currentFrame']?.toString(),
                              ));
                            }
                          }
                        }

                        if (userWidgets.isEmpty) {
                          userWidgets.add(
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                "No other users in this room right now.",
                                style: TextStyle(color: Colors.white54, fontSize: 13),
                              ),
                            ),
                          );
                        }

                        return userWidgets;
                      }()),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // "Follow All" Blue Pill Button (Matching Image 4)
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton(
                  onPressed: () {
                    Fluttertoast.showToast(msg: "✨ Following all room members!");
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2979FF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  ),
                  child: const Text(
                    "Follow All",
                    style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget _buildExitUserTile({
      required String name,
      String? image,
      bool isVip = false,
      String? frameId,
    }) {
      bool isFollowed = false;
      return StatefulBuilder(
        builder: (ctx, setTileState) {
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                AvatarFrameWidget(
                  imageUrl: image != null ? Constant.resolveImage(image) : null,
                  size: 38,
                  frameId: frameId,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      if (isVip)
                        Container(
                          margin: const EdgeInsets.only(right: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.purple,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text("VIP", style: TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold)),
                        ),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 30,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      setTileState(() => isFollowed = !isFollowed);
                      Fluttertoast.showToast(msg: isFollowed ? "Followed $name" : "Unfollowed");
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isFollowed ? Colors.white24 : const Color(0xFF2979FF),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    icon: Icon(isFollowed ? Icons.check : Icons.person_add, color: Colors.white, size: 14),
                    label: Text(
                      isFollowed ? "Following" : "Follow",
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    Widget _buildFanLevelUpBanner() {
      final userName = _activeFanLevelUp?["userName"] ?? "Fan";
      final hostName = _activeFanLevelUp?["hostName"] ?? "Host";
      final newLevel = _activeFanLevelUp?["newLevel"] ?? 4;

      return Positioned(
        left: 15,
        bottom: 230,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF4DB6AC).withOpacity(0.92),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF80CBC4), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "$userName fan Level in the room\n$hostName has been\nupgraded to level $newLevel.",
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF26A69A), Color(0xFF00695C)],
                  ),
                ),
                child: Text(
                  "$newLevel",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget renderGiftOverlay() {
      return TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutBack,
        builder: (context, value, child) {
          return Positioned.fill(
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Semi-transparent sparkle background
                Container(
                  color: Colors.black.withOpacity(0.3 * value),
                ),

                // Sender Banner (Top Left)
                Positioned(
                  top: Get.height * 0.38,
                  left: 20,
                  child: Transform.scale(
                    scale: value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1B2E).withOpacity(0.85),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF7C4DFF), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundImage: userProfile.value.isNotEmpty ? NetworkImage(userProfile.value) : null,
                            child: userProfile.value.isEmpty ? const Icon(Icons.person, size: 16) : null,
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                senderUserName.isNotEmpty ? senderUserName : userName,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              Row(
                                children: [
                                  const Text("Send ", style: TextStyle(color: Color(0xFFFFB300), fontSize: 11)),
                                  Text(currentHostName.isNotEmpty ? currentHostName : "Host", style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Text("x$count", style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.w900, fontSize: 18, fontStyle: FontStyle.italic)),
                        ],
                      ),
                    ),
                  ),
                ),

                // Center Luxury Animated Graphic (Tiara / Crown / Gift)
                Center(
                  child: Transform.scale(
                    scale: value,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        gift.isNotEmpty && gift.startsWith('http')
                            ? CachedNetworkImage(
                                imageUrl: gift,
                                height: 180,
                                width: 180,
                                fit: BoxFit.contain,
                              )
                            : AppMediaImage(
                                "Images/icon_gift_crown.png",
                                height: 180,
                                width: 220,
                                fit: BoxFit.contain,
                                fallback: const Icon(
                                  Icons.diamond,
                                  color: Color(0xFF00E5FF),
                                  size: 140,
                                ),
                              ),
                      ],
                    ),
                  ),
                ),

                // Receiver Got Diamonds Banner (Bottom Left)
                Positioned(
                  bottom: 230,
                  left: 20,
                  child: Transform.scale(
                    scale: value,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F1D36).withOpacity(0.88),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFF8C7BFF).withOpacity(0.6)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.double_arrow, color: Color(0xFFFFB300), size: 14),
                              const SizedBox(width: 4),
                              Text(
                                currentHostName.isNotEmpty ? currentHostName : "Host",
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text("x$count", style: const TextStyle(color: Color(0xFFFFD54F), fontWeight: FontWeight.bold, fontSize: 14)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF7C4DFF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.card_giftcard, color: Colors.white, size: 14),
                              ),
                              const SizedBox(width: 6),
                              const Text(
                                "Receiver got diamonds",
                                style: TextStyle(color: Colors.white70, fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
              backgroundImage: safeNetworkImage(userProfile.value),
              backgroundColor: ThemeColor.white10,
              child: safeNetworkImage(userProfile.value) == null
                  ? const Icon(Icons.person, color: Colors.white, size: 40)
                  : null,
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
  final List<dynamic> seats;
  final RtcEngine? engine;
  final String mongoId;
  final ClientRoleType role;
  final String? liveRoomId;
  final String hostId;
  final String micPermission;
  final List<dynamic> roomAdmins;
  final Function(int?)? onInvite;

  final double size;
  final double fontSize;
  final double? maxCellWidth;
  final String? activeEmoji;
  final bool isSpeaking;

  const SeatWidget({
    super.key,
    required this.index,
    required this.seat,
    required this.seats,
    required this.engine,
    required this.mongoId,
    required this.role,
    this.liveRoomId,
    this.hostId = "",
    this.micPermission = "Everyone",
    this.roomAdmins = const [],
    this.onInvite,
    this.size = 56.0,
    this.fontSize = 9.0,
    this.maxCellWidth,
    this.activeEmoji,
    this.isSpeaking = false,
  });

  @override
  Widget build(BuildContext context) {
    bool isMe = seat['userId'] == userID;
    bool isEmpty = seat['userId'] == null;
    bool isLocked = seat['isLocked'] == true;
    bool isMeHost = role == ClientRoleType.clientRoleBroadcaster ||
                    (hostId.isNotEmpty && hostId == userID) ||
                    roomAdmins.any((a) => a.toString() == userID) ||
                    (seats.isNotEmpty && seats[0] != null && seats[0]['userId'] != null && seats[0]['userId'].toString() == userID) ||
                    isAppAdmin.value ||
                    parseSafeBool(getstorage.read("isAppAdmin"));
    bool isHost = isMeHost;

    return GestureDetector(
      onTap: () async {
        if (isLocked && !isHost) {
          Fluttertoast.showToast(msg: "This seat is locked by admin");
          return;
        }
        if (isEmpty) {
          if (isHost) {
            Get.bottomSheet(
              Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF1F1F2C),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                    ),
                    Text("Seat ${index + 1} Management",
                        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    ListTile(
                      leading: const Icon(Icons.mic, color: Colors.purpleAccent),
                      title: Text("Take Seat ${index + 1}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      onTap: () {
                        Get.back();
                        int currentSeat = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == userID);
                        if (currentSeat != -1 && currentSeat != index) {
                          liveSocket.emit("leaveSeat", {
                            "liveRoom": liveRoomId,
                            "liveStreamingId": liveRoomId,
                            "mongoId": mongoId,
                            "userId": userID,
                            "seatIndex": currentSeat,
                          });
                        }
                        liveSocket.emit("joinSeat", {
                          "liveRoom": liveRoomId,
                          "liveStreamingId": liveRoomId,
                          "mongoId": mongoId,
                          "userId": userID,
                          "uniqueId": userUniqueId,
                          "name": userName,
                          "profileImage": userProfile.value,
                          "seatIndex": index,
                        });
                        try {
                          promoteAgoraToBroadcasterSeat(engine);
                        } catch (_) {}
                        Fluttertoast.showToast(msg: "Moved to Seat ${index + 1}");
                      },
                    ),
                    ListTile(
                      leading: Icon(isLocked ? Icons.lock_open : Icons.lock, color: Colors.orangeAccent),
                      title: Text(isLocked ? "Unlock Seat ${index + 1}" : "Lock Seat ${index + 1}",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      onTap: () {
                        Get.back();
                        liveSocket.emit("lockSeat", {
                          "liveRoom": liveRoomId,
                          "liveStreamingId": mongoId,
                          "mongoId": mongoId,
                          "seatIndex": index,
                          "lock": !isLocked,
                        });
                        Fluttertoast.showToast(msg: isLocked ? "Seat ${index + 1} unlocked" : "Seat ${index + 1} locked");
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.person_add, color: Colors.greenAccent),
                      title: Text("Invite User to Seat ${index + 1}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                      onTap: () {
                        Get.back();
                        onInvite?.call(index);
                      },
                    ),
                  ],
                ),
              ),
            );
          } else {
            final action = await RoomPermissionHelper.checkMicJoinAction(
              liveStreamingId: mongoId,
              hostId: hostId,
              localMicPermission: micPermission,
              admins: roomAdmins,
            );
            if (action == "deny") return;
            if (action == "request") {
              liveSocket.emit("requestSeat", {
                "liveRoom": liveRoomId ?? mongoId,
                "liveStreamingId": liveRoomId ?? mongoId,
                "mongoId": mongoId,
                "liveUserRoom": hostId,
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
            int currentSeat = seats.indexWhere((s) => s != null && s['userId'] != null && s['userId'].toString() == userID);
            if (currentSeat != -1 && currentSeat != index) {
              liveSocket.emit("leaveSeat", {"mongoId": mongoId, "seatIndex": currentSeat});
            }
            liveSocket.emit("joinSeat", {
              "liveRoom": liveRoomId,
              "mongoId": mongoId,
              "userId": userID,
              "uniqueId": userUniqueId,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": index,
            });
            try {
              promoteAgoraToBroadcasterSeat(engine);
            } catch (_) {}
            Fluttertoast.showToast(msg: "Joined Seat ${index + 1}!");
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
              liveSocket.emit("leaveSeat", {
                "liveRoom": liveRoomId,
                "liveStreamingId": liveRoomId,
                "mongoId": mongoId,
                "userId": userID,
                "seatIndex": index,
              });
              demoteAgoraToAudienceSeat(engine);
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
              hostId: hostId,
              onKick: () {
                liveSocket.emit("kickUser", {
                  "userId": seat['userId'],
                  "name": seat['name'] ?? "User",
                  "liveRoom": liveRoomId,
                  "mongoId": mongoId,
                });
              },
              onBlock: () {
                liveSocket.emit("blockUserFromRoom", {
                  "userId": seat['userId'],
                  "hostId": userID,
                  "name": seat['name'] ?? "User",
                  "liveRoom": liveRoomId,
                  "mongoId": mongoId,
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
          SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (!isEmpty)
                  Container(
                    padding: isSpeaking && seat['isMuted'] != true ? const EdgeInsets.all(2) : EdgeInsets.zero,
                    decoration: isSpeaking && seat['isMuted'] != true
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF2979FF), width: 2.5),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2979FF).withOpacity(0.65),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          )
                        : null,
                    child: AvatarFrameWidget(
                      imageUrl: (seat['profileImage'] != null && seat['profileImage'].toString().isNotEmpty)
                          ? Constant.resolveImage(seat['profileImage'].toString())
                          : null,
                      size: size * 0.78,
                      frameScale: 1.38,
                      frameId: (seat['currentFrame'] != null)
                          ? seat['currentFrame']
                          : (seat['frame'] ?? (isMe ? getstorage.read("currentFrame") : null)),
                      vipLevel: seat['vipLevel'] is int ? seat['vipLevel'] : (isMe ? userVipLevel.value : null),
                      placeholder: Container(
                        width: size * 0.78,
                        height: size * 0.78,
                        color: const Color(0xFF151525),
                        child: const Icon(Icons.person, color: ThemeColor.white54, size: 22),
                      ),
                    ),
                  )
                else
                  Container(
                    height: size,
                    width: size,
                    decoration: BoxDecoration(
                      shape: BoxShape.rectangle,
                      borderRadius: BorderRadius.circular(size / 2),
                      color: const Color(0xFF151525),
                      border: Border.all(
                        color: isLocked ? Colors.redAccent : ThemeColor.white24,
                        width: 1.5,
                      ),
                      boxShadow: isLocked
                          ? [
                              BoxShadow(
                                  color: Colors.redAccent.withOpacity(0.2),
                                  blurRadius: 5)
                            ]
                          : null,
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(size / 2),
                      child: isLocked
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              key: const ValueKey('lock'),
                              children: [
                                Icon(Icons.lock_rounded,
                                    color: Colors.redAccent, size: size * 0.45),
                                Text("LOCKED",
                                    style: TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: size * 0.12,
                                        fontWeight: FontWeight.bold)),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              key: const ValueKey('join'),
                              children: [
                                Icon(Icons.mic_none,
                                    color: ThemeColor.pink.withOpacity(0.8),
                                    size: size * 0.42),
                              ],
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
                          color: Colors.white, size: 10),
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
                      child: const Icon(Icons.mic,
                          color: Colors.white, size: 10),
                    ),
                  ),
                if (activeEmoji != null && activeEmoji!.isNotEmpty)
                  Positioned.fill(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('${index}_$activeEmoji'),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.elasticOut,
                      tween: Tween<double>(begin: 0.1, end: 1.0),
                      builder: (context, scale, child) {
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.black.withOpacity(0.45),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              activeEmoji!,
                              style: TextStyle(
                                fontSize: size * 0.72,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          SizedBox(
            height: 30,
            width: (maxCellWidth != null ? maxCellWidth! : (size + 18)).clamp(48.0, 96.0),
            child: !isEmpty
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        seat['name'] ?? "User",
                        style: TextStyle(
                            color: ThemeColor.white,
                            fontSize: (fontSize + 0.5).clamp(9.0, 11.0),
                            height: 1.15,
                            fontWeight: FontWeight.w500),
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
                          style: TextStyle(
                            color: Colors.amberAccent,
                            fontSize: (fontSize + 1.0).clamp(9.5, 11.5),
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: Text(
                      "${index + 1}",
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: (fontSize - 1.0).clamp(7.0, 9.5),
                        height: 1.2,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                    ),
                  ),
          ),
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
    final startLeft = MediaQuery.of(context).size.width / 2 - 25;
    return Positioned(
      bottom: 100,
      left: startLeft,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          child: Text(widget.emoji, style: const TextStyle(fontSize: 45)),
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(_xAnimation.value, _yAnimation.value),
              child: Opacity(
                opacity: _fadeAnimation.value.clamp(0.0, 1.0),
                child: child,
              ),
            );
          },
        ),
      ),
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
