import re

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    video_content = f.read()

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart', 'r') as f:
    audio_content = f.read()

print("Audio Live Screen length:", len(audio_content))
print("Video Room Screen length:", len(video_content))
