import 'dart:async';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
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

  void _disposeCallSocket() {
    try {
      _callSocket?.off("callConfirmed");
      _callSocket?.off("callCancel");
      _callSocket?.disconnect();
      _callSocket?.dispose();
    } catch (_) {}
    _callSocket = null;
  }

  void _disposeVideoCallSocket() {
    try {
      _videoCallSocket?.off("callReceive");
      _videoCallSocket?.disconnect();
      _videoCallSocket?.dispose();
    } catch (_) {}
    _videoCallSocket = null;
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
        final result = _buildCallPayload(false);
        _callSocket?.emit("callAnswer", result);
        t.cancel();
        if (mounted) {
          Get.back();
        }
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
                      onTap: () {
                        final result = _buildCallPayload(false);
                        _callSocket?.emit("callAnswer", result);
                        log("=============>>>>>>> callAnswer socket Emit");
                        _callSocket?.emit("callDisconnect", {
                          'callId': widget.receiveCallData is Map ? widget.receiveCallData["callId"] : widget.callID,
                        });
                        _disposePlayerSafely();
                        log("=============>>>>>>> callDisconnect socket Emit");
                        Get.back();
                      },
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
                      onTap: () async {
                        final callIdValue = widget.receiveCallData is Map
                            ? widget.receiveCallData["callId"]
                            : widget.callID;
                        final result = _buildCallPayload(true, extra: {
                          "callRoom": callIdValue,
                          "videoCallRoom": callIdValue,
                        });

                        _callSocket?.emit("callAnswer", result);
                        log("=============>>>>>>> callAnswer socket Emit");

                        _disposeVideoCallSocket();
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
                          videoSock.emit("callReceive", {
                            'callId': callIdValue,
                            "videoCallRoom": callIdValue,
                            'coin': videoCallCharge,
                          });
                          log("=============>>>>>>> callReceive socket Emit");
                          log("============Video Call Connected");
                        });
                        videoSock.connect();
                        _disposePlayerSafely();
                        await Get.off(() => LivevideoCall(
                              clientRole: ClientRoleType.clientRoleBroadcaster,
                              token: (widget.receiveCallData is Map ? widget.receiveCallData["token"] : "")?.toString() ?? "",
                              channelName: (widget.receiveCallData is Map ? widget.receiveCallData["channel"] : "")?.toString() ?? "",
                              callId: callIdValue?.toString() ?? "",
                            ));
                      },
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
