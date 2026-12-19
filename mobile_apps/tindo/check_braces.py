
import sys
content = open('lib/app/modules/home/views/Live Streaming/LiveStreamingScreen.dart').read()
level = 0
for i, char in enumerate(content):
    if char == '{': level += 1
    elif char == '}': level -= 1
print('Final brace level:', level)

