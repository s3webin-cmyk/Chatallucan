import 'dart:async';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:just_audio/just_audio.dart';
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/LiveVideoCall.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class VideoCallreceive extends StatefulWidget {
  final String callerImage;
  final String callerName;
  final String callID;
  final dynamic receiveCallData;
  const VideoCallreceive({
    Key? key,
    required this.callerName,
    required this.callerImage,
    required this.callID,
    required this.receiveCallData,
  }) : super(key: key);

  /// Coordinates emitting socket event(s) once a socket connection is ready,
  /// then waits briefly for outbound frames to flush before navigation or
  /// socket disposal.
  @visibleForTesting
  static Future<bool> runEmitAfterConnect({
    required bool isConnected,
    required Future<bool> Function(Duration timeout) waitForConnect,
    required void Function() emitEvents,
    Duration connectTimeout = const Duration(seconds: 2),
    Duration flushDelay = const Duration(milliseconds: 150),
  }) async {
    bool connected = isConnected;
    if (!connected) {
      try {
        connected = await waitForConnect(connectTimeout);
      } catch (_) {
        connected = false;
      }
    }
    if (!connected) {
      return false;
    }
    emitEvents();
    if (flushDelay > Duration.zero) {
      await Future<void>.delayed(flushDelay);
    }
    return true;
  }

  @override
  State<VideoCallreceive> createState() => _VideoCallreceiveState();
}

class _VideoCallreceiveState extends State<VideoCallreceive> {
  int elapsedSeconds = 0;
  Timer? timer;
  final player = AudioPlayer();
  bool _playerDisposed = false;
  io.Socket? _callSocket;
  io.Socket? _videoCallSocket;
  bool _callSocketConnected = false;
  Completer<bool>? _callConnectCompleter;
  Completer<bool>? _videoCallConnectCompleter;
  bool _isClosing = false;
  bool _isAccepting = false;

  void _completePending(Completer<bool>? completer, bool value) {
    if (completer != null && !completer.isCompleted) {
      completer.complete(value);
    }
  }

  void _disposeCallSocket() {
    _completePending(_callConnectCompleter, false);
    _callConnectCompleter = null;
    _callSocketConnected = false;
    try {
      _callSocket?.off("callConfirmed");
      _callSocket?.off("callCancel");
      _callSocket?.disconnect();
      _callSocket?.dispose();
    } catch (_) {}
    _callSocket = null;
  }

  void _disposeVideoCallSocket() {
    _completePending(_videoCallConnectCompleter, false);
    _videoCallConnectCompleter = null;
    try {
      _videoCallSocket?.off("callReceive");
      _videoCallSocket?.disconnect();
      _videoCallSocket?.dispose();
    } catch (_) {}
    _videoCallSocket = null;
  }

  Future<bool> _emitOnCallSocketIfReady({
    required void Function(io.Socket sock) emitEvents,
    Duration connectTimeout = const Duration(milliseconds: 1500),
    Duration flushDelay = const Duration(milliseconds: 150),
  }) async {
    final sock = _callSocket;
    if (sock == null) return false;
    final completer = _callConnectCompleter;
    final alreadyConnected = _callSocketConnected || sock.connected;
    return VideoCallreceive.runEmitAfterConnect(
      isConnected: alreadyConnected,
      waitForConnect: (timeout) {
        if (completer == null) return Future.value(false);
        return completer.future.timeout(timeout, onTimeout: () => false);
      },
      emitEvents: () {
        if (_callSocket == sock) {
          emitEvents(sock);
        }
      },
      connectTimeout: connectTimeout,
      flushDelay: flushDelay,
    );
  }

  Future<void> _handleDeclineOrTimeout({required bool emitDisconnect}) async {
    if (_isClosing || _isAccepting) return;
    _isClosing = true;
    timer?.cancel();
    _disposePlayerSafely();

    final result = _buildCallPayload(false);
    final callIdValue = widget.receiveCallData is Map
        ? widget.receiveCallData["callId"]
        : widget.callID;

    await _emitOnCallSocketIfReady(
      emitEvents: (sock) {
        sock.emit("callAnswer", result);
        log("=============>>>>>>> callAnswer socket Emit");
        if (emitDisconnect) {
          sock.emit("callDisconnect", {'callId': callIdValue});
          log("=============>>>>>>> callDisconnect socket Emit");
        }
      },
    );

    if (mounted) {
      Get.back();
    }
  }

  Future<void> _handleAcceptCall() async {
    if (_isAccepting || _isClosing) return;
    _isAccepting = true;
    timer?.cancel();
    _disposePlayerSafely();

    final callIdValue = widget.receiveCallData is Map
        ? widget.receiveCallData["callId"]
        : widget.callID;
    final result = _buildCallPayload(true, extra: {
      "callRoom": callIdValue,
      "videoCallRoom": callIdValue,
    });

    final callAnswerFuture = _emitOnCallSocketIfReady(
      emitEvents: (sock) {
        sock.emit("callAnswer", result);
        log("=============>>>>>>> callAnswer socket Emit");
      },
    );

    _disposeVideoCallSocket();
    final videoCompleter = Completer<bool>();
    _videoCallConnectCompleter = videoCompleter;

    final videoSock = io.io(
      Constant.BASE_URL,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableForceNew()
          .setQuery({"videoCallRoom": callIdValue})
          .build(),
    );
    _videoCallSocket = videoSock;

    videoSock.off("callReceive");
    videoSock.on("callReceive", (data) {
      log("^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^$data");
      log("===================>>> callReceive listen");
    });

    videoSock.onConnect((data) {
      if (_videoCallSocket != videoSock) return;
      log("============Video Call Connected");
      _completePending(videoCompleter, true);
    });
    videoSock.connect();

    bool callReceiveEmitted = false;
    final videoReceiveFuture = VideoCallreceive.runEmitAfterConnect(
      isConnected: videoSock.connected,
      waitForConnect: (timeout) =>
          videoCompleter.future.timeout(timeout, onTimeout: () => false),
      emitEvents: () {
        if (callReceiveEmitted || _videoCallSocket != videoSock) return;
        callReceiveEmitted = true;
        videoSock.emit("callReceive", {
          'callId': callIdValue,
          "videoCallRoom": callIdValue,
          'coin': videoCallCharge,
        });
        log("=============>>>>>>> callReceive socket Emit");
      },
    );

    await Future.wait([callAnswerFuture, videoReceiveFuture]);
    if (!callReceiveEmitted) {
      log("Warning: callReceive timed out before navigation for callId=$callIdValue");
    }
    if (!mounted) return;

    await Get.off(() => LivevideoCall(
          clientRole: ClientRoleType.clientRoleBroadcaster,
          token: (widget.receiveCallData is Map
                  ? widget.receiveCallData["token"]
                  : "")
              ?.toString() ??
              "",
          channelName: (widget.receiveCallData is Map
                  ? widget.receiveCallData["channel"]
                  : "")
              ?.toString() ??
              "",
          callId: callIdValue?.toString() ?? "",
        ));
  }

  void _disposePlayerSafely() {
    if (_playerDisposed) return;
    _playerDisposed = true;
    try {
      player.stop();
    } catch (_) {}
    try {
      player.dispose();
    } catch (_) {}
  }

  Map<String, dynamic> _buildCallPayload(bool accept, {Map<String, dynamic>? extra}) {
    final Map<String, dynamic> result = {"accept": accept};
    if (extra != null) {
      result.addAll(extra);
    }
    if (widget.receiveCallData is Map) {
      for (final entry in (widget.receiveCallData as Map).entries) {
        result.putIfAbsent(entry.key.toString(), () => entry.value);
      }
    }
    return result;
  }

  void connect() {
    log("on");
    log("callid +++++++++++++++ ${widget.callID}");
    _disposeCallSocket();
    final callSock = io.io(
      Constant.BASE_URL,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .enableForceNew()
          .setQuery({"callRoom": widget.callID})
          .build(),
    );
    _callSocket = callSock;
    final callCompleter = Completer<bool>();
    _callConnectCompleter = callCompleter;

    callSock.off("callConfirmed");
    callSock.on("callConfirmed", (data) {
      log("===========>>>>>>> callConfirmed Socket listen");
      log("callConfirmed :-  $data");
    });

    callSock.off("callCancel");
    callSock.on("callCancel", (data) {
      log("===========>>>>>>> callCancel Socket listen");
      log("============callCancel :-  $data");
      if (mounted) {
        Get.back();
      }
    });

    callSock.onConnect((data) {
      if (_callSocket != callSock) return;
      _callSocketConnected = true;
      _completePending(callCompleter, true);
      log("Connected");
      callSock.emit("callConfirmed", widget.receiveCallData);
      log("+++++++++++++ ${widget.receiveCallData}");
      log("==============>>>>> CallConfirmed Soket Emit");
    });

    callSock.connect();
  }

  void startTimer() {
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      elapsedSeconds++;
      log("Second Is ##### :- $elapsedSeconds");
      if (elapsedSeconds >= 45) {
        t.cancel();
        _handleDeclineOrTimeout(emitDisconnect: false);
      }
    });
  }

  @override
  void initState() {
    connect();
    startTimer();
    player.setAsset("audio/call.mp3").then(
      (value) {
        if (mounted && !_playerDisposed) {
          player.play();
        }
      },
    ).catchError((_) {});
    player.setLoopMode(LoopMode.all).catchError((_) {});
    super.initState();
  }

  @override
  void dispose() {
    timer?.cancel();
    _disposePlayerSafely();
    _disposeCallSocket();
    _disposeVideoCallSocket();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        Get.back();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xff111217),
        body: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  alignment: Alignment.center,
                  child: Lottie.asset(width: 300, height: 300, repeat: true, "lottie/callwave.json"),
                ),
                Builder(builder: (context) {
                  final resolvedCallerImg = Constant.resolveImage(widget.callerImage);
                  return Container(
                    height: 120,
                    width: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xff4F1231), width: 3),
                      image: resolvedCallerImg.isNotEmpty
                          ? DecorationImage(
                              fit: BoxFit.cover,
                              image: NetworkImage(resolvedCallerImg),
                            )
                          : null,
                    ),
                    child: resolvedCallerImg.isEmpty
                        ? const Icon(Icons.person, color: Colors.white54, size: 56)
                        : null,
                  );
                })
              ],
            ),
            Text(
              widget.callerName,
              style: TextStyle(fontFamily: 'abold', color: ThemeColor.white, fontSize: 26, fontWeight: FontWeight.w500),
            ),
            const SizedBox(
              height: 5,
            ),
            Text(
              "receiving Call",
              style: TextStyle(
                fontFamily: 'amidum',
                color: ThemeColor.white,
                fontSize: 18,
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(left: 50, right: 50),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 35),
                    child: GestureDetector(
                      onTap: () => _handleDeclineOrTimeout(emitDisconnect: true),
                      child: Container(
                        height: 60,
                        width: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ThemeColor.red,
                        ),
                        child: const Icon(
                          Icons.call_end,
                          color: Colors.white,
                          size: 35,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 35),
                    child: GestureDetector(
                      onTap: _handleAcceptCall,
                      child: Container(
                        height: 60,
                        width: 60,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: ThemeColor.green,
                        ),
                        child: const Icon(
                          Icons.call,
                          color: Colors.white,
                          size: 35,
                        ),
                      ),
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
