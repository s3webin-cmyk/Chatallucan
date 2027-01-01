import 'dart:async';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/services/agora_audio_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Messages/controllers/LiveVideoController.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class LivevideoCall extends StatefulWidget {
  final ClientRoleType clientRole;
  final String token;
  final String channelName;
  final String callId;
  final String? callerId;
  final bool isOutgoingCaller;
  const LivevideoCall({
    Key? key,
    required this.clientRole,
    required this.token,
    required this.channelName,
    required this.callId,
    this.callerId,
    this.isOutgoingCaller = false,
  }) : super(key: key);

  /// True only when the active user is the outgoing caller (never compares History callId to userID).
  static bool shouldBillCurrentUser({
    required String? callerId,
    required String currentUserId,
    bool isOutgoingCaller = false,
  }) {
    if (callerId != null && callerId.trim().isNotEmpty) {
      return callerId.trim() == currentUserId.trim();
    }
    return isOutgoingCaller;
  }

  @override
  State<LivevideoCall> createState() => _LivevideoCallState();
}

class _LivevideoCallState extends State<LivevideoCall> {
  LiveVideoController liveVideoController = Get.put(LiveVideoController());
  RtcEngine? _engine;
  io.Socket? _callSocket;
  bool _isEngineInitialized = false;
  bool _isEnding = false;
  bool _initialCallReceiveEmitted = false;
  bool _disconnectEmitted = false;
  Timer? _billingTimer;
  final _users = <int>[];
  final infoString = <String>[];
  int user1 = 0;
  int user2 = 1;
  bool muted = false;
  bool viewPanel = false;
  bool isVolume = true;

  bool get _isCaller => LivevideoCall.shouldBillCurrentUser(
        callerId: widget.callerId,
        currentUserId: userID,
        isOutgoingCaller: widget.isOutgoingCaller,
      );

  void _initCallSocket() {
    _disposeCallSocket();
    if (widget.callId.trim().isEmpty) return;
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .enableForceNew()
        .setQuery({"callRoom": widget.callId});
    if (token.isNotEmpty) {
      builder
          .setAuth({'token': token})
          .setExtraHeaders({'Authorization': 'Bearer $token'});
    }
    final s = io.io(Constant.BASE_URL, builder.build());
    _callSocket = s;
    s.onConnect((_) {
      _emitInitialCallReceiveIfCaller();
    });
    s.connect();
  }

  void _emitInitialCallReceiveIfCaller() {
    if (!_isCaller || _initialCallReceiveEmitted) return;
    _initialCallReceiveEmitted = true;
    try {
      _callSocket?.emit("callReceive", {
        'callId': widget.callId,
        'coin': videoCallCharge,
        'videoCallRoom': widget.callId,
      });
    } catch (_) {}
  }

  void _emitCallDisconnectOnce() {
    if (_disconnectEmitted) return;
    _disconnectEmitted = true;
    try {
      _callSocket?.emit("callDisconnect", {'callId': widget.callId});
    } catch (_) {}
  }

  void _disposeCallSocket() {
    final s = _callSocket;
    _callSocket = null;
    if (s == null) return;
    try {
      s.disconnect();
      s.dispose();
    } catch (_) {}
  }

  Future<void> initialize() async {
    try {
      await [
        Permission.microphone,
        Permission.camera,
      ].request().timeout(const Duration(seconds: 4));
    } catch (_) {}
    if (appId.isEmpty) {
      if (mounted) {
        setState(() {
          infoString.add(
              "appId is missing, Please provide your appId in app_variables.dart");
          infoString.add("Agora engine is not starting");
        });
      }
      return;
    }
    try {
      final engine = await createAndInitAgoraEngine(appId);
      _engine = engine;
      await engine.enableAudio();
      await engine.enableLocalAudio(true);
      await engine.enableVideo();
      await engine.setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
      await engine.setClientRole(role: widget.clientRole);
      await enableAgoraSpeakerphone(engine);
      addAgoraEventHandlers();
      const VideoEncoderConfiguration configuration = VideoEncoderConfiguration(
        dimensions: VideoDimensions(width: 1280, height: 720),
      );
      await engine.setVideoEncoderConfiguration(configuration);
      await engine.startPreview();
      await engine.joinChannel(
        token: widget.token == "null" ? "" : widget.token,
        channelId: widget.channelName,
        uid: 0,
        options: const ChannelMediaOptions(),
      );
      await enableAgoraSpeakerphone(engine);
    } catch (e) {
      log("Error initializing LiveVideoCall: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isEngineInitialized = true;
        });
      }
    }
  }

  void _finishAndCloseCall({bool emitDisconnect = false}) {
    if (_isEnding) return;
    _isEnding = true;
    if (emitDisconnect) {
      _emitCallDisconnectOnce();
    }
    if (mounted) {
      Get.back();
    }
  }

  void addAgoraEventHandlers() {
    final engine = _engine;
    if (engine == null) return;
    engine.registerEventHandler(RtcEngineEventHandler(
      onError: (err, msg) {
        if (mounted) setState(() {});
      },
      onJoinChannelSuccess: (connection, elapsed) {
        final uid = connection.localUid ?? 0;
        final channel = connection.channelId ?? widget.channelName;
        enableAgoraSpeakerphone(_engine);
        if (mounted) {
          setState(() {
            final info = "Join Channel:$channel,uid:$uid";
            infoString.add(info);
          });
        }
      },
      onLeaveChannel: (connection, stats) {
        // Never call engine.release() synchronously inside an Agora callback (deadlock risk).
        if (mounted) {
          setState(() {
            infoString.add("Leave Channel");
            _users.clear();
          });
        }
        Future.microtask(() => _finishAndCloseCall(emitDisconnect: true));
      },
      onUserJoined: (connection, uid, elapsed) {
        if (mounted) {
          setState(() {
            final info = "User Joined:$uid";
            infoString.add(info);
            if (!_users.contains(uid)) _users.add(uid);
          });
        }
      },
      onUserOffline: (connection, uid, reason) {
        if (mounted) {
          setState(() {
            final info = "User Offline:$uid";
            infoString.add(info);
            infoString.add("Leave Channel");
            _users.remove(uid);
          });
        }
        Future.microtask(() => _finishAndCloseCall(emitDisconnect: true));
      },
      onFirstRemoteVideoFrame: (connection, uid, width, height, elapsed) {
        if (mounted) {
          setState(() {
            final info = "First Remote Video:$uid ${width}x$height";
            infoString.add(info);
          });
        }
      },
    ));
  }

  Widget viewRows() {
    final engine = _engine;
    if (!_isEngineInitialized || engine == null) {
      return const Center(child: CircularProgressIndicator(color: Colors.white));
    }
    final List<Widget> list = [];
    if (widget.clientRole == ClientRoleType.clientRoleBroadcaster) {
      list.add(agoraLocalVideoView(engine: engine, useSurfaceView: true));
    }
    for (var uid in _users) {
      list.add(agoraRemoteVideoView(
        engine: engine,
        uid: uid,
        channelId: widget.channelName,
        useSurfaceView: true,
      ));
    }
    final views = list;
    log("VIEWSS LENGTH === ${views.length}");
    return Stack(
      children: [
        (views.length == 2)
            ? SizedBox(
                height: Get.height, width: Get.width, child: views[user2])
            : Container(),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            (views.length == 2)
                ? GestureDetector(
                    onTap: () {
                      setState(() {
                        user2 = user2 == 0 ? 1 : 0;
                        user1 = user1 == 1 ? 0 : 1;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10, top: 38),
                      child: Container(
                        height: 220,
                        width: 160,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: views[user1],
                      ),
                    ),
                  )
                : GestureDetector(
                    onTap: () {
                      setState(() {
                        user2 = user2 == 0 ? 1 : 0;
                        user1 = user1 == 1 ? 0 : 1;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(right: 10, top: 38),
                      child: Container(
                        height: 220,
                        width: 160,
                        clipBehavior: Clip.hardEdge,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
          ],
        ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    _initCallSocket();
    if (_isCaller) {
      userCoins.value = (userCoins.value - videoCallCharge).clamp(0, 1 << 30);
      getstorage.write("UserCoins", userCoins.value);
      log("++++++++++++++++++++&&&+${userCoins.value}");
    }
    _billingTimer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (!mounted) return;
      if (_isCaller) {
        log("____*************${userCoins.value}^^$videoCallCharge");
        if (userCoins.value >= videoCallCharge) {
          _callSocket?.emit("callReceive", {
            'callId': widget.callId,
            'coin': videoCallCharge,
            'videoCallRoom': widget.callId,
          });
          setState(() {
            userCoins.value = (userCoins.value - videoCallCharge).clamp(0, 1 << 30);
            getstorage.write("UserCoins", userCoins.value);
          });
        } else {
          _finishAndCloseCall(emitDisconnect: true);
        }
      }
    });
    initialize();
  }

  @override
  void dispose() {
    _billingTimer?.cancel();
    _emitCallDisconnectOnce();
    _disposeCallSocket();
    releaseAgoraEngineSafely(_engine);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        _finishAndCloseCall(emitDisconnect: true);
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            const SizedBox(
              height: 10,
            ),
            viewRows(),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 15),
                        child: Container(
                          height: Get.height / 10,
                          width: 250,
                          decoration: BoxDecoration(
                            color: const Color(0xff1C1C1C).withOpacity(0.7),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  _engine?.switchCamera();
                                },
                                child: Container(
                                  height: 55,
                                  width: 55,
                                  decoration: const BoxDecoration(
                                    image: DecorationImage(
                                      image: AssetImage(
                                          "Images/Home/switchCamera.png"),
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  _finishAndCloseCall(emitDisconnect: true);
                                },
                                child: Container(
                                  height: 60,
                                  width: 60,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Color(0xffE32827),
                                  ),
                                  child: const Icon(
                                    Icons.call_end,
                                    color: Colors.white,
                                    size: 35,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    muted = !muted;
                                  });
                                  _engine?.muteLocalAudioStream(muted);
                                },
                                child: Container(
                                  height: 55,
                                  width: 55,
                                  decoration: BoxDecoration(
                                    image: DecorationImage(
                                      image: (muted)
                                          ? const AssetImage(
                                              "Images/Home/btn_mute_pressed.png",
                                            )
                                          : const AssetImage(
                                              "Images/Home/mic.png",
                                            ),
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 15,
              top: 35,
              child: Container(
                height: 35,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  color: ThemeColor.blackback.withOpacity(0.3),
                ),
                padding: const EdgeInsets.only(left: 10, right: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.access_time_filled,
                      size: 18,
                      color: ThemeColor.white,
                    ),
                    const SizedBox(
                      width: 3,
                    ),
                    Obx(
                      () => Text(
                        '${liveVideoController.hours.toString().padLeft(2, '0')}:${liveVideoController.minutes.toString().padLeft(2, '0')}:${liveVideoController.seconds.toString().padLeft(2, '0')}',
                        style: TextStyle(
                            fontFamily: 'amidum',
                            color: ThemeColor.white,
                            fontSize: 14),
                      ),
                    )
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
