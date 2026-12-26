import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/modules/pkBattle/controllers/pk_battle_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LiveStreamingScreen.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class PKBattlesView extends StatefulWidget {
  const PKBattlesView({Key? key}) : super(key: key);

  @override
  State<PKBattlesView> createState() => _PKBattlesViewState();
}

class _PKBattlesViewState extends State<PKBattlesView> {
  final PKBattleController _pkBattleController = Get.put(PKBattleController());
  List<dynamic> activeBattles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBattles();
  }

  Future<void> _fetchBattles() async {
    setState(() => isLoading = true);
    final battles = await _pkBattleController.getActiveBattles();
    if (mounted) {
      setState(() {
        activeBattles = battles;
        isLoading = false;
      });
    }
  }

  String _resolveImage(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) return "";
    if (imagePath.startsWith('http')) return imagePath;
    return '${Constant.BASE_URL}$imagePath';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator(color: ThemeColor.pink));
    }

    if (activeBattles.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchBattles,
        color: ThemeColor.pink,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: Get.height * 0.7,
            child: const Center(
              child: Text(
                "No active PK battles right now.\nCheck back later!",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchBattles,
      color: ThemeColor.pink,
      child: GridView.builder(
        padding: const EdgeInsets.all(10),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: activeBattles.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.8,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          final battle = activeBattles[index];
          final hostA = battle['hostA'];
          final hostB = battle['hostB'];

          // Safely extract user information
          final hostAUser = hostA != null && hostA['userId'] is Map ? hostA['userId'] : {};
          final hostBUser = hostB != null && hostB['userId'] is Map ? hostB['userId'] : {};

          final String aName = hostAUser['name'] ?? 'Host A';
          final String aImage = _resolveImage(hostAUser['profileImage']);
          final String bName = hostBUser['name'] ?? 'Host B';
          final String bImage = _resolveImage(hostBUser['profileImage']);
          
          return GestureDetector(
            onTap: () {
              final liveUserMock = {
                '_id': hostAUser['_id'],
                'name': aName,
                'profileImage': hostAUser['profileImage'],
                'channel': hostA['channel'] ?? '',
                'token': hostA['token'] ?? '',
                'agoraUID': 0,
              };
              
              Get.to(() => LiveStreamingScreen(
                token: liveUserMock['token'] ?? '',
                channelName: liveUserMock['channel'] ?? '',
                liveUserId: liveUserMock['_id'] ?? '',
                clientRole: ClientRoleType.clientRoleAudience,
                liveStreamingId: liveUserMock['channel'] ?? '',
                liveUserName: aName,
                liveUserImage: liveUserMock['profileImage'] ?? '',
                mongoId: liveUserMock['_id'] ?? '',
                userCoin: '0',
                followStatus: '0',
                isMultiLive: false,
              ));
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                color: ThemeColor.white10,
              ),
              clipBehavior: Clip.hardEdge,
              child: Stack(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: CachedNetworkImage(
                          imageUrl: aImage,
                          fit: BoxFit.cover,
                          height: double.infinity,
                          errorWidget: (c, u, e) => Container(color: Colors.grey),
                        ),
                      ),
                      Expanded(
                        child: CachedNetworkImage(
                          imageUrl: bImage,
                          fit: BoxFit.cover,
                          height: double.infinity,
                          errorWidget: (c, u, e) => Container(color: Colors.grey),
                        ),
                      ),
                    ],
                  ),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: ThemeColor.pink, width: 2),
                      ),
                      child: const Text(
                        "VS",
                        style: TextStyle(
                          color: ThemeColor.pink,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              aName,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              bName,
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                              textAlign: TextAlign.right,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
