import re
import sys

file_path = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/home/views/Live Streaming/AudioLiveScreen.dart'

with open(file_path, 'r') as f:
    content = f.read()

def replace_method(source, method_name, new_method_content):
    # Find method start
    pattern = r'^\s*(Widget|void|Future<void>|int|String|bool)\s+' + method_name + r'\s*\('
    match = re.search(pattern, source, re.MULTILINE)
    if not match:
        print(f"Could not find {method_name}")
        return source
        
    start_idx = match.start()
    
    # Find matching closing brace
    brace_count = 0
    in_method = False
    end_idx = -1
    
    for i in range(start_idx, len(source)):
        if source[i] == '{':
            in_method = True
            brace_count += 1
        elif source[i] == '}':
            brace_count -= 1
            if in_method and brace_count == 0:
                end_idx = i + 1
                break
                
    if end_idx == -1:
        print(f"Could not find end of {method_name}")
        return source
        
    return source[:start_idx] + new_method_content + source[end_idx:]

new_build = """  @override
  Widget build(BuildContext context) {
    if (view == 0) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    return WillPopScope(
      onWillPop: () async {
        _showExitRoomModal();
        return false;
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Container(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: roomSkinUrl.isNotEmpty 
                  ? NetworkImage(roomSkinUrl) as ImageProvider
                  : const AssetImage("assets/Images/bg_dj_club.jpg"),
              fit: BoxFit.cover,
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    // Top Bar (Image 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Left side: Host Info
                          GestureDetector(
                            onTap: () => _showHostProfileSheet(),
                            child: Row(
                              children: [
                                Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    CircleAvatar(
                                      radius: 22,
                                      backgroundImage: NetworkImage(hostImage.isEmpty ? "https://cdn.pixabay.com/photo/2015/10/05/22/37/blank-profile-picture-973460_1280.png" : hostImage),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(hostName, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                                    Text("ID:$hostID", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                  ],
                                ),
                                const SizedBox(width: 10),
                                // Gold Trophy Pill
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.4),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.emoji_events, color: Colors.amber, size: 14),
                                      const SizedBox(width: 4),
                                      Text("${thisLiveCoin.toInt()} >", style: const TextStyle(color: Colors.amber, fontSize: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          
                          // Right Side: Action Icons
                          Row(
                            children: [
                              _topIconButton(Icons.military_tech, Colors.amber, () {}),
                              const SizedBox(width: 5),
                              _topIconButton(Icons.book, Colors.orangeAccent, () {}),
                              const SizedBox(width: 5),
                              _topIconButton(Icons.share, Colors.white, () {}),
                              const SizedBox(width: 5),
                              _topIconButton(Icons.more_vert, Colors.white, () {}),
                              const SizedBox(width: 5),
                              _topIconButton(Icons.power_settings_new, Colors.white, _showExitRoomModal),
                            ],
                          ),
                        ],
                      ),
                    ),
                    
                    // Viewer count circle under top right
                    Align(
                      alignment: Alignment.topRight,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 15),
                        child: Container(
                          width: 30, height: 30,
                          decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), shape: BoxShape.circle),
                          child: Center(
                            child: Obx(() => Text("${liveStreamingController.viewerList.length}", style: const TextStyle(color: Colors.white, fontSize: 14))),
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // The Infinity 10-Seat Layout
                    _buildSeatsLayout(),
                    
                    const Spacer(),
                    
                    // Chat & Bottom Bar
                    _buildBottomArea(),
                  ],
                ),
                
                // Right Floating Action Column
                _buildRightFloatingColumn(),
                
                // PK & Gift Animations
                Obx(() => pkBattleController.isPkBattleActive.value ? const PKBattleWidget() : const SizedBox.shrink()),
                ...activeGiftAnimations.map((anim) => _GiftAnimationItem(
                  key: ValueKey(anim['id']), 
                  giftImage: anim['image'],
                  onComplete: () {
                    setState(() {
                      activeGiftAnimations.removeWhere((a) => a['id'] == anim['id']);
                    });
                  },
                )).toList(),
              ],
            ),
          ),
        ),
      ),
    );
  }
"""

new_build_seats = """  Widget _buildSeatsLayout() {
    int maxSeats = 10; // TODO: dynamically fetch up to 20
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Wrap(
        spacing: 15,
        runSpacing: 25,
        alignment: WrapAlignment.center,
        children: List.generate(maxSeats, (index) => _getSeat(index)),
      ),
    );
  }
"""

new_get_seat = """  Widget _getSeat(int index) {
    var seatUser;
    if (index < liveStreamingController.liveStreamingJoinUser.length) {
      seatUser = liveStreamingController.liveStreamingJoinUser[index];
    }
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 55,
              height: 55,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withOpacity(0.5),
                image: seatUser != null ? DecorationImage(
                  image: NetworkImage(seatUser['image'] != null && seatUser['image'].isNotEmpty 
                    ? (seatUser['image'].toString().startsWith('http') ? seatUser['image'] : '${Constant.BASE_URL}${seatUser['image']}')
                    : "https://cdn.pixabay.com/photo/2015/10/05/22/37/blank-profile-picture-973460_1280.png"),
                  fit: BoxFit.cover,
                ) : null,
              ),
              child: seatUser == null 
                  ? const Icon(Icons.mic_none, color: Colors.white54, size: 28) 
                  : null,
            ),
            if (index == 3)
              Positioned(
                top: -5,
                right: -10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
                  child: Column(
                    children: [
                      const Icon(Icons.sd_storage, color: Colors.black, size: 16),
                      Container(
                        color: Colors.red,
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: const Text("0/1500", style: TextStyle(color: Colors.white, fontSize: 8)),
                      )
                    ],
                  ),
                ),
              ),
            if (index == 7)
              Positioned(
                bottom: -5,
                right: -5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.mic, color: Colors.black, size: 12),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          seatUser != null ? seatUser['userName'].toString() : "${index + 1}",
          style: TextStyle(
            color: seatUser != null ? Colors.white : Colors.white54,
            fontSize: 12,
            fontWeight: seatUser != null ? FontWeight.bold : FontWeight.normal
          ),
        ),
      ],
    );
  }
"""

new_bottom_area = """  Widget _buildBottomArea() {
    return Column(
      children: [
        Container(
          height: 180,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _chatBubble("Welcome to Achat! Please respect each other and chat in a decent manner.", isSystem: true),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _chatBubble("Welcome everyone! Let's chat and have fun together!", isSystem: true)),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.purpleAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    child: const Text("Edit", style: TextStyle(color: Colors.white)),
                  )
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: _chatBubble("Share your room to others!", isSystem: false, color: Colors.amber)),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blueAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                    child: const Text("Share", style: TextStyle(color: Colors.white)),
                  )
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  _bottomIcon(Icons.volume_up, () {}),
                  const SizedBox(width: 15),
                  _bottomIcon(Icons.mic_off, () {}),
                  const SizedBox(width: 15),
                  _bottomIcon(Icons.emoji_emotions, () {}),
                  const SizedBox(width: 15),
                  _bottomIcon(Icons.chat_bubble_outline, () {}),
                ],
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Get.bottomSheet(barrierColor: Colors.transparent, isScrollControlled: true, giftsheet()),
                    child: Image.asset("assets/Images/IconsImage/gold_chest.jpg", width: 40, height: 40),
                  ),
                  const SizedBox(width: 15),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.monetization_on, color: Colors.amber, size: 30),
                      const Text("Recharge\\nBonus", textAlign: TextAlign.center, style: TextStyle(color: Colors.amber, fontSize: 8, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(width: 15),
                  _bottomIcon(Icons.grid_view, () {}),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _chatBubble(String text, {bool isSystem = false, Color color = Colors.tealAccent}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(text, style: TextStyle(color: color, fontSize: 13)),
    );
  }
"""

new_right_floating = """  Widget _buildRightFloatingColumn() {
    return Positioned(
      right: 10,
      bottom: 120,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Image.network("https://cdn-icons-png.flaticon.com/512/1000/1000305.png", width: 60, height: 60, color: Colors.amber),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(4)),
            child: const Text("1500/1500", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),
          Container(
            width: 50, height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: const DecorationImage(image: NetworkImage("https://cdn-icons-png.flaticon.com/512/3246/3246830.png"), fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 15),
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 45, height: 45,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                child: const Icon(Icons.chat, color: Colors.lightBlue),
              ),
              Positioned(
                top: -5, right: -5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  child: const Text("95", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
          const SizedBox(height: 15),
          Image.network("https://cdn-icons-png.flaticon.com/512/1000/1000305.png", width: 45, height: 45),
          const SizedBox(height: 15),
          Column(
            children: [
              const Icon(Icons.card_giftcard, color: Colors.orangeAccent, size: 40),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: Colors.orange, borderRadius: BorderRadius.circular(10)),
                child: const Text("GET", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            ],
          ),
          const SizedBox(height: 15),
          Container(
            width: 45, height: 45,
            decoration: const BoxDecoration(color: Colors.purpleAccent, shape: BoxShape.circle),
            child: const Icon(Icons.chair, color: Colors.white),
          ),
        ],
      ),
    );
  }
"""

new_bottom_icon = """  Widget _bottomIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, color: Colors.white, size: 30),
    );
  }
  
  Widget _topIconButton(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Icon(icon, color: color, size: 26),
    );
  }
"""

content = replace_method(content, "build", new_build)
content = replace_method(content, "_buildBottomOverlayArea", "")
content = replace_method(content, "_getSeat", new_get_seat)
content = replace_method(content, "_bottomIcon", new_bottom_icon)

class_end_idx = content.rfind('}')
if class_end_idx != -1:
    injections = "\n" + new_build_seats + "\n" + new_bottom_area + "\n" + new_right_floating + "\n"
    content = content[:class_end_idx] + injections + content[class_end_idx:]

with open(file_path, 'w') as f:
    f.write(content)

print("UI successfully injected.")