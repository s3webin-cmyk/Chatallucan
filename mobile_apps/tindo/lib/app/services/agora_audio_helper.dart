import 'package:agora_rtc_engine/rtc_engine.dart';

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
