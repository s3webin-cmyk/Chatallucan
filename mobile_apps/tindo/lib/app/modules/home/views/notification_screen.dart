import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/home/controllers/NotificationController.dart';
import 'package:shimmer/shimmer.dart';

import '../../../data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({Key? key}) : super(key: key);

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  NotificationScreenController controller =
      Get.put(NotificationScreenController());

  @override
  void initState() {
    controller.notificationData();
    controller.markAsRead();
    // TODO: implement initState
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (notificationVisit.value == true) {
          Get.offAll(const MyApp());
        } else {
          Get.back();
        }
        return false;
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          elevation: 1,
          title: const Text(
            "Notifications",
            style: TextStyle(
                color: Colors.black, fontSize: 20, fontFamily: "abold"),
          ),
          backgroundColor: Colors.white,
          leading: IconButton(
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            onPressed: () {
              if (notificationVisit.value == true) {
                Get.offAll(const MyApp());
              } else {
                Get.back();
              }
            },
            icon: const Icon(Icons.arrow_back_outlined, color: Colors.black),
          ),
          actions: [
            SizedBox(
              height: 30,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  InkWell(
                    onTap: () {
                      controller.deleteNotification();
                    },
                    child: Text("Clear all",
                        style: TextStyle(
                            color: ThemeColor.pink,
                            fontSize: 14,
                            fontFamily: "amidum")),
                  ),
                  const SizedBox(
                    width: 20,
                  ),
                ],
              ),
            ),
          ],
        ),
        body: Obx(
          () => (controller.isloding.value)
              ? shimmer()
              : (controller.isDataNull.value)
                  ? Center(
                      child: AppMediaImage(AppImages.nodataImage,
                        height: 200,
                        width: 200,),
                    )
                  : NotificationListener<OverscrollIndicatorNotification>(
                      onNotification: (overscroll) {
                        overscroll.disallowIndicator();
                        return false;
                      },
                      child: CustomScrollView(
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                              child: Column(
                                children: [
                                  _topNotificationItem(
                                    icon: Icons.flash_on,
                                    color: Colors.orange,
                                    title: "Magic Live Announcements",
                                    subtitle: "Check out the latest live stream updates!",
                                    onTap: () {},
                                  ),
                                  const SizedBox(height: 15),
                                  _topNotificationItem(
                                    icon: Icons.local_activity,
                                    color: Colors.blue,
                                    title: "Activity Center",
                                    subtitle: "Rewards and events just for you",
                                    onTap: () {},
                                  ),
                                  const SizedBox(height: 20),
                                  const Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text("Recent Notifications", style: TextStyle(fontFamily: 'abold', fontSize: 18)),
                                  ),
                                  const SizedBox(height: 15),
                                ],
                              ),
                            ),
                          ),
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                return Padding(
                                  padding: const EdgeInsets.only(left: 15, right: 15, bottom: 25),
                                  child: GestureDetector(
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.start,
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        CircleAvatar(
                                          radius: 23,
                                          backgroundColor: ThemeColor.grayIcon,
                                          backgroundImage: (() {
                                            final img = (controller.notificationModel!.notification![index].profileImage ?? "").toString().trim();
                                            if (img.isEmpty || img == "null") return null;
                                            final resolved = Constant.resolveImage(img);
                                            return resolved.startsWith("http") ? NetworkImage(resolved) : null;
                                          })(),
                                          child: ((controller.notificationModel!.notification![index].profileImage ?? "").toString().trim().isEmpty ||
                                                  (controller.notificationModel!.notification![index].profileImage ?? "").toString().trim() == "null")
                                              ? const Icon(Icons.person, color: Colors.white)
                                              : null,
                                        ),
                                        const SizedBox(width: 15),
                                        SizedBox(
                                          width: 160,
                                          child: Column(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "${controller.notificationModel!.notification![index].name}",
                                                style: TextStyle(
                                                  fontFamily: 'amidum',
                                                  fontSize: 16.5,
                                                  color: ThemeColor.blackback,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              subTitle(index)
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        suffix(index),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              childCount: controller.notificationModel!.notification!.length,
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ),
    );
  }

  Shimmer shimmer() {
    return Shimmer.fromColors(
      highlightColor: ThemeColor.shimmerHighlight,
      baseColor: ThemeColor.shimmerBaseColor,
      child: ListView.separated(
        padding: const EdgeInsets.only(top: 10),
        shrinkWrap: true,
        //itemCount: following.length,
        itemCount: 8,
        separatorBuilder: (context, index) {
          return const SizedBox(
            height: 25,
          );
        },
        itemBuilder: (context, index) {
          return Padding(
            padding: const EdgeInsets.only(left: 15, right: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const CircleAvatar(
                  radius: 26,
                ),
                const SizedBox(
                  width: 15,
                ),
                Container(
                  color: Colors.red,
                  height: 25,
                  width: 150,
                ),
                const Spacer(),
                Container(
                  height: 34,
                  width: 94,
                  decoration: BoxDecoration(
                    color: Colors.red,
                    // color: ThemeColor.gre_alpha_20
                    //     .withOpacity(0.1),
                    borderRadius: BorderRadius.circular(50),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget suffix(int index) {
    return GetBuilder<NotificationScreenController>(
      builder: (controller) => (controller
                      .notificationModel!.notification![index].type ==
                  0 &&
              controller.notificationModel!.notification![index].friends ==
                  true)
          ? GestureDetector(
              onTap: () {
                controller.followRequest(index);
              },
              child: Container(
                height: 32,
                width: 88,
                decoration: BoxDecoration(
                  color: ThemeColor.greAlpha20,
                  borderRadius: BorderRadius.circular(50),
                ),
                alignment: Alignment.center,
                child: Text("Friends",
                    style: TextStyle(
                      color: ThemeColor.graylight,
                      fontSize: 14,
                      fontFamily: 'abold',
                    )),
              ),
            )
          : (controller.notificationModel!.notification![index].type == 0 &&
                  controller.notificationModel!.notification![index].friends ==
                      false)
              ? GestureDetector(
                  onTap: () {
                    controller.followRequest(index);
                  },
                  child: Container(
                    height: 32,
                    width: 88,
                    decoration: BoxDecoration(
                      color: ThemeColor.pink,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    alignment: Alignment.center,
                    child: Text("Follow",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: ThemeColor.white,
                            fontFamily: 'abold',
                            fontSize: 14)),
                  ),
                )
              : (controller.notificationModel!.notification![index].type == 1 ||
                      controller.notificationModel!.notification![index].type ==
                          3)
                  ? Container(
                      height: 60,
                      width: 60,
                      decoration: BoxDecoration(
                        color: ThemeColor.pink.withOpacity(0.4),
                        image: DecorationImage(
                            image: NetworkImage(
                                "${controller.notificationModel!.notification![index].postImage}"),
                            fit: BoxFit.cover),
                      ),
                    )
                  : (controller.notificationModel!.notification![index].type == 2)
                      ? (() {
                          final gImg = (controller.notificationModel!.notification![index].giftImage ?? "").toString().trim();
                          final resolved = gImg.isNotEmpty && gImg != "null" ? Constant.resolveImage(gImg) : "";
                          return Container(
                            height: 60,
                            width: 60,
                            decoration: BoxDecoration(
                              color: Colors.purple.shade50,
                              borderRadius: BorderRadius.circular(10),
                              image: resolved.startsWith("http")
                                  ? DecorationImage(image: NetworkImage(resolved), fit: BoxFit.cover)
                                  : null,
                            ),
                            child: resolved.startsWith("http")
                                ? null
                                : const Icon(Icons.card_giftcard, color: Color(0xFF7B3AF5), size: 28),
                          );
                        })()
                      : (controller.notificationModel!.notification![index].type == 4)
                          ? (() {
                              final img = (controller.notificationModel!.notification![index].image ?? "").toString().trim();
                              final resolved = img.isNotEmpty && img != "null" ? Constant.resolveImage(img) : "";
                              return Container(
                                height: 60,
                                width: 60,
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(10),
                                  image: resolved.startsWith("http")
                                      ? DecorationImage(image: NetworkImage(resolved), fit: BoxFit.cover)
                                      : null,
                                ),
                                child: resolved.startsWith("http")
                                    ? null
                                    : const Icon(Icons.notifications_active, color: Color(0xFFFF8F00), size: 28),
                              );
                            })()
                          : const Text(""),
    );
  }

  Text subTitle(int index) {
    final item = controller.notificationModel!.notification![index];
    final customMsg = (item.message != null && item.message.toString() != "false" && item.message!.trim().isNotEmpty)
        ? item.message!
        : "";
    return Text(
      (item.type == 0 && item.friends == true)
          ? "${item.name} followed you"
          : (item.type == 0 && item.friends == false)
              ? "You followed ${item.name}"
              : (item.type == 1)
                  ? "${item.name} liked your post"
                  : (item.type == 2)
                      ? (customMsg.isNotEmpty ? customMsg : "${item.name} sent you a gift!")
                      : (item.type == 3)
                          ? "${item.name} commented on your post"
                          : (item.type == 4)
                              ? (customMsg.isNotEmpty ? customMsg : "${item.title ?? 'Account Update'}")
                              : "",
      style: TextStyle(
          color: ThemeColor.grayIcon, fontSize: 12, fontFamily: "alight"),
    );
  }

  Widget _topNotificationItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontFamily: 'abold', fontSize: 16)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: ThemeColor.white54, fontSize: 13)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, size: 16, color: ThemeColor.white54),
          ],
        ),
      ),
    );
  }
}
