import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Models/ranking_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/ranking_controller.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LuxuryGiftSheet.dart';

class RankingView extends StatelessWidget {
  const RankingView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final RankingController controller = Get.put(RankingController());

    return Material(
      color: const Color(0xFF0F101A),
      child: DefaultTextStyle(
        style: const TextStyle(
          decoration: TextDecoration.none,
          color: Colors.white,
          fontFamily: 'amidum',
        ),
        child: DefaultTabController(
          length: 3,
          child: Column(
            children: [
              const SizedBox(height: 10),
              TabBar(
                isScrollable: false,
                indicatorSize: TabBarIndicatorSize.label,
                indicatorColor: ThemeColor.pink,
                dividerColor: Colors.transparent,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.white38,
                labelStyle: const TextStyle(
                  fontFamily: 'abold',
                  fontSize: 15,
                  decoration: TextDecoration.none,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontFamily: 'amidum',
                  fontSize: 15,
                  decoration: TextDecoration.none,
                ),
                tabs: const [
                  Tab(text: "Gifters"),
                  Tab(text: "Receivers"),
                  Tab(text: "Families"),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildLeaderboard(controller, "gifter"),
                    _buildLeaderboard(controller, "receiver"),
                    _buildLeaderboard(controller, "family"),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLeaderboard(RankingController controller, String type) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator(color: ThemeColor.pink));
      }

      List<RankingItem> list = [];
      if (type == "gifter") list = controller.gifterList;
      else if (type == "receiver") list = controller.receiverList;
      else if (type == "family") list = controller.familyList;

      if (list.isEmpty) {
        return const Center(
          child: Text(
            "No data found",
            style: TextStyle(color: Colors.white54, decoration: TextDecoration.none),
          ),
        );
      }

      final top3 = list.take(3).toList();
      final rest = list.skip(3).toList();

      return RefreshIndicator(
        color: ThemeColor.pink,
        onRefresh: () => controller.fetchAllRankings(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              const SizedBox(height: 30),
              _buildPodium(top3, type, controller),
              const SizedBox(height: 30),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rest.length,
                itemBuilder: (context, index) {
                  return _buildRankItem(rest[index], index + 4, type, controller);
                },
              ),
              const SizedBox(height: 100),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildPodium(List<RankingItem> top3, String type, RankingController controller) {
    RankingItem? first = top3.isNotEmpty ? top3[0] : null;
    RankingItem? second = top3.length > 1 ? top3[1] : null;
    RankingItem? third = top3.length > 2 ? top3[2] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (second != null) _podiumItem(second, 2, 70, type, controller),
          if (first != null) _podiumItem(first, 1, 95, type, controller),
          if (third != null) _podiumItem(third, 3, 70, type, controller),
        ],
      ),
    );
  }

  Widget _podiumItem(RankingItem item, int rank, double size, String type, RankingController controller) {
    Color medalColor = rank == 1
        ? const Color(0xFFFFD700)
        : rank == 2
            ? const Color(0xFFC0C0C0)
            : const Color(0xFFCD7F32);
    String img = (type == "family") ? (item.image ?? "") : (item.profileImage ?? "");

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _showRankingMemberSheet(item, rank, type, controller),
        child: Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: size + 10,
                  width: size + 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [medalColor, medalColor.withOpacity(0.5)]),
                  ),
                ),
                ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: _resolveImageStatic(img),
                    height: size,
                    width: size,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    errorWidget: (context, url, error) => const Icon(Icons.person, color: Colors.white54, size: 40),
                  ),
                ),
                Positioned(
                  bottom: -5,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: medalColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Text(
                      "$rank",
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 12,
                        fontFamily: 'abold',
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                )
              ],
            ),
            const SizedBox(height: 15),
            Text(
              item.name ?? "User",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontFamily: 'abold',
                decoration: TextDecoration.none,
              ),
            ),
            Text(
              _getValue(item, type),
              style: TextStyle(
                color: ThemeColor.pink,
                fontSize: 11,
                fontFamily: 'amidum',
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankItem(RankingItem item, int rank, String type, RankingController controller) {
    String img = (type == "family") ? (item.image ?? "") : (item.profileImage ?? "");
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _showRankingMemberSheet(item, rank, type, controller),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Text(
                "$rank",
                style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 16,
                  fontFamily: 'abold',
                  decoration: TextDecoration.none,
                ),
              ),
            ),
            ClipOval(
              child: CachedNetworkImage(
                imageUrl: _resolveImageStatic(img),
                height: 40,
                width: 40,
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                errorWidget: (context, url, error) => const Icon(Icons.person, color: Colors.white54),
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name ?? "User",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontFamily: 'abold',
                      decoration: TextDecoration.none,
                    ),
                  ),
                  Text(
                    _getValue(item, type),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ],
              ),
            ),
            if (type == "family")
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: ThemeColor.pink.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  "Lvl ${item.level ?? 1}",
                  style: TextStyle(
                    color: ThemeColor.pink,
                    fontSize: 10,
                    fontFamily: 'abold',
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            const Icon(Icons.card_giftcard_rounded, color: Colors.amberAccent, size: 18),
          ],
        ),
      ),
    );
  }

  void _showRankingMemberSheet(RankingItem item, int rank, String type, RankingController controller) {
    final bool isFamily = type == "family";
    final String targetUserId = isFamily ? (item.ownerId ?? "") : (item.id ?? "");
    final String displayName = isFamily
        ? (item.name ?? "Family")
        : (item.name ?? "User");
    final String rawUnique = isFamily
        ? (item.ownerUniqueId ?? item.uniqueId ?? "")
        : (item.uniqueId ?? "");
    final String numericId = formatNumericId(
      targetUserId.isNotEmpty ? targetUserId : (item.id ?? ""),
      preferredNumeric: rawUnique,
    );
    final String displayImg = _resolveImageStatic(
      isFamily ? (item.image ?? item.ownerProfileImage ?? "") : (item.profileImage ?? ""),
    );

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: const BoxDecoration(
          color: Color(0xFF17182B),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      ClipOval(
                        child: CachedNetworkImage(
                          imageUrl: displayImg,
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => Container(
                            width: 64,
                            height: 64,
                            color: Colors.white10,
                            child: const Icon(Icons.person, color: Colors.white54, size: 32),
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD700),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "#$rank",
                          style: const TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            decoration: TextDecoration.none,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (isFamily && (item.ownerName ?? "").isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              "Leader: ${item.ownerName}",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: numericId));
                            Fluttertoast.showToast(msg: "ID $numericId copied!");
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.amberAccent.withOpacity(0.4)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "ID: $numericId",
                                  style: const TextStyle(
                                    color: Colors.amberAccent,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    decoration: TextDecoration.none,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(Icons.copy_rounded, color: Colors.amberAccent, size: 14),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _getValue(item, type),
                          style: TextStyle(
                            color: ThemeColor.pink,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  if (targetUserId.isNotEmpty)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Get.back();
                          Get.to(() => SecondUserProfileView(userID: targetUserId));
                        },
                        icon: const Icon(Icons.person_outline, color: Colors.white, size: 18),
                        label: const Text(
                          "View Profile",
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  if (targetUserId.isNotEmpty) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (targetUserId.isEmpty) {
                          Fluttertoast.showToast(msg: "This family has no active recipient linked.");
                          return;
                        }
                        Get.back();
                        _openLeaderboardGiftSheet(
                          recipientId: targetUserId,
                          recipientName: isFamily ? (item.ownerName ?? displayName) : displayName,
                          recipientImage: displayImg,
                          controller: controller,
                        );
                      },
                      icon: const Icon(Icons.card_giftcard_rounded, color: Colors.white, size: 18),
                      label: const Text(
                        "Send Gift",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ThemeColor.pink,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      backgroundColor: Colors.transparent,
    );
  }

  void _openLeaderboardGiftSheet({
    required String recipientId,
    required String recipientName,
    required String recipientImage,
    required RankingController controller,
  }) {
    final prevDiamonds = userDiamond.value;
    final prevCoins = userCoins.value;
    final prevVipCoins = userVipCoins.value;
    final prevVipStars = userVipStars.value;

    Get.bottomSheet(
      LuxuryGiftSheet(
        hostName: recipientName,
        hostImage: recipientImage,
        hostId: recipientId,
        seats: const [],
        viewers: const [],
        allowRecipientSelection: false,
        onSendGift: (gift, chosenId, chosenName, chosenImg, multiplier) async {
          try {
            final res = await http.post(
              Uri.parse("${Constant.BASE_URL}user/sendGift"),
              headers: {
                "Content-Type": "application/json",
                "key": Constant.SECRET_KEY,
              },
              body: jsonEncode({
                "senderId": userID,
                "receiverId": chosenId,
                "giftName": gift.name,
                "giftImage": gift.image,
                "diamondCost": gift.diamondPrice,
                "currencyType": gift.selectedCurrency,
                "count": multiplier,
              }),
            );
            final data = jsonDecode(res.body);
            if (res.statusCode == 200 && data["status"] == true) {
              if (data["senderDiamond"] != null) {
                userDiamond.value = (data["senderDiamond"] as num).toInt();
              }
              if (data["senderCoin"] != null) {
                userCoins.value = (data["senderCoin"] as num).toInt();
              }
              if (data["senderVipCoin"] != null) {
                userVipCoins.value = (data["senderVipCoin"] as num).toInt();
              }
              if (data["senderVipStar"] != null) {
                userVipStars.value = (data["senderVipStar"] as num).toInt();
              }
              Fluttertoast.showToast(
                msg: "Sent ${gift.name} x$multiplier to $chosenName!",
                backgroundColor: Colors.green,
                textColor: Colors.white,
              );
              controller.fetchAllRankings();
            } else {
              userDiamond.value = prevDiamonds;
              userCoins.value = prevCoins;
              userVipCoins.value = prevVipCoins;
              userVipStars.value = prevVipStars;
              Fluttertoast.showToast(
                msg: data["message"] ?? "Failed to send gift",
                backgroundColor: Colors.redAccent,
                textColor: Colors.white,
              );
            }
          } catch (e) {
            userDiamond.value = prevDiamonds;
            userCoins.value = prevCoins;
            userVipCoins.value = prevVipCoins;
            userVipStars.value = prevVipStars;
            Fluttertoast.showToast(msg: "Gift error: $e");
          }
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  String _getValue(RankingItem item, String type) {
    if (type == "gifter") return "${item.spentCoin ?? 0} Stars";
    if (type == "receiver") return "${item.diamond ?? 0} AD Coins";
    return "${item.totalStars ?? 0} Stars";
  }

  static String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty) return "";
    if (url.startsWith('http')) return url;
    const base = "https://api.chatallucan.com/";
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }
}
