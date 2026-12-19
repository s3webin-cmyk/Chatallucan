import re

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart', 'r') as f:
    code = f.read()

# Replace AudioLiveScreen with VideoRoomScreen
code = code.replace('AudioLiveScreen', 'VideoRoomScreen')
code = code.replace('_AudioLiveScreenState', '_VideoRoomScreenState')

# Add imports for video player
imports_to_add = """
import 'package:video_player/video_player.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
"""
code = code.replace("import 'package:agora_rtc_engine/rtc_engine.dart';", "import 'package:agora_rtc_engine/rtc_engine.dart';\n" + imports_to_add)

# Read the video-specific logic from the original VideoRoomScreen.dart
with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    old_video_code = f.read()

video_vars_match = re.search(r'(VideoPlayerController\? _videoPlayerController;.*?bool _isVideoPaused = false;)', old_video_code, re.DOTALL)
video_vars = video_vars_match.group(1) if video_vars_match else """
  VideoPlayerController? _videoPlayerController;
  bool _isVideoPaused = false;
"""

# Insert video variables
code = code.replace("final _users = <int>[];", "final _users = <int>[];\n" + video_vars)

# Extract video methods
init_video_match = re.search(r'(void _initVideoPlayer.*?_isVideoPaused = false;\n    }\n  })', old_video_code, re.DOTALL)
pick_video_match = re.search(r'(Future<void> _pickVideo\(\) async \{.*?\n  })', old_video_code, re.DOTALL)
build_video_area_match = re.search(r'(Widget _buildVideoArea\(\) \{.*?\n  })', old_video_code, re.DOTALL)

init_video = init_video_match.group(1) if init_video_match else ""
pick_video = pick_video_match.group(1) if pick_video_match else ""
build_video_area = build_video_area_match.group(1) if build_video_area_match else ""

# Wait, the regex for build_video_area_match might stop at the first '  }' which is not the end of the method.
# It's better to manually copy these methods or use better extraction.
