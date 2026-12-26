import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/home_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioLiveScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/AudioStreamingScreen.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class BlindDateListScreen extends StatefulWidget {
  const BlindDateListScreen({Key? key}) : super(key: key);

  @override
  State<BlindDateListScreen> createState() => _BlindDateListScreenState();
}

class _BlindDateListScreenState extends State<BlindDateListScreen> {
  final HomeController homeController = Get.put(HomeController());

  @override
  void initState() {
    super.initState();
    homeController.thumbList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          _buildRoomList(),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 220.0,
      floating: false,
      pinned: true,
      backgroundColor: Colors.purple.shade900,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Get.back(),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.share, color: Colors.white),
          onPressed: () {},
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            AppMediaImage(
              'Images/Home/banner.jpg',
              fit: BoxFit.cover,
              fallback: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.purple.shade900, Colors.pink.shade800],
                  ),
                ),
              ),
            ),
            // Gradient overlay
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.black.withOpacity(0.5),
                  ],
                ),
              ),
            ),
            // Title text effect at bottom
            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: Center(
                child: Text(
                  "Blind Pick",
                  style: TextStyle(
                    fontFamily: 'pacifico',
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.pinkAccent.shade100,
                    shadows: [
                      Shadow(color: Colors.white, blurRadius: 4, offset: const Offset(0, 0)),
                      Shadow(color: Colors.pink.shade900, blurRadius: 10, offset: const Offset(2, 2)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomList() {
    return Obx(() {
      var allRooms = homeController.userThumbListModel.value?.user ?? [];
      var filtered = allRooms.where((room) => room.video == 'false').toList();
      
      if (homeController.isLoading.value) {
        return const SliverFillRemaining(
          child: Center(child: CircularProgressIndicator(color: Colors.pinkAccent)),
        );
      }
      
      if (filtered.isEmpty) {
        return const SliverFillRemaining(
          child: Center(child: Text("No Blind Pick rooms available right now.")),
        );
      }

      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              return _buildRoomCard(filtered[index]);
            },
            childCount: filtered.length,
          ),
        ),
      );
    });
  }

  Widget _buildRoomCard(dynamic room) {
    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.shade100.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        clipBehavior: Clip.hardEdge,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image Section
            Stack(
              children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CachedNetworkImage(
                    imageUrl: Constant.resolveImage(room.coverImage ?? room.profileImage ?? ''),
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey.shade200),
                    errorWidget: (context, url, error) => Container(color: Colors.grey.shade300, child: const Icon(Icons.person, size: 50, color: Colors.grey)),
                  ),
                ),
                // Badge: Blind date
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Text("Blind Pick", style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ),
                // Badge: Live Now
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: const [
                        Icon(Icons.circle, color: Colors.greenAccent, size: 10),
                        SizedBox(width: 4),
                        Text("Live Now", style: TextStyle(color: Colors.greenAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            // Info Section
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Room Title
                        Row(
                          children: [
                            Text(
                              "Blind Pick room",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(width: 5),
                            const Icon(Icons.favorite, color: Colors.pinkAccent, size: 16),
                          ],
                        ),
                        const SizedBox(height: 5),
                        // Host details
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundImage: CachedNetworkImageProvider(Constant.resolveImage(room.profileImage ?? '')),
                            ),
                            const SizedBox(width: 8),
                            Text(room.name, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  // Live Button
                  ElevatedButton.icon(
                    onPressed: () => _joinRoom(room),
                    icon: const Icon(Icons.bar_chart, size: 18),
                    label: const Text("Live"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _joinRoom(dynamic room) {
    if (room.isFake == true) {
      // Fake room joining not fully supported here, but handle just in case
      return;
    }
    
    Get.to(() => AudioLiveScreen(
      token: room.token,
      liveRoomId: room.liveStreamingId,
      channelName: room.channel,
      liveHostId: room.userId,
      clientRole: ClientRoleType.clientRoleAudience,
      mongoID: room.id,
      liveHostName: room.name,
      liveHostImage: room.image,
    ));
  }
}