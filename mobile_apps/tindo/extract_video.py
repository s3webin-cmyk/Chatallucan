import re

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    old = f.read()

# Grab Video variables
v_vars = re.search(r'(VideoPlayerController\? _videoPlayerController;.*?bool _isVideoPaused = false;)', old, re.DOTALL)
if v_vars:
    with open('v_vars.txt', 'w') as f: f.write(v_vars.group(1))

# Grab init video
init = re.search(r'(void _initVideoPlayer\(String url.*?_isVideoPaused = false;\n    \}\n  \})', old, re.DOTALL)
if init:
    with open('v_init.txt', 'w') as f: f.write(init.group(1))

# Grab pick video
pick = re.search(r'(Future<void> _pickVideo\(\) async \{.*?\n    \}\n  \})', old, re.DOTALL)
if pick:
    with open('v_pick.txt', 'w') as f: f.write(pick.group(1))

# Grab build video area
# It starts with Widget _buildVideoArea and ends before Widget _buildRedChairSeat
bva = re.search(r'(Widget _buildVideoArea\(\) \{.*?)(?=\n\n  Widget _buildRedChairSeat)', old, re.DOTALL)
if bva:
    with open('v_bva.txt', 'w') as f: f.write(bva.group(1))

