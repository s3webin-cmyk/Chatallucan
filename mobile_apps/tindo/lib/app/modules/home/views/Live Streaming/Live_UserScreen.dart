import 'dart:io';
import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:ui' as ui;
import 'package:permission_handler/permission_handler.dart';
import 'package:chat_all_u_can/app/services/diag_log.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:chat_all_u_can/app/services/remote_asset_service.dart';
import 'package:chat_all_u_can/app/custom/seat_request_dialog.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

import 'package:agora_rtc_engine/agora_rtc_engine.dart' hide Rect;
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/follow_request_services.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/Live_User_controller.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../../data/APP_variables/AppVariable.dart';
import '../../../../data/Model/CenterTab_Model/HostComment_Model.dart';
import '../VerificationTick.dart';
import '../../controllers/LiveStreaming_controller.dart';
import 'package:chat_all_u_can/app/routes/app_pages.dart';
import '../../../My_App/views/UserliveProfileDailog.dart';
import '../../../My_App/views/Userlive_EndScreen.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import '../../../User_Profile/views/Refill_coin.dart';
import 'LuxuryGiftSheet.dart';
import 'ShareRoomBottomSheet.dart';
import 'RoomTasksBottomSheet.dart';
import 'MemberGroupBottomSheet.dart';
import 'PKBattleBottomSheet.dart';
import 'RoomTreasureChestBottomSheet.dart';
import 'IntimacyTreasureBottomSheet.dart';
import 'GiftAnimationOverlay.dart';
import 'LuxuryEmojiSheet.dart';
import 'package:chat_all_u_can/app/data/APP_variables/RoomLevelRules.dart';
import 'RoomProfileBottomSheet.dart';
import 'RoomInAppChatBottomSheet.dart';
import '../../../Messages/controllers/messages_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';
import '../../../../custom/AvatarFrameWidget.dart';
import '../../../../custom/ChatBubbleStyle.dart';

class LiveUserScreen extends StatefulWidget {
  final String channelName;
  final String token;
  final String liveHostId;
  final String liveRoomId;
  final ClientRoleType clientRole;
  final String mongoID;
  final bool isMultiLive;
  final String? backgroundSkin;
  final String? liveHostName;
  final String? liveHostImage; // Added for placeholder
  final String? roomTitle;
  final String? roomNumber;

  const LiveUserScreen(
      {super.key,
      required this.token,
      required this.liveRoomId,
      required this.clientRole,
      required this.channelName,
      required this.liveHostId,
      required this.mongoID,
      required this.isMultiLive,
      this.backgroundSkin,
      this.liveHostName,
      this.liveHostImage,
      this.roomTitle,
      this.roomNumber});

  @override
  State<LiveUserScreen> createState() => _LiveUserScreenState();
}

class _LiveUserScreenState extends State<LiveUserScreen> with SingleTickerProviderStateMixin {
  TabController? tabController1;
  LiveUsercontroller liveUserController = Get.put(LiveUsercontroller());
  LiveStreamingController liveStreamingController = Get.put(LiveStreamingController());
  final MessagesController _messagesController = Get.put(MessagesController());
  BranchIOController branchIOController = Get.put(BranchIOController());
  final ScrollController scrollController = ScrollController();
  String gift = "";
  String senderUserName = "";
  String count = "";
  bool isGiftShowing = false;
  bool isVideoMuted = false;
  bool muted = false;
  Timer? _connectionTimeoutTimer;
  Timer? _fallbackTimer;
  Timer? _uiClockTimer;
  bool _isLiked = false; // New: track like state
  bool _isEngineInitialized = false;
  bool _hasEngineError = false;
  String _engineErrorMsg = "";
  final TextEditingController textEditingController = TextEditingController();
  bool _isFirstFrameReceived = false;
  late RtcEngine _engine;
  bool _hasCreatedEngine = false;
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
    globalRoomManager.closeRoom(callerWidget: widget);
    globalRoomManager.exitRoomToApp(
      context: mounted ? context : null,
      fallbackHome: () => const MyApp(),
    );
  }
  int view = 0;
  final _users = <int>[];
    int localUid = 0;
  int activeMicCount = 4;
  String activeSkin = "Nature";
  String? _customRoomName;
  String? _customRoomImage;
  String? _roomNumber;
  io.Socket? _mySocket;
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

  Future<void> _fetchRoomIdentity() async {
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.mongoID}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["profile"] != null) {
          final p = data["profile"];
          if (mounted) {
            setState(() {
              final rNum = p["roomNumber"]?.toString().trim() ?? "";
              if (rNum.isNotEmpty && rNum != "null") {
                _roomNumber = rNum;
              }
              final pName = p["roomName"]?.toString().trim() ?? "";
              final pTitle = p["roomTitle"]?.toString().trim() ?? "";
              final resolved = pName.isNotEmpty ? pName : pTitle;
              if (resolved.isNotEmpty &&
                  (resolved.toLowerCase() != "hey!come and lets chat" ||
                      _customRoomName == null ||
                      _customRoomName!.trim().isEmpty)) {
                _customRoomName = resolved;
                if (widget.liveHostId == userID &&
                    resolved.toLowerCase() != "hey!come and lets chat") {
                  getstorage.write("RoomName", resolved);
                }
              }
              if (p["roomImage"] != null && p["roomImage"].toString().isNotEmpty) {
                _customRoomImage = Constant.resolveImage(p["roomImage"].toString());
              }
            });
          }
        }
      }
    } catch (_) {}
  }

  String get hostDisplayName {
    if (_customRoomName != null && _customRoomName!.isNotEmpty) {
      return _customRoomName!;
    }
    if (widget.liveHostName != null &&
        widget.liveHostName!.isNotEmpty &&
        !RegExp(r'^[0-9a-fA-F]{16,}$').hasMatch(widget.liveHostName!)) {
      return widget.liveHostName!;
    }
    if (widget.liveHostId == userID) {
      return userName.isNotEmpty ? userName : "Host";
    }
    if (seats.isNotEmpty && seats[0]['name'] != null && seats[0]['name'].toString().isNotEmpty) {
      return seats[0]['name'].toString();
    }
    if (widget.liveHostName != null && widget.liveHostName!.isNotEmpty) {
      return widget.liveHostName!;
    }
    return _cleanHostName(widget.channelName);
  }

  String get hostDisplayImage {
    if (_customRoomImage != null && _customRoomImage!.isNotEmpty) {
      return _customRoomImage!;
    }
    if (widget.liveHostImage != null && widget.liveHostImage!.isNotEmpty) {
      return widget.liveHostImage!;
    }
    if (widget.liveHostId == userID) {
      return userProfile.value;
    }
    if (seats.isNotEmpty && seats[0]['profileImage'] != null && seats[0]['profileImage'].toString().isNotEmpty) {
      return seats[0]['profileImage'].toString();
    }
    return userProfile.value;
  }

  String _cleanHostName(String? name) {
    if (widget.liveHostId == userID) {
      return userName.isNotEmpty ? userName : "Host";
    }
    if (name == null || name.isEmpty) return "Host";
    if (RegExp(r'^[0-9a-fA-F]{16,}$').hasMatch(name)) {
      return (widget.liveHostName != null && widget.liveHostName!.isNotEmpty) ? widget.liveHostName! : "Host";
    }
    return name;
  }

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

  List seats = List.generate(20, (index) => {
    "userId": null, "agoraUID": null, "name": null, "profileImage": null, "isMuted": false, "isVideoMuted": false, "isLocked": false
  });

  // ── Intimacy Treasure ──────────────────────────────────────────────────────
  bool _intimacyActive = false;
  int _intimacySecondsLeft = 0;
  Timer? _intimacyTimer;
  int _pkPowerBar = 0; // 0-100

  // ── PK Battle ──────────────────────────────────────────────────────────────
  bool _pkActive = false;
  bool _pkPendingApproval = false;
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

  List viewData = [];
  double thisLiveCoin = 0;
  int _roomScore = 0;
  Widget? _activeGiftAnimation;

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

    final int diamondEq = gift.diamondEquivalentFor(gift.selectedCurrency, multiplier);
    if (_pkActive) {
      setState(() {
        if (recipientId == _pkChallenger2Id) {
          _pkScore2 += diamondEq;
        } else {
          _pkScore1 += diamondEq;
        }
      });
    }

    if (_intimacyActive) {
      setState(() {
        _pkPowerBar = (_pkPowerBar + (diamondEq ~/ 10)).clamp(0, 100);
      });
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

  void _showPKBattleSheet() {
    final List<Map<String, dynamic>> potentialOpponents = [];
    final Set<String> addedUserIds = {};

    for (int i = 0; i < seats.length; i++) {
      var seat = seats[i];
      if (seat != null && seat['userId'] != null && seat['userId'].toString().isNotEmpty) {
        final uId = seat['userId'].toString();
        if (uId != userID && !addedUserIds.contains(uId)) {
          potentialOpponents.add({
            'userId': uId,
            'name': seat['name'] ?? 'Seat ${i + 1}',
            'profileImage': seat['profileImage'] ?? '',
            'role': 'Stage',
            'liveStreamingId': widget.liveRoomId,
          });
          addedUserIds.add(uId);
        }
      }
    }

    for (var v in viewData) {
      if (v is Map && v['userId'] != null && v['userId'].toString().isNotEmpty) {
        final uId = v['userId'].toString();
        if (uId != userID && !addedUserIds.contains(uId)) {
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
      hostName: _cleanHostName(widget.channelName),
      hostImage: widget.liveHostImage ?? userProfile.value,
      inRoomUsers: potentialOpponents,
      onChallengeSelected: (opponent) {
        setState(() {
          _pkActive = true;
          _pkSecondsLeft = opponent['durationSeconds'] ?? 180;
          _pkScore1 = 0;
          _pkScore2 = 0;
          _pkChallenger1 = userName.isNotEmpty ? userName : "Host";
          _pkChallenger1Image = userProfile.value;
          _pkChallenger2 = opponent['name'] ?? "Challenger";
          _pkChallenger2Image = opponent['profileImage'] ?? "";
        });
        _startPKTimer();
        try {
          liveSocket.emit("pkBattleStart", {
            "roomId": widget.liveRoomId,
            "hostA": userID,
            "hostB": opponent['userId'],
            "duration": opponent['durationSeconds'] ?? 180,
          });
        } catch (_) {}
        Fluttertoast.showToast(msg: "PK Battle Started! 🥊");
      },
    );
  }

  void _startPKBattle() {
    if (widget.liveHostId != userID) {
      Fluttertoast.showToast(msg: "Only the room host can start a PK Battle");
      return;
    }
    setState(() {
      _pkActive = true;
      _pkSecondsLeft = 180;
      _pkScore1 = 0;
      _pkScore2 = 0;
      _pkChallenger1 = userName.isNotEmpty ? userName : "Host";
      _pkChallenger1Image = userProfile.value;
      _pkChallenger2 = "Guest Player";
      _pkChallenger2Image = "";
    });
    _startPKTimer();
    Fluttertoast.showToast(msg: "PK Battle Started! 🥊");
  }

  void _showLuxuryGiftSheet() {
    Get.bottomSheet(
      LuxuryGiftSheet(
        hostName: _cleanHostName(widget.channelName),
        hostImage: widget.liveHostImage ?? userProfile.value,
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
  }

  void connect() {
    var obj = json.encode({
      "liveUserRoom": widget.liveHostId,
      "liveRoom": widget.liveRoomId,
      "mongoId": widget.mongoID,
      "showUserRoom": userID,
    }.map((key, value) => MapEntry(key, value.toString())));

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
    liveSocket = io.io(Constant.BASE_URL, builder.build());
    _mySocket = liveSocket;
    liveSocket.off("view");
    liveSocket.off("comment");
    liveSocket.off("chatCleared");
    liveSocket.off("hostOfflineStatus");
    liveSocket.off("roomEnded");
    liveSocket.onConnect((data1) {
      log("Live Socket Connected");
      try {
        liveSocket.emit("addView", {
          "liveStreamingId": widget.liveRoomId,
          "mongoId": widget.mongoID,
          "userId": userID,
          "name": userName.isNotEmpty ? userName : "User",
          "profileImage": userProfile.value,
        });
      } catch (_) {}
      
      liveSocket.on("view", (data) {
        final active = filterActiveViewers(data);
        viewData = active;
        if (mounted) {
          setState(() {
            log("Total view count host :: ${viewData.length}");
            view = viewData.length;
          });
        }
      });

      liveSocket.on("seatUpdate", (data) {
        if (mounted) {
          setState(() {
            seats = data;
          });
        }
      });

      liveSocket.on("roomProfileUpdate", (data) {
        if (mounted && data is Map) {
          setState(() {
            if (data['roomName'] != null && data['roomName'].toString().isNotEmpty) {
              _customRoomName = data['roomName'].toString();
            } else if (data['roomTitle'] != null && data['roomTitle'].toString().isNotEmpty) {
              _customRoomName = data['roomTitle'].toString();
            }
            if (data['roomImage'] != null && data['roomImage'].toString().isNotEmpty) {
              _customRoomImage = Constant.resolveImage(data['roomImage'].toString());
            }
          });
        }
      });

      liveSocket.on("roomSettingsUpdate", (data) {
        if (mounted) {
          setState(() {
            if (data['roomName'] != null && data['roomName'].toString().isNotEmpty) {
              _customRoomName = data['roomName'].toString();
            } else if (data['roomTitle'] != null && data['roomTitle'].toString().isNotEmpty) {
              _customRoomName = data['roomTitle'].toString();
            }
            if (data['roomImage'] != null && data['roomImage'].toString().isNotEmpty) {
              _customRoomImage = Constant.resolveImage(data['roomImage'].toString());
            }
            if (data['roomSkin'] != null || data['backgroundSkin'] != null) {
              activeSkin = data['roomSkin'] ?? data['backgroundSkin'];
            }
            if (data['micCount'] != null) {
              final parsedMic = int.tryParse(data['micCount'].toString()) ?? activeMicCount;
              activeMicCount = parsedMic.clamp(1, RoomLevelRules.maxSeatsCap);
              while (seats.length < activeMicCount) {
                seats.add({
                  "userId": null,
                  "agoraUID": null,
                  "name": null,
                  "profileImage": null,
                  "isMuted": false,
                  "isVideoMuted": false,
                  "isLocked": false
                });
              }
            }
          });
        }
      });

      liveSocket.on("reaction", (data) {
        if (mounted) {
          _showReaction(data["emoji"]);
        }
      });

      liveSocket.off("acceptSeat");
      liveSocket.on("acceptSeat", (data) async {
        if (data['userId'] == userID) {
           int targetSeat = (data['seatIndex'] != null && data['seatIndex'] is int) ? (data['seatIndex'] as int) : 1;
           try {
             final eng = _usableEngine;
             if (eng != null) {
               await eng.enableAudio();
               await eng.enableVideo();
               await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
               await enableAgoraSpeakerphone(eng);
               await eng.startPreview();
               await eng.muteLocalAudioStream(false);
               await eng.muteLocalVideoStream(false);
             }
             liveSocket.emit("joinSeat", {
               "liveRoom": widget.liveRoomId,
               "liveUserRoom": widget.liveHostId,
               "mongoId": widget.mongoID,
               "userId": userID,
               "agoraUID": localUid,
               "name": userName,
               "profileImage": userProfile.value,
               "seatIndex": targetSeat,
             });
             Fluttertoast.showToast(msg: "Seat request accepted! You are now live on Seat ${targetSeat + 1} 🎙️");
           } catch (e) {
             log("Error accepting seat Agora: $e");
           }
        }
      });

      liveSocket.off("inviteSeat");
      liveSocket.on("inviteSeat", (data) {
        if (data['userId'] == userID && mounted) {
          int invitedIndex = (data['seatIndex'] != null && data['seatIndex'] is int && data['seatIndex'] > 0 && data['seatIndex'] < seats.length && seats[data['seatIndex']]['userId'] == null && seats[data['seatIndex']]['isLocked'] != true)
              ? (data['seatIndex'] as int)
              : seats.indexWhere((element) => element['userId'] == null && element['isLocked'] != true, 1);
          showSeatRequestDialog(
            context: context,
            pendingUsers: _pendingSeatRequestUsers,
            requesterId: "invite_${data['userId'] ?? ''}",
            requesterName: "Host ${data['name'] ?? ''}",
            seatLabel: invitedIndex > 0 ? 'Seat ${invitedIndex + 1}' : 'the stage',
            onAccept: () async {
              if (invitedIndex != -1) {
                final eng = _usableEngine;
                if (eng != null) {
                  try {
                    await eng.enableAudio();
                    await eng.enableVideo();
                    await eng.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
                    await enableAgoraSpeakerphone(eng);
                    await eng.startPreview();
                    await eng.muteLocalAudioStream(false);
                    await eng.muteLocalVideoStream(false);
                  } catch (_) {}
                }
                liveSocket.emit("joinSeat", {
                  "liveRoom": widget.liveRoomId,
                  "liveUserRoom": widget.liveHostId,
                  "mongoId": widget.mongoID,
                  "userId": userID,
                  "agoraUID": localUid,
                  "name": userName,
                  "profileImage": userProfile.value,
                  "seatIndex": invitedIndex,
                });
              } else {
                Fluttertoast.showToast(msg: "No empty seats available");
              }
            },
            onDecline: () {},
          );
        }
      });

      liveSocket.off("requestSeat");
      liveSocket.on("requestSeat", (data) {
        log("Seat Request Received: $data");
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && widget.liveHostId == userID && mounted) {
          final requesterId = data['userId']?.toString() ?? "";
          final requesterName = data['name']?.toString() ?? "A viewer";
          int requestedIndex = (data['seatIndex'] != null && data['seatIndex'] is int && data['seatIndex'] > 0 && data['seatIndex'] < seats.length && seats[data['seatIndex']]['userId'] == null && seats[data['seatIndex']]['isLocked'] != true)
              ? (data['seatIndex'] as int)
              : seats.indexWhere((element) => element['userId'] == null && element['isLocked'] != true, 1);
          showSeatRequestDialog(
            context: context,
            pendingUsers: _pendingSeatRequestUsers,
            requesterId: requesterId,
            requesterName: requesterName,
            seatLabel: requestedIndex > 0 ? 'Seat ${requestedIndex + 1}' : 'the stage',
            onAccept: () {
              int targetIndex = requestedIndex;
              if (targetIndex == -1 ||
                  (targetIndex < seats.length && seats[targetIndex]['userId'] != null)) {
                targetIndex = seats.indexWhere(
                    (element) => element['userId'] == null && element['isLocked'] != true, 1);
              }
              if (targetIndex != -1) {
                liveSocket.emit("acceptSeat", {
                  "userId": data['userId'],
                  "seatIndex": targetIndex,
                  "liveRoom": widget.liveRoomId,
                  "liveUserRoom": widget.liveHostId,
                });
                liveSocket.emit("joinSeat", {
                  "liveRoom": widget.liveRoomId,
                  "liveUserRoom": widget.liveHostId,
                  "mongoId": widget.mongoID,
                  "userId": data['userId'],
                  "agoraUID": data['agoraUID'] ?? 0,
                  "name": requesterName,
                  "profileImage": data['profileImage'] ?? data['image'] ?? "",
                  "seatIndex": targetIndex,
                });
                Fluttertoast.showToast(msg: "Accepted seat request for $requesterName on Seat ${targetIndex + 1}");
              } else {
                Fluttertoast.showToast(msg: "All seats are full");
              }
            },
            onDecline: () {
              liveSocket.emit("declineSeat", {
                "userId": data['userId'],
                "liveRoom": widget.liveRoomId,
              });
            },
          );
        }
      });

      liveSocket.on("declineSeat", (data) {
        if (data['userId'] == userID) {
          Fluttertoast.showToast(msg: "Your seat request was declined");
        }
      });

      liveSocket.off("removedFromSeat");
      liveSocket.on("removedFromSeat", (data) async {
        if (data['userId'] == userID || data['seatIndex'] != null) {
           try {
             await _usableEngine?.setClientRole(role: ClientRoleType.clientRoleAudience);
           } catch (_) {}
           Fluttertoast.showToast(msg: "You were removed from the seat");
        }
      });

      liveSocket.off("muteUpdate");
      liveSocket.on("muteUpdate", (data) {
        bool mute = data['mute'] == true;
        try {
          _usableEngine?.muteLocalAudioStream(mute);
        } catch (_) {}
        Fluttertoast.showToast(msg: mute ? "Host muted you" : "Host unmuted you");
      });

      liveSocket.on("updateSeatVideo", (data) {
        if (mounted) {
          setState(() {
            int index = data['seatIndex'];
            if (index < seats.length) {
              seats[index]['isVideoMuted'] = data['isVideoMuted'];
            }
          });
        }
      });
    });

    liveSocket.on("like", (data) {
      if (mounted) {
        log("Like received: $data");
      }
    });

    liveSocket.on("comment", (data) {
      if (mounted && data is Map) {
        final msgRoom = (data["liveStreamingId"] ?? data["liveRoom"] ?? "").toString();
        if (msgRoom.isNotEmpty && msgRoom != widget.liveRoomId && msgRoom != widget.mongoID) {
          return;
        }
        final senderName = (data["user"] ?? "User").toString().trim();
        if (senderName.isEmpty || senderName.toLowerCase() == "system") return;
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
        setState(() {
          _roomComments.clear();
        });
      }
    });

    liveSocket.on("kickUser", (data) async {
      if (!mounted) return;
      if (data != null && data["userId"] != null) {
        if (data["userId"].toString() == userID) {
          try {
            await _engine.muteLocalAudioStream(true);
            await _engine.muteLocalVideoStream(true);
            await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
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
              if (seat['userId'] != null && seat['userId'].toString() == data["userId"].toString()) {
                seat['userId'] = null;
                seat['name'] = null;
                seat['profileImage'] = null;
                seat['image'] = null;
                seat['isMuted'] = false;
                seat['isMute'] = false;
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
          await _engine.muteLocalAudioStream(true);
          await _engine.muteLocalVideoStream(true);
          await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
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
            await _engine.muteLocalAudioStream(true);
            await _engine.muteLocalVideoStream(true);
            await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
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
              if (seat['userId'] != null && seat['userId'].toString() == data["userId"].toString()) {
                seat['userId'] = null;
                seat['name'] = null;
                seat['profileImage'] = null;
                seat['image'] = null;
                seat['isMuted'] = false;
                seat['isMute'] = false;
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
          await _engine.muteLocalAudioStream(true);
          await _engine.muteLocalVideoStream(true);
          await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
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

    liveSocket.on("gift", (data) {
      if (!mounted) return;
      try {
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

          // If current viewer is the receiver, update diamond balance and notify
          if (rId == userID) {
            userDiamond.value = (userDiamond.value) + gCoin;
            Fluttertoast.showToast(
              msg: "🎁 You received $gName x$multiplier from $sName!",
              backgroundColor: const Color(0xFF6B48FF),
              textColor: Colors.white,
            );
          }

          // Trigger luxury animation overlay for EVERY participant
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

          // Add comment to chat list consistently
          bool alreadyAdded = dummyCommentList.any((c) => 
            c.userID == sId && c.message == "sent $gName x$multiplier to $rName 🎁💎");
          if (!alreadyAdded) {
            dummyCommentList.add(HostComment(
              image: sImage,
              user: sName,
              message: "sent $gName x$multiplier to $rName 🎁💎",
              userID: sId,
              totalViews: 0,
            ));
          }

          // PK Battle Integration
          if (_pkActive) {
            if (rId == _pkChallenger2Id) {
              _pkScore2 += gCoin;
            } else {
              _pkScore1 += gCoin;
            }
          }
        });
      } catch (e) {
        log("Error in LiveUserScreen gift handler: $e");
      }
    });

    liveSocket.on("pkChallengeRequest", (data) {
      if (mounted) {
        Get.defaultDialog(
          title: "PK Challenge!",
          content: Text("${data['challengerName']} has challenged you to a PK!"),
          onConfirm: () {
            liveSocket.emit("pkBattleAccept", {
              "challengerId": data['challengerId'],
              "targetRoom": widget.liveRoomId
            });
            Get.back();
          },
          onCancel: () {
            Get.back();
          }
        );
      }
    });

    liveSocket.on("pkBattleStarted", (data) {
      if (mounted) {
        setState(() {
          _pkActive = true;
          _pkSecondsLeft = 300;
          _pkScore1 = 0;
          _pkScore2 = 0;
        });
        _startPKTimer();
      }
    });

    liveSocket.on("intimacyEventStarted", (data) {
      if (mounted) {
        setState(() {
          _intimacyActive = true;
          _intimacySecondsLeft = (data['durationMinutes'] ?? 3) * 60;
          _pkPowerBar = 0;
        });
        _startIntimacyTimer();
      }
    });

    liveSocket.on("hostOfflineStatus", (data) {
      if (mounted && widget.liveHostId != userID) {
        Fluttertoast.showToast(
          msg: data?["message"] ?? "The host is offline. The room remains active under Admin supervision.",
          backgroundColor: const Color(0xFF6B48FF),
          textColor: Colors.white,
        );
      }
    });

    liveSocket.on("roomEnded", (data) {
      log("Received roomEnded in LiveUserScreen: $data");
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

    liveSocket.connect();

    Future.delayed(const Duration(milliseconds: 300), () {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: SystemUiOverlay.values);
    });
  }

  @override
  void initState() {
    super.initState();
    DiagLog.send("LIVE_USER", "initState start channel=${widget.channelName}");
    if (widget.roomTitle != null && widget.roomTitle!.trim().isNotEmpty) {
      _customRoomName = widget.roomTitle!.trim();
    } else if (widget.liveHostId == userID) {
      final savedName = (getstorage.read("RoomName") ?? "").toString().trim();
      if (savedName.isNotEmpty) _customRoomName = savedName;
    }
    if (widget.roomNumber != null && widget.roomNumber!.trim().isNotEmpty) {
      _roomNumber = widget.roomNumber!.trim();
    }
    if (widget.backgroundSkin != null && widget.backgroundSkin!.isNotEmpty) {
      activeSkin = widget.backgroundSkin!;
    }
    _roomComments.clear();
    dummyCommentList.clear();
    globalRoomManager.openRoom(
      widget,
      image: hostDisplayImage,
      name: hostDisplayName,
      onLeave: () {
        if (_leaveSent) return;
        _leaveSent = true;
        try {
          if (widget.liveHostId == userID) {
            (_mySocket ?? liveSocket).emit("endRoom", {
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
            (_mySocket ?? liveSocket).emit("lessView", {
              "liveStreamingId": widget.liveRoomId,
              "mongoId": widget.mongoID,
              "userId": userID,
            });
          }
          if (_hasCreatedEngine) {
            releaseAgoraEngineSafely(_engine);
          }
          _mySocket?.disconnect();
          _mySocket?.dispose();
          _mySocket = null;
        } catch (_) {}
      },
    );
    initialize();
    connect();
    _fetchRoomIdentity();
    tabController1 = TabController(length: 2, vsync: this, initialIndex: 0);

    _uiClockTimer?.cancel();
    _uiClockTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (mounted) {
        setState(() {});
      }
    });

    _startConnectionTimeout();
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
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        if (!_isEngineInitialized && _hasCreatedEngine) {
          log("[Live_UserScreen] Agora init safety timer triggered");
          setState(() => _isEngineInitialized = true);
        }
        if (!_isFirstFrameReceived) {
          setState(() => _isFirstFrameReceived = true);
        }
      }
    });

    if (appId.isEmpty) {
      appId = getstorage.read("agoraKey") ?? "1157aaab348246c98c316680d6e8ebac";
    }

    // Check if we are resuming an active stream that was minimized
    if (isAgoraEngineUsable(globalRoomManager.activeEngine) &&
        globalRoomManager.activeChannelName == widget.channelName) {
      _engine = globalRoomManager.activeEngine!;
      _hasCreatedEngine = true;
      addAgoraEventHandlers();
      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
        try {
          await _engine.muteLocalVideoStream(false);
          await _engine.startPreview();
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
          _hasEngineError = false;
        });
      }
      return;
    }

    // Clean up any old dangling engine from a previous room
    if (globalRoomManager.activeEngine != null) {
      final oldEngine = globalRoomManager.activeEngine;
      globalRoomManager.activeEngine = null;
      globalRoomManager.activeChannelName = null;
      await releaseAgoraEngineSafely(oldEngine);
    }
    
    try {
      // Request permissions before accessing camera/mic
      DiagLog.send("LIVE_USER", "before Permission cam+mic");
      await requestPermissionsSafely([Permission.camera, Permission.microphone], timeout: const Duration(seconds: 4));
      DiagLog.send("LIVE_USER", "after Permission appIdLen=${appId.length}");
      
      if (appId.isNotEmpty) {
        DiagLog.send("LIVE_USER", "before RtcEngine.create");
        _engine = await createAndInitAgoraEngine(appId, channelId: widget.channelName);
        _hasCreatedEngine = true;
        DiagLog.send("LIVE_USER", "after RtcEngine.create");

        // NATIVE FORCING: Ensures the Agora C++ renderer defaults to black instead of "ash-gray"
        // This is critical for Android 14 devices where the internal buffer can flash gray during init.
        try {
          await _engine.setParameters("{\"che.video.renderer.background_color\":0}");
        } catch (_) {}

        await _engine.enableAudio();
        await _engine.enableVideo();
        await _engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
        await _engine.setClientRole(role: widget.clientRole);
        await enableAgoraSpeakerphone(_engine);

        // Beauty (Broadcaster only — calling on Audience triggers internal Agora errors
        // that can delay the video pipeline startup and cause gray-screen hangs)
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          try {
            await _engine.setBeautyEffectOptions(
              enabled: true,
              options: const BeautyOptions(
                lighteningContrastLevel: LighteningContrastLevel.lighteningContrastNormal,
                lighteningLevel: 0.7,
                smoothnessLevel: 0.5,
                rednessLevel: 0.1,
              ),
            );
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

        // Explicitly start camera preview before joining to reserve hardware
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          log("Explicitly starting camera preview for host...");
          await _engine.startPreview();
        }

        final String safeToken = (widget.token == "null") ? "" : widget.token;
        await _engine.joinChannel(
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
        globalRoomManager.activeEngine = _engine;
        globalRoomManager.activeChannelName = widget.channelName;
        registerActiveAgoraChannel(_engine, widget.channelName);
      }
    } catch (e) {
      log("Agora Join Channel Error: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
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
        log("Agora ERROR: $err $msg");
        if (err == ErrorCodeType.errVdmCameraNotAuthorized ||
            err.toString().contains("1002") ||
            err.toString().contains("1103")) {
          Fluttertoast.showToast(msg: "Media permission/hardware notice: check camera & mic permissions.", backgroundColor: ThemeColor.red);
        }
      },
      onJoinChannelSuccess: (connection, elapsed) {
        final uid = connection.localUid ?? 0;
        log("Join Channel Success: uid=$uid");
        enableAgoraSpeakerphone(_usableEngine);
        if (mounted) setState(() { localUid = uid; });
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          try {
            liveSocket.emit("joinSeat", {
              "liveRoom": widget.liveRoomId,
              "liveUserRoom": widget.liveHostId,
              "mongoId": widget.mongoID,
              "userId": userID,
              "agoraUID": uid,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": 0,
            });
          } catch (e) {
            log("Error emitting host joinSeat: $e");
          }
        }
        _fallbackTimer?.cancel();
        _fallbackTimer = Timer(const Duration(seconds: 3), () {
          if (mounted && !_isFirstFrameReceived) {
            log("[FallbackTimer] First-frame event not received after 3s — forcing overlay clear.");
            setState(() { _isFirstFrameReceived = true; });
          }
        });
      },
      onLeaveChannel: (connection, stats) {
        if (mounted) {
          setState(() {
            _users.clear();
          });
        }
      },
      onUserJoined: (connection, uid, elapsed) {
        log("Agora remote user joined: uid=$uid");
        if (mounted) {
          setState(() {
            if (!_users.contains(uid)) _users.add(uid);
            for (var s in seats) {
              if (s != null && s['userId'] != null && s['userId'].toString() != userID) {
                if (s['agoraUID'] == null || s['agoraUID'] == 0) {
                  s['agoraUID'] = uid;
                  break;
                }
              }
            }
          });
        }
      },
      onUserOffline: (connection, uid, reason) {
        log("Agora remote user offline: uid=$uid");
        if (mounted) {
          setState(() {
            _users.remove(uid);
            for (var s in seats) {
              if (s != null && s['agoraUID'] == uid) {
                s['agoraUID'] = null;
              }
            }
          });
        }
      },
      onFirstRemoteVideoFrame: (connection, uid, width, height, elapsed) {
        log("[Agora] firstRemoteVideoFrame uid=$uid ${width}x$height");
        _fallbackTimer?.cancel();
        if (mounted && !_isFirstFrameReceived) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) setState(() { _isFirstFrameReceived = true; });
          });
        }
      },
      onFirstLocalVideoFrame: (source, width, height, elapsed) {
        log("[Agora] firstLocalVideoFrame ${width}x$height");
        _fallbackTimer?.cancel();
        if (mounted && !_isFirstFrameReceived) {
          Future.delayed(const Duration(milliseconds: 100), () {
            if (mounted) setState(() { _isFirstFrameReceived = true; });
          });
        }
      },
    ));
  }

  @override
  void dispose() {
    _connectionTimeoutTimer?.cancel();
    _fallbackTimer?.cancel();
    _uiClockTimer?.cancel();
    if (!globalRoomManager.isMinimized.value) {
      try {
        if (!_leaveSent) {
          _leaveSent = true;
          (_mySocket ?? liveSocket).emit("lessView", {
            "liveStreamingId": widget.liveRoomId,
            "mongoId": widget.mongoID,
            "userId": userID,
          });
        }
        if (_hasCreatedEngine &&
            (globalRoomManager.activeEngine == null ||
                identical(globalRoomManager.activeEngine, _engine) ||
                identical(globalRoomManager.activeRoom.value, widget))) {
          releaseAgoraEngineSafely(_engine);
        }
        _mySocket?.disconnect();
        _mySocket?.dispose();
        _mySocket = null;
      } catch (_) {}
      globalRoomManager.closeRoom(callerWidget: widget);
    } else if (_hasCreatedEngine) {
      try {
        _usableEngine?.muteLocalVideoStream(true);
      } catch (_) {}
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
              const Icon(Icons.videocam_off, color: Colors.red, size: 50),
              const SizedBox(height: 20),
              const Text("Hardware Error",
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
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(backgroundColor: ThemeColor.pink),
                child: const Text("Go Back"),
              )
            ],
          ),
        ),
      );
    }
    return WillPopScope(
      onWillPop: () async {
        if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
          showDialog(context: context, builder: (context) => BackDialog());
          return false;
        }
        return true;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: viewRows(),
      ),
    );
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
            Text("Initializing Stream...",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.7), fontSize: 16)),
          ],
        ),
      ),
    );
  }

    Widget viewRows() {
    final String resolvedImage = Constant.resolveImage(widget.liveHostImage);
    return Stack(
      children: [
        // Background
        Positioned.fill(
           child: widget.isMultiLive 
              ? Container(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: _getSkinImageProvider(activeSkin),
                      fit: BoxFit.cover,
                    ),
                  ),
                )
              : (widget.clientRole == ClientRoleType.clientRoleBroadcaster
                  ? (!isVideoMuted
                      ? agoraLocalVideoView(engine: _engine)
                      : (resolvedImage.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: resolvedImage,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorWidget: (context, url, error) => Container(color: Colors.black),
                            )
                          : Container(color: Colors.black)))
                  : (_users.isNotEmpty
                      ? agoraRemoteVideoView(
                          engine: _engine,
                          uid: _users.first,
                          channelId: widget.channelName,
                        )
                      : (resolvedImage.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: resolvedImage,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorWidget: (context, url, error) => Container(color: Colors.black),
                            )
                          : Container(color: Colors.black)))),
        ),
        
        // MultiLive Video Grid
        if (widget.isMultiLive)
          _buildVideoGrid(),

        // Black overlay for first frame delay (only solo stream)
        if (!widget.isMultiLive)
          AnimatedOpacity(
            opacity: _isFirstFrameReceived ? 0.0 : 1.0,
            duration: const Duration(milliseconds: 400),
            child: Container(
              color: Colors.black,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: ThemeColor.pink),
                  const SizedBox(height: 20),
                  Text("Waiting for camera...",
                      style: TextStyle(
                          color: Colors.white.withOpacity(0.7), fontSize: 16)),
                ],
              ),
            ),
          ),

        // PK Bar
        if (_pkActive)
           Positioned(top: 90, left: 0, right: 0, child: _buildPKHeader()),
        
        // Intimacy Bar
        if (_intimacyActive)
           Positioned(top: 90, left: 0, right: 0, child: _buildIntimacyHeader()),

        // Floating Video Tile for Caller on Stage (if audience is on stage in solo live)
        if (!widget.isMultiLive && seats.any((s) => s['userId'] != null && s['userId'].toString() == userID))
          Positioned(
            top: 95,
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
                child: agoraLocalVideoView(engine: _engine, useSurfaceView: true),
              ),
            ),
          ),

        // Floating Video Tile for Caller (if host is in solo live and has a remote caller on stage)
        if (!widget.isMultiLive && widget.clientRole == ClientRoleType.clientRoleBroadcaster && _users.isNotEmpty)
          Positioned(
            top: 95,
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
                  useSurfaceView: true,
                ),
              ),
            ),
          ),

        // Foreground controls
        Positioned.fill(
          child: SafeArea(
            child: Column(
              children: [
                _buildLuxuryTopHeader(),
                
                const Spacer(),
                
                // Bottom Interactions - only show side icons on solo live
                if (!widget.isMultiLive) _floatingRightIconCustom(),
                
                Obx(() => commentSection()),
                
                // Bottom input and action row
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white.withOpacity(0.1)),
                          ),
                          child: TextField(
                            controller: textEditingController,
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                            decoration: InputDecoration(
                              hintText: "Say something...",
                              hintStyle: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
                              border: InputBorder.none,
                              prefixIcon: Icon(Icons.chat_bubble_outline, color: Colors.white.withOpacity(0.5), size: 18),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                            ),
                            onSubmitted: (value) {
                              final msgText = value.trim();
                              if (msgText.isNotEmpty) {
                                liveSocket.emit("comment", {
                                  "liveStreamingId": widget.liveRoomId,
                                  "liveRoom": widget.mongoID,
                                  "mongoId": widget.mongoID,
                                  "image": userProfile.value,
                                  "user": userName.isNotEmpty ? userName : "User",
                                  "message": msgText,
                                  "userID": userID,
                                  "level": userLevel.value,
                                  "vipLevel": userVipLevel.value,
                                  "totalViews": userTotalViews.value,
                                  "chatBubble": (getstorage.read("chatBubble") ?? "").toString(),
                                  "msgId": "${userID}_${DateTime.now().microsecondsSinceEpoch}",
                                });
                                textEditingController.clear();
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _circleActionButton(
                        icon: isVideoMuted ? Icons.videocam_off : Icons.videocam,
                        color: isVideoMuted ? Colors.redAccent : const Color(0xFF00E676),
                        onTap: () {
                          setState(() { isVideoMuted = !isVideoMuted; });
                          _engine.muteLocalVideoStream(isVideoMuted);
                          int myIndex = (widget.liveHostId == userID)
                              ? 0
                              : seats.indexWhere((s) => s['userId'] == userID);
                          if (myIndex != -1) {
                            if (myIndex < seats.length) {
                              seats[myIndex]['isVideoMuted'] = isVideoMuted;
                            }
                            liveSocket.emit("updateSeatVideo", {
                              "seatIndex": myIndex,
                              "isVideoMuted": isVideoMuted,
                              "liveRoom": widget.liveRoomId,
                            });
                          }
                        },
                      ),
                      const SizedBox(width: 6),
                      _circleActionButton(
                        icon: muted ? Icons.mic_off : Icons.mic,
                        color: muted ? Colors.redAccent : const Color(0xFF2979FF),
                        onTap: () {
                          setState(() { muted = !muted; });
                          _engine.muteLocalAudioStream(muted);
                          int myIndex = (widget.liveHostId == userID)
                              ? 0
                              : seats.indexWhere((s) => s['userId'] == userID);
                          if (myIndex != -1) {
                            if (myIndex < seats.length) {
                              seats[myIndex]['isMuted'] = muted;
                            }
                            liveSocket.emit("muteSeat", {
                              "seatIndex": myIndex,
                              "mute": muted,
                              "liveRoom": widget.liveRoomId,
                            });
                          }
                        },
                      ),
                      const SizedBox(width: 6),
                      _circleActionButton(
                        icon: Icons.emoji_emotions,
                        color: Colors.amberAccent,
                        onTap: _showEmojiPicker,
                      ),
                      const SizedBox(width: 6),
                      // 3D Luxury Gift button
                      GestureDetector(
                        onTap: _showLuxuryGiftSheet,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.amber, width: 1.5),
                            boxShadow: [
                              BoxShadow(color: Colors.amber.withOpacity(0.6), blurRadius: 8),
                            ],
                          ),
                          child: ClipOval(
                            child: AppMediaImage("Images/icon_gift_emerald_box.jpg", fit: BoxFit.cover),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // MultiLive floating right-side controls (matching Audio Room & Video Room)
        if (widget.isMultiLive)
          Positioned(
            right: 10,
            bottom: 72,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 1. PK Battle Button
                GestureDetector(
                  onTap: () {
                    _showPKBattleSheet();
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [Color(0xFFFF5252), Color(0xFFD50000)],
                          ),
                          border: Border.all(color: Colors.amberAccent, width: 1.5),
                          boxShadow: [
                            BoxShadow(color: Colors.redAccent.withOpacity(0.6), blurRadius: 6),
                          ],
                        ),
                        child: ClipOval(
                          child: AppMediaImage("Images/icon_pk_3d.jpg", fit: BoxFit.cover),
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        "PK Battle",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // 2. Room Treasure Chest Button
                GestureDetector(
                  onTap: () {
                    int powerBar = _pkPowerBar > 0 ? _pkPowerBar : ((_roomScore / 5000) * 100).round().clamp(0, 100);
                    int rLevel = _roomScore >= 5000 ? 10 : (_roomScore >= 3000 ? 8 : (_roomScore >= 1000 ? 5 : 1));
                    RoomTreasureChestBottomSheet.show(
                      context,
                      liveRoomId: widget.liveRoomId,
                      mongoID: widget.mongoID,
                      roomLevel: rLevel,
                      currentPowerBar: powerBar,
                      onRewardClaimed: (diamonds) {
                        setState(() {
                          _roomScore += diamonds;
                        });
                      },
                    );
                  },
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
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
                      const SizedBox(height: 2),
                      const Text(
                        "Treasure",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(color: Colors.black, blurRadius: 3)],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // 3. In-App Chat Floating Button (Image 1 & 2)
                _buildInAppChatFloatingButton(),
              ],
            ),
          ),
        
        // Active Gift Animation Overlay
        if (_activeGiftAnimation != null)
          Positioned.fill(
            child: _activeGiftAnimation!,
          ),

        // Gift Animation Overlay
        if (isGiftShowing)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: Colors.black.withOpacity(0.3),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CachedNetworkImage(
                        imageUrl: Constant.resolveImage(gift),
                        height: 150, width: 150, fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      Text("$senderUserName sent a gift!", style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ..._reactions,
      ],
    );
  }

  Widget _buildVideoGrid() {
    final topPad = MediaQuery.of(context).padding.top + 72.0;
    final maxGridHeight = MediaQuery.of(context).size.height * 0.58;
    return Positioned(
      top: topPad,
      left: 8,
      right: 8,
      height: maxGridHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          final availWidth = constraints.maxWidth;

          // Dynamic columns & rows configuration for 4, 6, 8, 9, 10, 12, 16, 20 seats
          int cols;
          if (activeMicCount <= 4) {
            cols = 2;
          } else if (activeMicCount <= 9) {
            cols = 3;
          } else if (activeMicCount <= 16) {
            cols = 4;
          } else {
            cols = 5;
          }

          int rows = (activeMicCount / cols).ceil();
          if (rows < 1) rows = 1;

          double spacing = activeMicCount > 12 ? 3.0 : (activeMicCount > 6 ? 4.0 : 5.0);
          double totalHSpacing = (cols - 1) * spacing;
          double totalVSpacing = (rows - 1) * spacing;

          double cellWidth = (availWidth - totalHSpacing) / cols;
          double cellHeight = (maxH - totalVSpacing) / (rows > 3 ? 3 : rows);
          if (cellHeight <= 0) cellHeight = cellWidth;

          double calculatedAspectRatio = (cellWidth / cellHeight).clamp(0.65, 1.35);

          return GridView.builder(
            padding: EdgeInsets.zero,
            physics: activeMicCount > 15 ? const BouncingScrollPhysics() : const NeverScrollableScrollPhysics(),
            shrinkWrap: activeMicCount <= 15,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              childAspectRatio: calculatedAspectRatio,
              crossAxisSpacing: spacing,
              mainAxisSpacing: spacing,
            ),
            itemCount: activeMicCount,
            itemBuilder: (context, index) {
              return _buildSeatFrame(index);
            },
          );
        },
      ),
    );
  }

  Widget _buildSeatFrame(int index) {
    bool isDense = activeMicCount >= 8;
    bool isHostSeat = (index == 0);
    var seat = seats.length > index ? seats[index] : {
      "userId": null, "agoraUID": null, "name": null, "profileImage": null, "isMuted": false, "isVideoMuted": false, "isLocked": false
    };
    bool isOccupied = isHostSeat || (seat != null && seat['userId'] != null && seat['userId'].toString().isNotEmpty && seat['userId'].toString() != "null");
    String? imageUrl = isHostSeat ? (widget.liveHostImage ?? hostDisplayImage) : (seat != null ? seat['profileImage']?.toString() : null);

    bool isMe = (isHostSeat && widget.liveHostId == userID) || (seat != null && seat['userId']?.toString() == userID);
    bool seatMuted = isMe ? isVideoMuted : parseSafeBool(seat != null ? seat['isVideoMuted'] : false);
    bool seatMicMuted = isMe ? muted : parseSafeBool(seat != null ? seat['isMuted'] : false);
    bool isLocked = parseSafeBool(seat != null ? seat['isLocked'] : false);
    
    Widget contentWidget;
    if (isOccupied && !seatMuted) {
       if (isMe) {
         contentWidget = _isEngineInitialized
             ? agoraLocalVideoView(engine: _engine, useSurfaceView: true)
             : (imageUrl != null && imageUrl.isNotEmpty
                 ? CachedNetworkImage(
                     imageUrl: Constant.resolveImage(imageUrl),
                     fit: BoxFit.cover,
                     placeholder: (c, u) => Container(color: const Color(0xFF1E1B2E)),
                     errorWidget: (c, u, e) => Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
                   )
                 : Container(color: const Color(0xFF1E1B2E)));
       } else {
         int uidToUse = 0;
         if (seat['agoraUID'] != null) {
           uidToUse = int.tryParse(seat['agoraUID'].toString()) ?? 0;
         }
         if (uidToUse == 0 && _users.isNotEmpty) {
           if (isHostSeat) {
             uidToUse = _users.first;
           } else {
             int guestOffset = index - 1;
             if (guestOffset >= 0 && guestOffset < _users.length) {
               uidToUse = _users[guestOffset];
             } else {
               uidToUse = _users.last;
             }
           }
         }
         if (uidToUse > 0) {
           contentWidget = agoraRemoteVideoView(
             engine: _engine,
             uid: uidToUse,
             channelId: widget.channelName,
             useSurfaceView: true,
           );
         } else if (imageUrl != null && imageUrl.isNotEmpty) {
           contentWidget = CachedNetworkImage(
             imageUrl: Constant.resolveImage(imageUrl), 
             fit: BoxFit.cover,
             placeholder: (c, u) => Container(color: const Color(0xFF1E1B2E)),
             errorWidget: (c, u, e) => Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
           );
         } else {
           contentWidget = Container(color: const Color(0xFF1E1B2E));
         }
       }
    } else if (isOccupied && imageUrl != null && imageUrl.isNotEmpty) {
       contentWidget = CachedNetworkImage(
         imageUrl: Constant.resolveImage(imageUrl), 
         fit: BoxFit.cover,
         placeholder: (c, u) => Container(color: const Color(0xFF1E1B2E)),
         errorWidget: (c, u, e) => Image.asset("Images/Post_Screen/female_user.png", fit: BoxFit.cover),
       );
    } else {
       // Empty Seat - Microphones by default, or Lock icon when host locks it
       contentWidget = Container(
         decoration: BoxDecoration(
           gradient: LinearGradient(
             begin: Alignment.topLeft,
             end: Alignment.bottomRight,
             colors: [
               const Color(0xFF28233C).withOpacity(0.6),
               const Color(0xFF161324).withOpacity(0.85),
             ],
           ),
         ),
         child: Center(
           child: Column(
             mainAxisAlignment: MainAxisAlignment.center,
             children: [
               Container(
                 width: isDense ? 28 : 38,
                 height: isDense ? 28 : 38,
                 decoration: BoxDecoration(
                   shape: BoxShape.circle,
                   color: isLocked ? Colors.red.withOpacity(0.18) : Colors.white.withOpacity(0.08),
                   border: Border.all(
                     color: isLocked ? Colors.redAccent.withOpacity(0.6) : Colors.white.withOpacity(0.18),
                     width: 1.2,
                   ),
                 ),
                 child: Icon(
                   isHostSeat
                       ? Icons.star_rounded
                       : (isLocked ? Icons.lock : Icons.mic_none_rounded),
                   color: isHostSeat
                       ? Colors.amberAccent
                       : (isLocked ? Colors.redAccent : Colors.white70),
                   size: isDense ? 15 : 20,
                 ),
               ),
               SizedBox(height: isDense ? 3 : 6),
               Text(
                 isHostSeat ? "Host" : (isLocked ? "Locked" : "Seat ${index + 1}"),
                 style: TextStyle(
                   color: isLocked ? Colors.redAccent : Colors.white.withOpacity(0.55),
                   fontSize: isDense ? 8.5 : 10,
                   fontWeight: FontWeight.w600,
                 ),
               ),
             ],
           ),
         ),
       );
    }
    
    return GestureDetector(
       onTap: () => _handleSeatTap(index),
       onLongPress: () => _handleSeatLongPress(index),
       child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(isDense ? 12 : 16),
            border: Border.all(
              color: isOccupied 
                  ? (!seatMicMuted ? const Color(0xFF821CED) : Colors.white24) 
                  : (isLocked ? Colors.red.withOpacity(0.4) : Colors.white12), 
              width: isOccupied && !seatMicMuted ? 2.0 : 1,
            ),
            boxShadow: isOccupied && !seatMicMuted ? [
              BoxShadow(
                color: const Color(0xFF821CED).withOpacity(0.4),
                blurRadius: isDense ? 5 : 8,
                spreadRadius: 1,
              )
            ] : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
             children: [
                Positioned.fill(child: contentWidget),
                // Bottom badge if occupied
                if (isOccupied)
                  Positioned(
                     bottom: isDense ? 2 : 4, left: isDense ? 2 : 4, right: isDense ? 2 : 4,
                     child: Container(
                        padding: EdgeInsets.symmetric(horizontal: isDense ? 3 : 5, vertical: isDense ? 1 : 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.65), 
                          borderRadius: BorderRadius.circular(isDense ? 4 : 6),
                        ),
                        child: Text(
                          isHostSeat ? "Host" : (seat['name'] ?? "Seat ${index+1}"), 
                          style: TextStyle(color: Colors.white, fontSize: isDense ? 8.0 : 9.0, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                        ),
                     )
                  ),
                if (isOccupied && seatMicMuted)
                   Positioned(
                      top: isDense ? 3 : 5, right: isDense ? 3 : 5,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: Icon(Icons.mic_off, color: Colors.redAccent, size: isDense ? 11 : 14),
                      ),
                   )
             ]
          )
       )
    );
  }

  void _handleSeatLongPress(int index) {
    if (index == 0) return; // Cannot lock host seat
    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && widget.liveHostId == userID) {
      var seat = seats[index];
      if (seat['userId'] != null) {
        Fluttertoast.showToast(msg: "Cannot lock an occupied seat!");
        return;
      }
      setState(() {
        seat['isLocked'] = !(seat['isLocked'] ?? false);
      });
      Fluttertoast.showToast(
        msg: seat['isLocked'] ? "Seat ${index + 1} locked 🔒" : "Seat ${index + 1} unlocked 🎙️",
      );
    }
  }

  void _handleSeatTap(int index) {
    if (index == 0) return; // Cannot modify host seat
    
    var seat = seats[index];
    bool isLocked = seat['isLocked'] == true;

    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster && widget.liveHostId == userID) {
       // Host actions
       if (seat['userId'] != null) {
          Get.bottomSheet(
            ProfileDailog(
              userId: seat['userId'].toString(),
              isBroadcaster: true,
              liveRoomId: widget.liveRoomId,
              hostId: widget.liveHostId,
              onKick: () {
                liveSocket.emit("kickUser", {
                  "userId": seat['userId'],
                  "name": seat['name'] ?? "User",
                  "liveRoom": widget.liveRoomId,
                });
              },
              onBlock: () {
                liveSocket.emit("blockUserFromRoom", {
                  "userId": seat['userId'],
                  "hostId": userID,
                  "name": seat['name'] ?? "User",
                  "liveRoom": widget.liveRoomId,
                });
              },
            ),
            isScrollControlled: true,
          );
       } else if (isLocked) {
          Get.defaultDialog(
            title: "Unlock Seat",
            content: Text("Unlock Seat ${index + 1}?"),
            onConfirm: () {
               setState(() {
                 seat['isLocked'] = false;
               });
               Get.back();
               Fluttertoast.showToast(msg: "Seat ${index + 1} unlocked 🎙️");
            },
            onCancel: () => Get.back(),
          );
       } else {
          Get.defaultDialog(
            title: "Lock Seat",
            content: Text("Lock Seat ${index + 1}?"),
            onConfirm: () {
               setState(() {
                 seat['isLocked'] = true;
               });
               Get.back();
               Fluttertoast.showToast(msg: "Seat ${index + 1} locked 🔒");
            },
            onCancel: () => Get.back(),
          );
       }
    } else {
       // Audience actions
       if (isLocked) {
          Fluttertoast.showToast(msg: "This seat is locked by the host 🔒");
          return;
       }
       if (seat['userId'] == null) {
          int currentSeat = seats.indexWhere((s) => s['userId'] != null && s['userId'].toString() == userID);
          if (currentSeat != -1) {
             Fluttertoast.showToast(msg: "You are already on Seat ${currentSeat + 1}. You can only join one seat.");
             return;
          }
          Get.defaultDialog(
            title: "Join Stage",
            content: Text("Request to join Seat ${index + 1}?"),
            onConfirm: () {
               liveSocket.emit("requestSeat", {
                 "liveRoom": widget.liveRoomId,
                 "liveUserRoom": widget.liveHostId,
                 "userId": userID,
                 "name": userName,
                 "profileImage": userProfile.value,
                 "seatIndex": index,
                 "agoraUID": localUid,
               });
               Get.back();
               Fluttertoast.showToast(msg: "Request sent for Seat ${index + 1}");
            },
            onCancel: () => Get.back(),
          );
       } else if (seat['userId'] == userID) {
          Get.defaultDialog(
            title: "Leave Stage",
            content: const Text("Are you sure you want to leave the stage?"),
            onConfirm: () async {
               await _engine.setClientRole(role: ClientRoleType.clientRoleAudience);
               liveSocket.emit("leaveSeat", {"userId": userID, "seatIndex": index});
               Get.back();
            },
            onCancel: () => Get.back(),
          );
       } else {
          // Open profile dialog of other user on this seat
          Get.bottomSheet(
            ProfileDailog(
              userId: seat['userId'].toString(),
              isBroadcaster: widget.liveHostId == userID,
              liveRoomId: widget.liveRoomId,
              hostId: widget.liveHostId,
              onKick: () {
                liveSocket.emit("kickUser", {
                  "userId": seat['userId'],
                  "name": seat['name'] ?? "User",
                  "liveRoom": widget.liveRoomId,
                });
              },
              onBlock: () {
                liveSocket.emit("blockUserFromRoom", {
                  "userId": seat['userId'],
                  "hostId": userID,
                  "name": seat['name'] ?? "User",
                  "liveRoom": widget.liveRoomId,
                });
              },
            ),
            isScrollControlled: true,
          );
       }
    }
  }

  Widget _buildLuxuryTopHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              // Host Profile Container with Ornate Gold Crown Frame
              Flexible(
                child: GestureDetector(
                  onTap: () {
                    Get.bottomSheet(
                      RoomProfileBottomSheet(
                        hostName: hostDisplayName,
                        hostId: widget.liveHostId,
                        hostImage: hostDisplayImage,
                        followerCount: viewData.length,
                        mongoID: widget.mongoID,
                        currentMics: activeMicCount,
                        viewers: viewData,
                        onRoomProfileUpdated: (newName, newImage) {
                          setState(() {
                            _customRoomName = newName;
                            _customRoomImage = newImage;
                          });
                        },
                        onMicCountChanged: (val) {
                          setState(() {
                            activeMicCount = val;
                            while (seats.length < activeMicCount) {
                              seats.add({
                                "userId": null,
                                "agoraUID": null,
                                "name": null,
                                "profileImage": null,
                                "isMuted": false,
                                "isVideoMuted": false,
                                "isLocked": false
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
                  child: Container(
                    padding: const EdgeInsets.only(left: 3, right: 8, top: 3, bottom: 3),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2A0845), Color(0xFF1B0520)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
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
                        // Avatar with Gold Frame
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            CircleAvatar(
                              backgroundImage: hostDisplayImage.isNotEmpty
                                  ? CachedNetworkImageProvider(Constant.resolveImage(hostDisplayImage))
                                  : RemoteAssetService.instance.resolveImageProvider(AppImages.profileImagePlaceHolder),
                              radius: 15,
                            ),
                            SizedBox(
                              width: 38,
                              height: 38,
                              child: AppMediaImage(
                                "Images/icon_profile_frame_gold.jpg",
                                fit: BoxFit.contain,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                hostDisplayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "ID:${formatNumericId(widget.liveRoomId.isNotEmpty ? widget.liveRoomId : widget.mongoID, preferredNumeric: _roomNumber)}",
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.7),
                                      fontSize: 9,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(Icons.diamond, color: Colors.cyanAccent, size: 9),
                                  const SizedBox(width: 2),
                                  Text(
                                    "${thisLiveCoin.toInt()}",
                                    style: const TextStyle(
                                      color: Colors.cyanAccent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        // Level / VIP badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFF00E676), Color(0xFF00B0FF)]),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            "${userLevel.value}",
                            style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 4),

              // Action buttons on right (compact 28px)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 3D Members button
                  GestureDetector(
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
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      width: 28,
                      height: 28,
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

                  // 3D Tasks / Star button
                  GestureDetector(
                    onTap: () {
                      Get.bottomSheet(
                        RoomTasksBottomSheet(
                          hostName: userName.isNotEmpty ? userName : "Host",
                          hostImage: userProfile.value,
                          followers: _users.length,
                        ),
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                      );
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      width: 28,
                      height: 28,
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

                  // Share button
                  GestureDetector(
                    onTap: () {
                      Get.bottomSheet(ShareRoomBottomSheet(
                        friendsList: const [],
                        roomId: widget.liveRoomId,
                        roomName: widget.liveHostName ?? "Live Room",
                        hostName: widget.liveHostName ?? userName,
                        hostImage: widget.liveHostImage ?? userProfile.value,
                        onShare: (uid) {},
                      ));
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white38, width: 0.8),
                      ),
                      child: const Icon(Icons.reply_outlined, color: Colors.white, size: 16),
                    ),
                  ),

                  // Popup Menu
                  _buildTopPopupMenu(),

                  // Red-Gold Power Exit Button (Inset, won't overflow screen)
                  GestureDetector(
                    onTap: () {
                      if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
                        showDialog(context: context, builder: (context) => BackDialog());
                      } else {
                        Get.back();
                      }
                    },
                    child: Container(
                      margin: const EdgeInsets.only(left: 2, right: 1),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFE53935), Color(0xFFB71C1C)]),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white70, width: 1),
                        boxShadow: [
                          BoxShadow(color: Colors.red.withOpacity(0.6), blurRadius: 6),
                        ],
                      ),
                      child: const Icon(Icons.power_settings_new, color: Colors.white, size: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 4),

        // Subrow: Trophy ranking, badges, Follow Room, viewers list
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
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
                    Obx(() => Text(
                      userDiamond.value > 0 
                          ? (userDiamond.value >= 1000 ? '${(userDiamond.value / 1000).toStringAsFixed(1)}K' : userDiamond.value.toString()) 
                          : "0",
                      style: const TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold),
                    )),
                    const Icon(Icons.chevron_right, color: Colors.amber, size: 12),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Text("👑", style: TextStyle(fontSize: 12)),
              const SizedBox(width: 2),
              const Text("🥇", style: TextStyle(fontSize: 12)),
              const SizedBox(width: 8),

              // Purple Follow the room button (Hidden from room host)
              if (widget.liveHostId.toString().trim() != userID.toString().trim())
                GestureDetector(
                  onTap: () async {
                    try {
                      await FollowRequestServices().followRequestServices(widget.liveHostId);
                      Fluttertoast.showToast(msg: "Following ${hostDisplayName}!");
                    } catch (e) {
                      Fluttertoast.showToast(msg: "Follow request sent!");
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF821CED),
                      borderRadius: BorderRadius.circular(10),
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
                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

              const Spacer(),

              // Viewer avatars with count (Tap to see all viewers / audience members)
              GestureDetector(
                onTap: _showAudienceListSheet,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.white24, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (viewData.isNotEmpty)
                        for (int i = 0; i < (viewData.length > 3 ? 3 : viewData.length); i++)
                          Builder(builder: (_) {
                            final v = viewData[i];
                            final vImg = v is Map ? (v['profileImage'] ?? v['image'] ?? '').toString() : '';
                            return Align(
                              widthFactor: 0.72,
                              child: CircleAvatar(
                                radius: 10,
                                backgroundColor: const Color(0xFF2C2C3E),
                                backgroundImage: vImg.isNotEmpty ? NetworkImage(Constant.resolveImage(vImg)) : null,
                                child: vImg.isEmpty ? const Icon(Icons.person, size: 10, color: Colors.white70) : null,
                              ),
                            );
                          })
                      else
                        CircleAvatar(
                          radius: 10,
                          backgroundColor: const Color(0xFF2C2C3E),
                          backgroundImage: userProfile.value.isNotEmpty
                              ? NetworkImage(Constant.resolveImage(userProfile.value))
                              : null,
                          child: userProfile.value.isEmpty ? const Icon(Icons.person, size: 10, color: Colors.white70) : null,
                        ),
                      const SizedBox(width: 6),
                      Text(
                        "${view > 0 ? view : (viewData.isNotEmpty ? viewData.length : 1)}",
                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAudienceListSheet() {
    Get.bottomSheet(
      Container(
        height: 420,
        decoration: const BoxDecoration(
          color: Color(0xFF161324),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              height: 4,
              width: 40,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.people_alt, color: Color(0xFFFF4081), size: 20),
                  const SizedBox(width: 8),
                  Text(
                    "Audience in Room (${viewData.length})",
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12),
            Expanded(
              child: viewData.isEmpty
                  ? const Center(
                      child: Text("No other viewers in the room yet", style: TextStyle(color: Colors.white60)),
                    )
                  : ListView.builder(
                      itemCount: viewData.length,
                      itemBuilder: (context, idx) {
                        var viewer = viewData[idx];
                        String vName = viewer is Map ? (viewer['name'] ?? 'Viewer') : (viewer.name ?? 'Viewer');
                        String vImage = viewer is Map ? (viewer['profileImage'] ?? viewer['image'] ?? '') : (viewer.profileImage ?? viewer.image ?? '');
                        String vId = viewer is Map ? (viewer['userId'] ?? viewer['_id'] ?? '').toString() : (viewer.userId ?? viewer.id ?? '').toString();
                        
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF2C2C3E),
                            backgroundImage: vImage.isNotEmpty ? NetworkImage(Constant.resolveImage(vImage)) : null,
                            child: vImage.isEmpty ? const Icon(Icons.person, color: Colors.white70) : null,
                          ),
                          title: Text(vName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                          subtitle: Text("ID: ${vId.length > 8 ? vId.substring(0, 8) : vId}", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                          trailing: (widget.liveHostId == userID && vId != userID)
                              ? ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.red.withOpacity(0.2),
                                    foregroundColor: Colors.redAccent,
                                    side: const BorderSide(color: Colors.redAccent, width: 1),
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                  ),
                                  onPressed: () {
                                    Get.back();
                                    Get.bottomSheet(
                                      ProfileDailog(
                                        userId: vId,
                                        isBroadcaster: true,
                                        liveRoomId: widget.liveRoomId,
                                        hostId: widget.liveHostId,
                                        onKick: () {
                                          liveSocket.emit("kickUser", {
                                            "userId": vId,
                                            "name": vName,
                                            "liveRoom": widget.liveRoomId,
                                          });
                                        },
                                        onBlock: () {
                                          liveSocket.emit("blockUserFromRoom", {
                                            "userId": vId,
                                            "hostId": userID,
                                            "name": vName,
                                            "liveRoom": widget.liveRoomId,
                                          });
                                        },
                                      ),
                                      isScrollControlled: true,
                                    );
                                  },
                                  child: const Text("Manage", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                )
                              : null,
                          onTap: () {
                            if (vId.isNotEmpty && vId != userID) {
                              Get.back();
                              Get.bottomSheet(
                                ProfileDailog(
                                  userId: vId,
                                  isBroadcaster: widget.liveHostId == userID,
                                  liveRoomId: widget.liveRoomId,
                                  hostId: widget.liveHostId,
                                  onKick: () {
                                    liveSocket.emit("kickUser", {
                                      "userId": vId,
                                      "name": vName,
                                      "liveRoom": widget.liveRoomId,
                                    });
                                  },
                                  onBlock: () {
                                    liveSocket.emit("blockUserFromRoom", {
                                      "userId": vId,
                                      "hostId": userID,
                                      "name": vName,
                                      "liveRoom": widget.liveRoomId,
                                    });
                                  },
                                ),
                                isScrollControlled: true,
                              );
                            }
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

  Widget _buildTopPopupMenu() {
    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(),
      icon: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.more_vert, color: Colors.white, size: 16),
      ),
      color: const Color(0xFF1E1B2E),
      onSelected: (value) {
        if (value == 'minimize') {
          globalRoomManager.minimizeRoom();
          Get.back();
        } else if (value == 'share') {
          Get.bottomSheet(ShareRoomBottomSheet(
            friendsList: const [],
            roomId: widget.liveRoomId,
            roomName: widget.liveHostName ?? "Live Room",
            hostName: widget.liveHostName ?? userName,
            hostImage: widget.liveHostImage ?? userProfile.value,
            onShare: (uid) {},
          ));
        } else if (value == 'clean_chat') {
          setState(() {
            _roomComments.clear();
            dummyCommentList.clear();
          });
          try {
            liveSocket.emit("cleanChat", {
              "liveStreamingId": widget.liveRoomId,
              "userId": userID,
            });
          } catch (_) {}
          Fluttertoast.showToast(msg: "Chat board cleared");
        } else if (value == 'diamonds') {
          Get.to(() => const RefillCoin());
        } else if (value == 'settings') {
          Get.bottomSheet(
            RoomProfileBottomSheet(
              hostName: hostDisplayName,
              hostId: widget.liveHostId,
              hostImage: hostDisplayImage,
              followerCount: viewData.length,
              mongoID: widget.mongoID,
              currentMics: activeMicCount,
              viewers: viewData,
              onRoomProfileUpdated: (newName, newImage) {
                setState(() {
                  _customRoomName = newName;
                  _customRoomImage = newImage;
                });
              },
              onMicCountChanged: (val) {
                setState(() {
                  activeMicCount = val;
                  while (seats.length < activeMicCount) {
                    seats.add({
                      "userId": null,
                      "seatIndex": seats.length,
                      "isMuted": false,
                      "isVideoMuted": false,
                      "isLocked": false,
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
              onThemeChanged: (theme) {
                setState(() {
                  activeSkin = theme;
                });
                try {
                  http.post(
                    Uri.parse("${Constant.BASE_URL}liveUser/updateRoomSettings?liveStreamingId=${widget.mongoID}"),
                    headers: {"key": Constant.SECRET_KEY, "Content-Type": "application/json"},
                    body: jsonEncode({"roomSkin": theme}),
                  );
                } catch (_) {}
              },
            ),
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
          );
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'settings',
          child: Row(
            children: [
              Icon(Icons.palette_rounded, color: Colors.amber, size: 18),
              SizedBox(width: 8),
              Text("Room Theme & Mics", style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'minimize',
          child: Row(
            children: [
              Icon(Icons.fullscreen_exit, color: Colors.white70, size: 18),
              SizedBox(width: 8),
              Text("Minimize", style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'share',
          child: Row(
            children: [
              Icon(Icons.share, color: Colors.white70, size: 18),
              SizedBox(width: 8),
              Text("Share Room", style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'clean_chat',
          child: Row(
            children: [
              Icon(Icons.cleaning_services, color: Colors.white70, size: 18),
              SizedBox(width: 8),
              Text("Clean chat", style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'diamonds',
          child: Row(
            children: [
              Icon(Icons.diamond, color: Colors.cyanAccent, size: 18),
              SizedBox(width: 8),
              Text("Recharge Diamonds", style: TextStyle(color: Colors.white, fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPKHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _pkChallenger1Image.isNotEmpty 
                  ? CircleAvatar(backgroundImage: CachedNetworkImageProvider(Constant.resolveImage(_pkChallenger1Image)), radius: 20)
                  : const CircleAvatar(backgroundColor: Colors.grey, radius: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(15)),
                child: Text(
                  "${_pkSecondsLeft ~/ 60}:${(_pkSecondsLeft % 60).toString().padLeft(2, '0')}",
                  style: const TextStyle(color: Colors.yellow, fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              _pkChallenger2Image.isNotEmpty 
                  ? CircleAvatar(backgroundImage: CachedNetworkImageProvider(Constant.resolveImage(_pkChallenger2Image)), radius: 20)
                  : const CircleAvatar(backgroundColor: Colors.grey, radius: 20),
            ],
          ),
          const SizedBox(height: 5),
          Stack(
            children: [
              Container(height: 10, decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(5))),
              FractionallySizedBox(
                widthFactor: _pkScore1 + _pkScore2 == 0 ? 0.5 : (_pkScore1 / (_pkScore1 + _pkScore2)),
                child: Container(height: 10, decoration: BoxDecoration(color: Colors.pink, borderRadius: BorderRadius.circular(5))),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIntimacyHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Text("Intimacy Bond Active", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          const SizedBox(height: 5),
          LinearProgressIndicator(value: _pkPowerBar / 100, backgroundColor: Colors.white24, color: Colors.purpleAccent),
          const SizedBox(height: 5),
          Text("${_intimacySecondsLeft ~/ 60}:${(_intimacySecondsLeft % 60).toString().padLeft(2, '0')}", style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

    Widget _floatingRightIconCustom() {
    return Padding(
      padding: const EdgeInsets.only(right: 15, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) ...[
            _sideIcon(Icons.favorite, "Treasure", Colors.pink, () {
              if (_intimacyActive) {
                Fluttertoast.showToast(msg: "Intimacy already active!");
              } else {
                liveSocket.emit("startIntimacyEvent", {
                  "liveRoom": widget.liveRoomId,
                  "durationMinutes": 3
                });
                Fluttertoast.showToast(msg: "Intimacy Event Triggered!");
              }
            }),
            const SizedBox(height: 15),
            _sideIcon(Icons.sports_kabaddi, "PK", Colors.orangeAccent, () {
               if (_pkActive) {
                  Fluttertoast.showToast(msg: "PK already active!");
               } else {
                  liveSocket.emit("pkChallengeRequest", {
                     "challengerId": userID,
                     "challengerName": userName,
                     "challengerImage": userProfile.value,
                     "targetRoom": widget.liveRoomId
                  });
                  Fluttertoast.showToast(msg: "PK Request Sent!");
               }
            }),
            const SizedBox(height: 15),
          ],
          // Call / Stage Button for Audience
          if (widget.clientRole != ClientRoleType.clientRoleBroadcaster) ...[
            _sideIcon(
              seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                  ? Icons.call_end
                  : Icons.videocam,
              seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                  ? "Leave"
                  : "Call",
              seats.any((s) => s['userId'] != null && s['userId'].toString() == userID)
                  ? Colors.redAccent
                  : ThemeColor.pink,
              () {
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
                        liveSocket.emit("leaveSeat", {
                          "mongoId": widget.mongoID,
                          "seatIndex": myIndex,
                          "userId": userID,
                          "liveRoom": widget.liveRoomId,
                          "liveStreamingId": widget.liveRoomId,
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
                    content: Text("Request to join video call with ${widget.liveHostName}?"),
                    textConfirm: "Request Call",
                    textCancel: "Cancel",
                    confirmTextColor: Colors.white,
                    buttonColor: ThemeColor.pink,
                    onConfirm: () {
                      liveSocket.emit("requestSeat", {
                        "liveRoom": widget.liveRoomId,
                        "liveUserRoom": widget.liveHostId,
                        "liveHostId": widget.liveHostId,
                        "liveStreamingId": widget.liveRoomId,
                        "mongoId": widget.mongoID,
                        "userId": userID,
                        "name": userName,
                        "profileImage": userProfile.value,
                        "agoraUID": localUid,
                      });
                      Get.back();
                      Fluttertoast.showToast(msg: "Call request sent to ${widget.liveHostName}!");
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
            _sideIcon(isVideoMuted ? Icons.videocam_off : Icons.videocam, "Video", isVideoMuted ? Colors.red : Colors.green, () {
               setState(() { isVideoMuted = !isVideoMuted; });
               _engine.muteLocalVideoStream(isVideoMuted);
               int myIndex = (widget.liveHostId == userID)
                   ? 0
                   : seats.indexWhere((s) => s['userId'] == userID);
               if (myIndex != -1) {
                  if (myIndex < seats.length) {
                    seats[myIndex]['isVideoMuted'] = isVideoMuted;
                  }
                  liveSocket.emit("updateSeatVideo", {
                    "seatIndex": myIndex,
                    "isVideoMuted": isVideoMuted,
                    "liveRoom": widget.liveRoomId,
                  });
               }
            }),
            const SizedBox(height: 15),
            _sideIcon(muted ? Icons.mic_off : Icons.mic, "Mic", muted ? Colors.red : Colors.blueAccent, () {
               setState(() { muted = !muted; });
               _engine.muteLocalAudioStream(muted);
               int myIndex = (widget.liveHostId == userID)
                   ? 0
                   : seats.indexWhere((s) => s['userId'] == userID);
               if (myIndex != -1) {
                  if (myIndex < seats.length) {
                    seats[myIndex]['isMuted'] = muted;
                  }
                  liveSocket.emit("muteSeat", {
                    "seatIndex": myIndex,
                    "mute": muted,
                    "liveRoom": widget.liveRoomId,
                  });
               }
            }),
            const SizedBox(height: 15),
          ],
          _sideIcon(Icons.emoji_emotions, "Emoji", Colors.amber, () {
             _showEmojiPicker();
          }),
          const SizedBox(height: 15),
          _sideIcon(Icons.card_giftcard, "Gift", Colors.pinkAccent, () {
             // Basic gift bottom sheet logic placeholder
             Fluttertoast.showToast(msg: "Gift bottom sheet");
          }),
        ],
      ),
    );
  }

  void _showEmojiPicker() {
    LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
      liveSocket.emit("reaction", {
        "liveRoom": widget.liveRoomId,
        "emoji": emoji,
        'userID': userID,
      });
    });
  }
Widget _sideIcon(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _bottomButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _circleActionButton({required IconData icon, required Color color, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.55),
          shape: BoxShape.circle,
          border: Border.all(color: color.withOpacity(0.4), width: 1.2),
          boxShadow: [
            BoxShadow(color: color.withOpacity(0.2), blurRadius: 4, spreadRadius: 1),
          ],
        ),
        child: Icon(icon, color: color, size: 19),
      ),
    );
  }


  
  void _startPKTimer() {
    _pkTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_pkSecondsLeft > 0) {
            _pkSecondsLeft--;
          } else {
            _pkActive = false;
            _pkTimer?.cancel();
            Fluttertoast.showToast(msg: "PK Battle Ended!");
          }
        });
      }
    });
  }

  void _startIntimacyTimer() {
    _intimacyTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_intimacySecondsLeft > 0) {
            _intimacySecondsLeft--;
          } else {
            _intimacyActive = false;
            _intimacyTimer?.cancel();
            Fluttertoast.showToast(msg: "Intimacy Event Ended!");
          }
        });
      }
    });
  }

  Widget BackDialog() {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 320,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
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
                    Get.back();
                    globalRoomManager.minimizeRoom();
                    Get.back();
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
                        child: const Icon(Icons.picture_in_picture_alt_rounded, color: Colors.white, size: 32),
                      ),
                      const SizedBox(height: 12),
                      const Text("Keep", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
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
                        (_mySocket ?? liveSocket).emit("endRoom", {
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
                        (_mySocket ?? liveSocket).emit("lessView", {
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
                        child: const Icon(Icons.power_settings_new, color: Colors.white, size: 32),
                      ),
                      const SizedBox(height: 12),
                      const Text("Exit", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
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

            // Users List with Avatar Frames (Image 4)
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    ...(() {
                      final List<Widget> userWidgets = [];
                      final Set<String> seenUserIds = {};
                      if (userID.isNotEmpty) {
                        seenUserIds.add(userID);
                      }

                      // Host (only if current user is not the host)
                      final hostId = widget.liveHostId;
                      if (hostId.isNotEmpty && hostId != userID) {
                        seenUserIds.add(hostId);
                        userWidgets.add(_buildExitUserRow(
                          name: (_customRoomName != null && _customRoomName!.isNotEmpty)
                              ? _customRoomName!
                              : ((widget.liveHostName != null && widget.liveHostName!.isNotEmpty) ? widget.liveHostName! : "Host"),
                          image: (_customRoomImage != null && _customRoomImage!.isNotEmpty)
                              ? _customRoomImage
                              : widget.liveHostImage,
                          isVip: true,
                          frameId: "frame_royal_gold",
                        ));
                      }

                      // Seated users
                      for (var s in seats) {
                        if (s is Map && s['userId'] != null && s['userId'].toString().isNotEmpty) {
                          final uid = s['userId'].toString();
                          if (!seenUserIds.contains(uid)) {
                            seenUserIds.add(uid);
                            userWidgets.add(_buildExitUserRow(
                              name: (s['name'] ?? 'User').toString(),
                              image: (s['image'] ?? s['profileImage'])?.toString(),
                              isVip: s['isVIP'] == true,
                              frameId: (s['currentFrame'] ?? s['frame'])?.toString(),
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
                  Fluttertoast.showToast(msg: "✨ Following room host!");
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

  Widget _buildExitUserRow({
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
                frameId: frameId ?? 'frame_royal_gold',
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
      child: SizedBox(
        height: widget.isMultiLive ? 95 : 130,
        child: ListView.builder(
          reverse: true,
          padding: const EdgeInsets.only(top: 40),
          controller: scrollController,
          itemCount: _roomComments.length,
          itemBuilder: (context, index) {
            var comment = _roomComments[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GestureDetector(
                onTap: () {
                  if (comment.user != "System" && comment.user != userName && comment.userID.isNotEmpty) {
                    Get.bottomSheet(
                      ProfileDailog(
                        userId: comment.userID,
                        isBroadcaster: widget.liveHostId == userID,
                        liveRoomId: widget.liveRoomId,
                        hostId: widget.liveHostId,
                        onKick: () {
                          liveSocket.emit("kickUser", {
                            "userId": comment.userID,
                            "name": comment.user,
                            "liveRoom": widget.liveRoomId,
                          });
                        },
                        onBlock: () {
                          liveSocket.emit("blockUserFromRoom", {
                            "userId": comment.userID,
                            "hostId": userID,
                            "name": comment.user,
                            "liveRoom": widget.liveRoomId,
                          });
                        },
                      ),
                      isScrollControlled: true,
                    );
                  }
                },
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
                                          color: bubbleSpec?.senderColor ?? ThemeColor.pink,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                          shadows: [Shadow(color: ThemeColor.black38, blurRadius: 2)])),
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
              ),
            );
          },
        ),
      ),
    );
  }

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

  Widget _buildInAppChatFloatingButton() {
    return Obx(() {
      int displayCount = _messagesController.unreadTotal.value;
      if (displayCount == 0 && _messagesController.chatList.isNotEmpty) {
        displayCount = _messagesController.chatList.length;
      }
      if (displayCount == 0) displayCount = 4;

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
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF2563EB).withOpacity(0.5),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.chat_bubble_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
            if (displayCount > 0)
              Positioned(
                top: -3,
                right: -3,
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

  final List<Widget> _reactions = [];
}

class _SingleSeatWidget extends StatelessWidget {
  final int index;
  final Map<String, dynamic> seat;
  final RtcEngine engine;
  final String mongoId;
  final ClientRoleType clientRole;
  final Function(int) onInvite;
  final String channelName;
  final Function(int)? onLongPress;

  const _SingleSeatWidget({
    required this.index,
    required this.seat,
    required this.engine,
    required this.mongoId,
    required this.clientRole,
    required this.onInvite,
    required this.channelName,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    bool isMe = seat != null && seat['userId'] != null && seat['userId'].toString() == userID;
    bool isEmpty = seat == null || seat['userId'] == null || seat['userId'].toString().isEmpty;
    bool isLocked = parseSafeBool(seat != null ? seat['isLocked'] : false);
    int? agoraUID = seat != null ? int.tryParse(seat['agoraUID']?.toString() ?? "") : null;

    return GestureDetector(
      onLongPress: () {
        // Host can long-press any empty seat to lock/unlock it
        if (clientRole == ClientRoleType.clientRoleBroadcaster && onLongPress != null) {
          onLongPress!(index);
        }
      },
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (isEmpty) {
          if (isLocked) {
              Fluttertoast.showToast(msg: "This seat is locked");
              return;
          }
          if (clientRole == ClientRoleType.clientRoleBroadcaster) {
            onInvite(index);
          } else {
            liveSocket.emit("requestSeat", {
              "liveRoom": channelName,
              "userId": userID,
              "name": userName,
              "profileImage": userProfile.value,
              "seatIndex": index,
            });
            Fluttertoast.showToast(msg: "Seat request sent for Seat ${index + 1}");
          }
        } else if (isMe) {
          Get.defaultDialog(
            title: "Leave Stage",
            content: Text("Leave the stage?"),
            onConfirm: () {
              liveSocket.emit("leaveSeat", {"mongoId": mongoId, "seatIndex": index});
              engine.setClientRole(role: ClientRoleType.clientRoleAudience);
              Get.back();
            },
          );
        } else {
          // Open profile dialog of other occupant on this seat
          Get.bottomSheet(
            ProfileDailog(
              userId: seat['userId'].toString(),
              isBroadcaster: clientRole == ClientRoleType.clientRoleBroadcaster,
              liveRoomId: channelName,
              onKick: () {
                liveSocket.emit("kickUser", {
                  "userId": seat['userId'],
                  "name": seat['name'] ?? "User",
                  "liveRoom": channelName,
                });
              },
              onBlock: () {
                liveSocket.emit("blockUserFromRoom", {
                  "userId": seat['userId'],
                  "hostId": userID,
                  "name": seat['name'] ?? "User",
                  "liveRoom": channelName,
                });
              },
            ),
            isScrollControlled: true,
          );
        }
      },
      child: Material(
        color: Colors.black.withOpacity(0.001),
        child: Column(
          children: [
            Container(
              height: 75,
              width: 75,
              decoration: BoxDecoration(
                shape: BoxShape.rectangle,
                borderRadius: BorderRadius.circular(12),
                color: ThemeColor.black54,
                border: Border.all(color: isMe ? ThemeColor.pink : (isLocked ? Colors.redAccent.withOpacity(0.5) : Colors.white60), width: 2.0),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: isLocked
                        ? Icon(Icons.lock_rounded, color: Colors.redAccent, size: 28, key: ValueKey('lock_$index'))
                        : (isEmpty)
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              key: const ValueKey('join'),
                              children: [
                                  Icon(Icons.person_add_rounded, color: ThemeColor.pink, size: 28),
                                  const SizedBox(height: 4),
                                  Text(
                                    clientRole == ClientRoleType.clientRoleBroadcaster ? "INVITE" : "JOIN",
                                    style: TextStyle(color: ThemeColor.white, fontSize: 8, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              )
                          : (isMe && seat['isVideoMuted'] == false
                            ? agoraLocalVideoView(key: const ValueKey('local'), engine: engine)
                            : (agoraUID != null && agoraUID != 0
                                ? agoraRemoteVideoView(key: const ValueKey('remote'), engine: engine, uid: agoraUID, channelId: channelName)
                                : CachedNetworkImage(imageUrl: seat['profileImage'] ?? "", fit: BoxFit.cover, key: ValueKey('image')))),
                    ),
                    
                    // Mute indicators on seat
                    if (!isEmpty)
                      Positioned(
                        bottom: 2,
                        right: 2,
                        child: Row(
                          children: [
                            if (seat['isMuted'] == true)
                              const Icon(Icons.mic_off, color: Colors.redAccent, size: 12),
                            if (seat['isVideoMuted'] == true)
                              const Icon(Icons.videocam_off, color: Colors.blueAccent, size: 12),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (!isEmpty) ...[
              Text(
                seat['name'] ?? "",
                style: TextStyle(color: ThemeColor.white, fontSize: 10),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                () {
                  final uq = (seat['uniqueId'] ?? "").toString().trim();
                  if (uq.isNotEmpty && uq != "null") return "ID:$uq";
                  final uid = (seat['userId'] ?? "").toString().trim();
                  return uid.isNotEmpty ? "ID:${uid.length > 7 ? uid.substring(0, 7) : uid}" : "";
                }(),
                style: const TextStyle(color: Colors.amberAccent, fontSize: 8, fontWeight: FontWeight.w600),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ],
        ),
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

class _ReactionItemState extends State<ReactionItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _yAnimation;
  late Animation<double> _xAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3));
    _yAnimation = Tween<double>(begin: 0, end: -600).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    
    final random = math.Random();
    double endX = (random.nextDouble() * 300) - 150; 
    
    _xAnimation = Tween<double>(begin: 0, end: endX).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _fadeAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(CurvedAnimation(parent: _controller, curve: const Interval(0.6, 1.0)));
    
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
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Align(
            alignment: Alignment.bottomCenter,
            child: Transform.translate(
              offset: Offset(_xAnimation.value, -100 - _yAnimation.value.abs()),
              child: Opacity(
                opacity: _fadeAnimation.value,
                child: Text(widget.emoji, style: const TextStyle(fontSize: 45)),
              ),
            ),
          );
        },
      ),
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
      ..color = Colors.blueAccent.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    double centerX = size.width / 2;
    double centerY = size.height / 2;
    double loopRadius = 35;

    Path path = Path();
    path.moveTo(centerX, centerY);
    path.cubicTo(centerX + loopRadius, centerY - loopRadius, centerX + loopRadius * 2, centerY - loopRadius, centerX + loopRadius * 2, centerY);
    path.cubicTo(centerX + loopRadius * 2, centerY + loopRadius, centerX + loopRadius, centerY + loopRadius, centerX, centerY);
    path.cubicTo(centerX - loopRadius, centerY - loopRadius, centerX - loopRadius * 2, centerY - loopRadius, centerX - loopRadius * 2, centerY);
    path.cubicTo(centerX - loopRadius * 2, centerY + loopRadius, centerX - loopRadius, centerY + loopRadius, centerX, centerY);
    canvas.drawPath(path, paint);
  }
  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
