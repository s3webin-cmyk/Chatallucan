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
          final item = activeBattles[index];
          final Map<String, dynamic> battle = item is Map
              ? Map<String, dynamic>.from(item)
              : <String, dynamic>{};
          final hostA = battle['hostA'] is Map
              ? Map<String, dynamic>.from(battle['hostA'] as Map)
              : null;
          final hostB = battle['hostB'] is Map
              ? Map<String, dynamic>.from(battle['hostB'] as Map)
              : null;
          final bool hasDualHosts = hostA != null && hostB != null;

          // Safely extract user information: support both legacy {hostA, hostB}
          // and flat LiveUser host schema from pkBattle/activeHosts.
          final Map<String, dynamic> hostAUser = hostA != null && hostA['userId'] is Map
              ? Map<String, dynamic>.from(hostA['userId'] as Map)
              : battle;
          final Map<String, dynamic> hostBUser = hostB != null && hostB['userId'] is Map
              ? Map<String, dynamic>.from(hostB['userId'] as Map)
              : const <String, dynamic>{};

          final String hostAId =
              (hostAUser['_id'] ?? hostAUser['userId'] ?? '').toString();
          final String aName =
              (hostAUser['name'] ?? (hasDualHosts ? 'Host A' : 'Live Host')).toString();
          final String aRawImage = (hostAUser['profileImage'] ?? '').toString();
          final String aImage = _resolveImage(aRawImage);

          final String bName = (hostBUser['name'] ?? 'Host B').toString();
          final String bImage = _resolveImage(hostBUser['profileImage']?.toString());

          final String channel = (hostA?['channel'] ?? battle['channel'] ?? '').toString();
          final String token = (hostA?['token'] ?? battle['token'] ?? '').toString();
          final String liveStreamingId =
              (hostA?['liveStreamingId'] ?? battle['liveStreamingId'] ?? channel).toString();
          final bool inBattle = battle['inBattle'] == true || hasDualHosts;

          return GestureDetector(
            onTap: () {
              Get.to(() => LiveStreamingScreen(
                token: token,
                channelName: channel,
                liveUserId: hostAId,
                clientRole: ClientRoleType.clientRoleAudience,
                liveStreamingId: liveStreamingId,
                liveUserName: aName,
                liveUserImage: aRawImage,
                mongoId: hostAId,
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
                      if (hasDualHosts)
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
                      child: Text(
                        inBattle ? "VS" : "PK",
                        style: const TextStyle(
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
                          if (hasDualHosts) ...[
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
