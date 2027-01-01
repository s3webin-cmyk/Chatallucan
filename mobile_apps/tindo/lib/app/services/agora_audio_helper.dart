import 'dart:async';
import 'dart:collection';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:flutter/widgets.dart';
import 'package:permission_handler/permission_handler.dart';

final Map<RtcEngine, Future<void>> _releasingEngineFutures = Map<RtcEngine, Future<void>>.identity();
final Set<RtcEngine> _releasedAgoraEngines = HashSet<RtcEngine>.identity();
RtcEngine? _currentGlobalEngine;
String? _currentGlobalChannel;
Future<void>? _pendingEngineRelease;
Future<void>? _pendingEngineCreate;
Future<void>? _pendingPermissionRequest;

/// Exposed for regression testing to verify released engine sets do not grow unbounded.
int get debugTrackedReleasingEnginesCount => _releasingEngineFutures.length;
int get debugTrackedReleasedEnginesCount => _releasedAgoraEngines.length;

String? get activeGlobalAgoraChannel => _currentGlobalChannel;

void registerActiveAgoraChannel(RtcEngine? engine, String? channelId) {
  if (engine != null && isAgoraEngineUsable(engine)) {
    _currentGlobalEngine = engine;
    _currentGlobalChannel = channelId?.trim();
  }
}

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
  return engine != null && !_releasedAgoraEngines.contains(engine) && !_releasingEngineFutures.containsKey(engine);
}

/// Creates and initializes an Agora 4.x RtcEngine instance after awaiting any pending native engine teardown.
/// Enforces a strict single-engine invariant so two audio/video channels can never play concurrently.
Future<RtcEngine> createAndInitAgoraEngine(
  String appId, {
  ChannelProfileType channelProfile = ChannelProfileType.channelProfileLiveBroadcasting,
  String? channelId,
}) async {
  while (_pendingEngineCreate != null) {
    try {
      await _pendingEngineCreate;
    } catch (_) {}
  }
  final createCompleter = Completer<void>();
  _pendingEngineCreate = createCompleter.future;
  try {
    if (_currentGlobalEngine != null) {
      final prev = _currentGlobalEngine;
      _currentGlobalEngine = null;
      _currentGlobalChannel = null;
      await releaseAgoraEngineSafely(prev);
    }
    if (_pendingEngineRelease != null) {
      try {
        await _pendingEngineRelease;
      } catch (_) {}
    }
    final engine = createAgoraRtcEngine();
    await engine.initialize(RtcEngineContext(
      appId: appId,
      channelProfile: channelProfile,
    ));
    _currentGlobalEngine = engine;
    _currentGlobalChannel = channelId?.trim();
    return engine;
  } finally {
    if (!createCompleter.isCompleted) {
      createCompleter.complete();
    }
    if (identical(_pendingEngineCreate, createCompleter.future)) {
      _pendingEngineCreate = null;
    }
  }
}

/// Safely leaves the channel and releases an Agora RtcEngine at most once.
/// Concurrent callers await the same teardown Future so native leaveChannel() + release()
/// complete before any subsequent joinChannel() creates a new engine.
Future<void> releaseAgoraEngineSafely(RtcEngine? engine) async {
  if (engine == null) return;
  if (identical(_currentGlobalEngine, engine)) {
    _currentGlobalEngine = null;
    _currentGlobalChannel = null;
  }
  final existing = _releasingEngineFutures[engine];
  if (existing != null) {
    await existing;
    return;
  }
  if (_releasedAgoraEngines.contains(engine)) return;

  final Future<void> teardown = () async {
    _releasedAgoraEngines.add(engine);
    try {
      await engine.stopAudioMixing();
    } catch (_) {}
    try {
      await engine.muteAllRemoteAudioStreams(true);
    } catch (_) {}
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
  }();

  _releasingEngineFutures[engine] = teardown;
  _pendingEngineRelease = teardown;
  try {
    await teardown;
  } finally {
    _releasingEngineFutures.remove(engine);
    _releasedAgoraEngines.remove(engine);
    if (identical(_pendingEngineRelease, teardown)) {
      _pendingEngineRelease = null;
    }
  }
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

/// Promotes a room participant onto a live seat so their mic publishes and all remote voices play on speakerphone.
Future<void> promoteAgoraToBroadcasterSeat(RtcEngine? engine, {bool muted = false}) async {
  if (!isAgoraEngineUsable(engine)) return;
  try {
    await engine!.enableAudio();
  } catch (_) {}
  try {
    await engine!.enableLocalAudio(true);
  } catch (_) {}
  try {
    await engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
  } catch (_) {}
  try {
    await engine!.updateChannelMediaOptions(const ChannelMediaOptions(
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      clientRoleType: ClientRoleType.clientRoleBroadcaster,
      publishMicrophoneTrack: true,
      autoSubscribeAudio: true,
    ));
  } catch (_) {}
  try {
    await engine!.muteLocalAudioStream(muted);
  } catch (_) {}
  await enableAgoraSpeakerphone(engine);
}

/// Returns a participant from a mic seat back to audience while continuing to hear everyone in the room.
Future<void> demoteAgoraToAudienceSeat(RtcEngine? engine) async {
  if (!isAgoraEngineUsable(engine)) return;
  try {
    await engine!.muteLocalAudioStream(true);
  } catch (_) {}
  try {
    await engine!.updateChannelMediaOptions(const ChannelMediaOptions(
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
      clientRoleType: ClientRoleType.clientRoleAudience,
      publishMicrophoneTrack: false,
      autoSubscribeAudio: true,
    ));
  } catch (_) {}
  try {
    await engine!.setClientRole(role: ClientRoleType.clientRoleAudience);
  } catch (_) {}
  await enableAgoraSpeakerphone(engine);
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
