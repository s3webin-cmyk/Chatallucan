with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    v_lines = f.readlines()

def get_block(start_str, end_str=None, bracket_balance=False):
    in_block = False
    block = []
    brackets = 0
    for line in v_lines:
        if not in_block and start_str in line:
            in_block = True
            
        if in_block:
            block.append(line)
            if bracket_balance:
                brackets += line.count('{')
                brackets -= line.count('}')
                if brackets == 0 and len(block) > 1:
                    break
            elif end_str and end_str in line:
                break
    return "".join(block)

init_vid = get_block("void _initVideoPlayer(String url", bracket_balance=True)
pick_vid = get_block("Future<void> _pickVideo() async {", bracket_balance=True)
build_vid = get_block("Widget _buildVideoArea() {", bracket_balance=True)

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

# Inject methods
code = code.replace("  @override\n  void initState()", init_vid + "\n\n" + pick_vid + "\n\n  @override\n  void initState()")
code = code.replace("  Widget _buildTopHeader()", build_vid + "\n\n  Widget _buildTopHeader()")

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
