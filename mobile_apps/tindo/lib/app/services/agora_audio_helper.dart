import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/widgets.dart';

/// Creates and initializes an Agora 4.x RtcEngine instance.
Future<RtcEngine> createAndInitAgoraEngine(String appId) async {
  final engine = createAgoraRtcEngine();
  await engine.initialize(RtcEngineContext(appId: appId));
  return engine;
}

/// Forces Agora audio output onto the device loudspeaker instead of the earpiece.
Future<void> enableAgoraSpeakerphone(RtcEngine? engine) async {
  if (engine == null) return;
  try {
    await engine.setDefaultAudioRouteToSpeakerphone(true);
  } catch (_) {}
  try {
    await engine.setEnableSpeakerphone(true);
  } catch (_) {}
}

Widget agoraLocalVideoView({
  Key? key,
  required RtcEngine engine,
  bool useSurfaceView = false,
}) {
  return AgoraVideoView(
    key: key,
    controller: VideoViewController(
      rtcEngine: engine,
      canvas: const VideoCanvas(uid: 0),
      useAndroidSurfaceView: useSurfaceView,
    ),
  );
}

Widget agoraRemoteVideoView({
  Key? key,
  required RtcEngine engine,
  required int uid,
  required String channelId,
  bool useSurfaceView = false,
}) {
  return AgoraVideoView(
    key: key,
    controller: VideoViewController.remote(
      rtcEngine: engine,
      canvas: VideoCanvas(uid: uid),
      connection: RtcConnection(channelId: channelId),
      useAndroidSurfaceView: useSurfaceView,
    ),
  );
}
