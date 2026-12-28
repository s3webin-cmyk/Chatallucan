import 'dart:async';
import 'dart:collection';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

final Set<RtcEngine> _releasedAgoraEngines = HashSet<RtcEngine>.identity();
Future<void>? _pendingPermissionRequest;

/// Serializes runtime permission requests so Android PermissionManager never throws
/// `A request for permissions is already running` when multiple widgets initialize concurrently.
Future<Map<Permission, PermissionStatus>> requestPermissionsSafely(
  List<Permission> permissions, {
  Duration timeout = const Duration(seconds: 4),
}) async {
  while (_pendingPermissionRequest != null) {
    try {
      await _pendingPermissionRequest;
    } catch (_) {}
  }
  final completer = Completer<void>();
  _pendingPermissionRequest = completer.future;
  try {
    return await permissions.request().timeout(timeout);
  } catch (_) {
    return <Permission, PermissionStatus>{};
  } finally {
    if (!completer.isCompleted) {
      completer.complete();
    }
    _pendingPermissionRequest = null;
  }
}

/// Returns true when [engine] is non-null and has not been queued for release.
bool isAgoraEngineUsable(RtcEngine? engine) {
  return engine != null && !_releasedAgoraEngines.contains(engine);
}

/// Creates and initializes an Agora 4.x RtcEngine instance.
Future<RtcEngine> createAndInitAgoraEngine(
  String appId, {
  ChannelProfileType channelProfile = ChannelProfileType.channelProfileLiveBroadcasting,
}) async {
  final engine = createAgoraRtcEngine();
  await engine.initialize(RtcEngineContext(
    appId: appId,
    channelProfile: channelProfile,
  ));
  return engine;
}

/// Safely leaves the channel and releases an Agora RtcEngine at most once.
/// Waits for leaveChannel() before release() and avoids double-release crashes.
Future<void> releaseAgoraEngineSafely(RtcEngine? engine) async {
  if (engine == null) return;
  if (!_releasedAgoraEngines.add(engine)) return;
  try {
    await engine.muteLocalAudioStream(true);
  } catch (_) {}
  try {
    await engine.muteLocalVideoStream(true);
  } catch (_) {}
  try {
    await engine.stopPreview();
  } catch (_) {}
  try {
    await engine.leaveChannel();
  } catch (_) {}
  try {
    await engine.release();
  } catch (_) {}
}

/// Forces Agora audio output onto the device loudspeaker instead of the earpiece.
Future<void> enableAgoraSpeakerphone(RtcEngine? engine) async {
  if (!isAgoraEngineUsable(engine)) return;
  try {
    await engine!.setDefaultAudioRouteToSpeakerphone(true);
  } catch (_) {}
  try {
    await engine!.setEnableSpeakerphone(true);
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
