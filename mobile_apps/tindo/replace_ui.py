import re

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'r') as f:
    v_code = f.read()

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart', 'r') as f:
    a_code = f.read()

# Grab chat list and chat bubbles from AudioLiveScreen
chat_methods = re.search(r'(Widget _buildChatList\(\) \{.*?\n  \n  Widget _chatBubble\(HostComment comment\) \{.*?\n  \})', a_code, re.DOTALL)

# Grab intimacy tracker and pk tracker
pk_methods = re.search(r'(Widget _buildPKBattleTracker\(\) \{.*?\n  Widget _buildIntimacyTracker\(\) \{.*?\n  \})', a_code, re.DOTALL)

# Grab floating icons methods
icon_methods = re.search(r'(Widget _floatingRightIcon\(IconData icon.*?\n  \})', a_code, re.DOTALL)
icon_custom = re.search(r'(Widget _floatingRightIconCustom.*?\}\n  \})', a_code, re.DOTALL)

# Add these missing methods before the end of the class
if chat_methods: v_code = v_code.replace("}\n", chat_methods.group(1) + "\n}\n", 1)
if pk_methods: v_code = v_code.replace("}\n", pk_methods.group(1) + "\n}\n", 1)
if icon_methods: v_code = v_code.replace("}\n", icon_methods.group(1) + "\n}\n", 1)
if icon_custom: v_code = v_code.replace("}\n", icon_custom.group(1) + "\n}\n", 1)

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/VideoRoomScreen.dart', 'w') as f:
    f.write(v_code)
