import re

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart', 'r') as f:
    code = f.read()

# Change name
code = code.replace('AudioLiveScreen', 'VideoRoomScreen')
code = code.replace('_AudioLiveScreenState', '_VideoRoomScreenState')

# Add imports
code = code.replace("import 'package:agora_rtc_engine/rtc_engine.dart';", "import 'package:agora_rtc_engine/rtc_engine.dart';\nimport 'package:video_player/video_player.dart';\nimport 'package:file_picker/file_picker.dart';\nimport 'dart:io';")

# Add video variables
var_injection = """
  VideoPlayerController? _videoPlayerController;
  bool _isVideoPaused = false;
"""
code = code.replace("final _users = <int>[];", "final _users = <int>[];\n" + var_injection)

# Add video dispose
code = code.replace("    _intimacyTimer?.cancel();", "    _videoPlayerController?.dispose();\n    _intimacyTimer?.cancel();")

# Inject _buildVideoArea and helpers
with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    old = f.read()

# Grab _initVideoPlayer to end of _pickVideo
m1 = re.search(r'(void _initVideoPlayer.*?  Future<void> _pickVideo\(\) async \{.*?\n  })', old, re.DOTALL)
if m1:
    code = code.replace("  @override\n  void initState()", m1.group(1) + "\n\n  @override\n  void initState()")
else:
    print("Could not find _initVideoPlayer")

# Grab _buildVideoArea
m2 = re.search(r'(Widget _buildVideoArea\(\) \{.*?\n  })', old, re.DOTALL)
# The regex above is too greedy or not greedy enough, wait, I can just copy _buildVideoArea text.
# The end of _buildVideoArea is just before Widget _buildRedChairSeat.
m2 = re.search(r'(Widget _buildVideoArea\(\) \{.*?)(?=\n\n  Widget _buildRedChairSeat)', old, re.DOTALL)
if m2:
    code = code.replace("  Widget _buildTopHeader()", m2.group(1) + "\n\n  Widget _buildTopHeader()")
else:
    print("Could not find _buildVideoArea")


# Inject _buildVideoArea call in the build method
injection_call = """
                // Video Player Area
                _buildVideoArea(),
"""
code = code.replace("// Intimacy Event Progress (if active)", injection_call + "\n                // Intimacy Event Progress (if active)")

# Also, init default video in initState
init_state_injection = """
    // Play a default network video as placeholder. The host can change this later.
    _initVideoPlayer("https://flutter.github.io/assets-for-api-docs/assets/videos/butterfly.mp4");
"""
code = code.replace("    _engine.enableAudio();", "    _engine.enableAudio();\n" + init_state_injection)


with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'w') as f:
    f.write(code)

print("VideoRoomScreen.dart overwritten successfully.")
