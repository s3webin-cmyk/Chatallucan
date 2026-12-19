
import sys
content = open('lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart').read()
level = 0
start_idx = content.find('void _showViewerList(int? seatIndex)')
started = False
for i in range(start_idx, len(content)):
    char = content[i]
    if char == '{':
        level += 1
        started = True
    elif char == '}':
        level -= 1
    if started and level == 0:
        print('_showViewerList closes around line:', content[:i].count('\n') + 1)
        break

