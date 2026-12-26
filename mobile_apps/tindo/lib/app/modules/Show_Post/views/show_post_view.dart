import 'dart:developer';
import 'dart:io';
import 'package:chat_all_u_can/app/modules/home/views/vertical_video_feed_view.dart' as chat_all_u_can_vertical;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:like_button/like_button.dart';
import 'package:lottie/lottie.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/show_post_controller.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/views/VideoEditorScreen.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/modules/User_Profile/views/user_profile_view.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:flutter_parsed_text/flutter_parsed_text.dart';
import 'package:video_player/video_player.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LuxuryGiftSheet.dart';

import '../../../API_Services/app_url.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import '../../home/views/Live Streaming/AudioLiveScreen.dart';
import '../../home/views/Live Streaming/VideoRoomScreen.dart';
import '../../home/views/Live Streaming/Live_UserScreen.dart';
import '../../home/views/Live Streaming/LiveStreamingScreen.dart';
import '../../home/views/Live Streaming/FakeLiveStreaming.dart';
import '../../User_Profile/views/second_user_profile.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../../My_App/controllers/my_app_controller.dart';
import '../../ai/widgets/ai_caption_display.dart';
import 'CommentScreen.dart';
import '../../home/views/VerificationTick.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class ShowPostView extends StatefulWidget {
  final bool hideAppBar;
  final int postType; // 0: For You, 2: Story Tab
  const ShowPostView({Key? key, this.hideAppBar = false, this.postType = 0}) : super(key: key);

  @override
  State<ShowPostView> createState() => _ShowPostViewState();
}

class _ShowPostViewState extends State<ShowPostView> with TickerProviderStateMixin {
  TextEditingController searchController = TextEditingController();
  ShowPostController showPostController = Get.isRegistered<ShowPostController>()
      ? Get.find<ShowPostController>()
      : Get.put(ShowPostController(), permanent: true);
  MyAppController myAppController = Get.isRegistered<MyAppController>()
      ? Get.find<MyAppController>()
      : Get.put(MyAppController(), permanent: true);
  BranchIOController branchIOController = Get.isRegistered<BranchIOController>()
      ? Get.find<BranchIOController>()
      : Get.put(BranchIOController(), permanent: true);

  String _resolveImage(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    showPostController.getPost(type: widget.postType);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.white,
      appBar: widget.hideAppBar ? null : AppBar(
        title: Text(widget.postType == 2 ? "Stories" : "For You",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontFamily: 'abold',
            )),
        actions: [
          GestureDetector(
            onTap: () {
              Get.bottomSheet(barrierColor: Colors.transparent, Container(
                height: 160,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.only(topRight: Radius.circular(22), topLeft: Radius.circular(22))),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(
                      height: 6,
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: Container(
                        height: 6,
                        width: 70,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(50),
                          color: ThemeColor.pink,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    const SizedBox(
                      height: 5,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 15, right: 15),
                      child: InkWell(
                        onTap: () => cameraImage(),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(
                                width: 10,
                              ),
                              SizedBox(
                                height: 26,
                                width: 26,
                                child: ImageIcon(const AssetImage("Images/Message/camera.png"), color: ThemeColor.blackback),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              Text(
                                "Take a photo",
                                style: TextStyle(fontFamily: 'amidum', fontSize: 15, color: ThemeColor.blackback),
                              )
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 10,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 15, right: 15),
                      child: InkWell(
                        onTap: () => pickImage(),
                        child: Container(
                          height: 50,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.white,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.start,
                            children: [
                              const SizedBox(
                                width: 10,
                              ),
                              SizedBox(
                                height: 26,
                                width: 26,
                                child: ImageIcon(
                                  const AssetImage("Images/Message/gallery2.png"),
                                  color: ThemeColor.blackback,
                                ),
                              ),
                              const SizedBox(
                                width: 10,
                              ),
                              Text(
                                "Choose from your file",
                                style: TextStyle(fontFamily: 'amidum', fontSize: 15, color: ThemeColor.blackback),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 15,
                    ),
                  ],
                ),
              ));
            },
            child: ImageIcon(const AssetImage("Images/Post_Screen/add.png"),
                // color: theme_Color.offwhite,
                color: ThemeColor.blackback,
                size: 28),
          ),
          const SizedBox(
            width: 15,
          ),
        ],
        elevation: 0,
      ),
      body: RefreshIndicator(
        color: ThemeColor.pink,
        onRefresh: () async {
          showPostController.getPost();
        },
        child: NotificationListener<OverscrollIndicatorNotification>(
          onNotification: (overscroll) {
            overscroll.disallowIndicator();
            return false;
          },
          child: GetBuilder<ShowPostController>(
            builder: (ShowPostController showPostController) => (showPostController.isLoding.value)
                ? Center(
                    child: CircularProgressIndicator(
                    color: ThemeColor.pink,
                  ))
                : (showPostController.notData.value || showPostController.postData.isEmpty)
                    ? SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: Get.height - 200,
                          width: Get.width,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                AppMediaImage(AppImages.nodataImage,
                                  height: 180,
                                  width: 180,),
                                const SizedBox(height: 20),
                                const Text(
                                  "No posts found for you yet.",
                                  style: TextStyle(color: ThemeColor.offwhite, fontSize: 16),
                                ),
                                const SizedBox(height: 15),
                                ElevatedButton(
                                  onPressed: () => showPostController.getPost(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: ThemeColor.pink,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                                  ),
                                  child: const Text("Tap to Retry", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: Stack(
                          children: [
                            GetBuilder<ShowPostController>(
                                builder: (controller) {
                                  // Access tab-specific data pool
                                  final allPosts = controller.typeSpecificData[widget.postType] ?? [];
                                  
                                   final filteredPosts = allPosts.where((post) {
                                     if (widget.postType == 0) {
                                       // For You: All Posts (Videos, Images, Live)
                                       return true;
                                     } else if (widget.postType == 2) {
                                       // Story Tab: Only Images and Text
                                       final String videoUrl = post["video"]?.toString().trim() ?? "";
                                       bool hasVideo = videoUrl.isNotEmpty && videoUrl != "null" && videoUrl != "undefined";
                                       bool isLive = post["isLive"] == true;
                                       return !hasVideo && !isLive;
                                     }
                                     return true;
                                   }).toList();

                                  if (filteredPosts.isEmpty) {
                                    log("ShowPostView: filteredPosts is empty for type ${widget.postType}");
                                    return SizedBox(
                                      height: Get.height * 0.5,
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.post_add, size: 60, color: ThemeColor.grayIcon.withOpacity(0.5)),
                                            const SizedBox(height: 12),
                                            Text(
                                              widget.postType == 2 ? "No stories found yet." : "No posts found in this section.",
                                              style: const TextStyle(color: Colors.white70, fontSize: 16)
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  return ListView.separated(
                                    cacheExtent: 500,
                                    physics: const NeverScrollableScrollPhysics(),
                                    separatorBuilder: (context, index) {
                                      return Divider(
                                        color: ThemeColor.graylight.withOpacity(0.3),
                                        thickness: 0.8,
                                      );
                                    },
                                    shrinkWrap: true,
                                    itemCount: filteredPosts.length,
                                    padding: const EdgeInsets.only(bottom: 10),
                                    itemBuilder: (context, index) {
                                      return postView(index, filteredPosts);
                                    },
                                  );
                                },
                              ),
                            Positioned(
                              top: Get.height / 3,
                              right: Get.width / 3.2,
                              child: Center(
                                child: GetBuilder<ShowPostController>(
                                  builder: (controller) => Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      (showPostController.giftshow.value)
                                          ? Image.network(
                                              "${Constant.BASE_URL}${showPostController.getGiftList[showPostController.selectedGiftIndex.value].image}",
                                              fit: BoxFit.cover,
                                              height: 150,
                                              width: 150,
                                            )
                                          : const SizedBox(),
                                      (showPostController.giftshow.value)
                                          ? Text(
                                              "x${showPostController.dropdownvalue.value}",
                                              style: TextStyle(fontFamily: "amidum", fontSize: 20, color: ThemeColor.white),
                                            )
                                          : const SizedBox(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ),
      ),
    );
  }

  ConstrainedBox postView(int index, List filteredPosts) {
    final currentPost = filteredPosts[index];
    // Use 'date' field or fall back to 'createdAt' (ISO 8601 format from API)
    String date = (currentPost["date"]?.toString().isNotEmpty == true
        ? currentPost["date"]?.toString()
        : currentPost["createdAt"]?.toString()) ?? "";
    String displayDate = "";
    try {
      final dt = DateTime.tryParse(date);
      if (dt != null) {
        displayDate = "${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}";
      } else {
        List<String> dateParts = date.split(", ");
        List datePartsList = dateParts.isNotEmpty ? dateParts[0].split("/") : [];
        if (datePartsList.length >= 3) {
          displayDate = "${datePartsList[1]}/${datePartsList[0]}/${datePartsList[2]}";
        }
      }
    } catch (_) {
      displayDate = "";
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 0,
      ),
      child: Container(
        width: Get.width,
        color: Colors.white, // Ensure solid background per post
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // --- Instagram Style Header ---
            Container(
              color: Colors.white, // Solid background to prevent bleed from above
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (currentPost["userId"].toString() == userID) {
                          Get.to(() => const UserProfileView());
                        } else {
                          Get.to(() => SecondUserProfileView(
                            userID: currentPost["userId"].toString(),
                          ));
                        }
                      },
                      child: Row(
                        children: [
                          Container(
                            height: 40,
                            width: 40,
                            clipBehavior: Clip.hardEdge,
                            decoration: const BoxDecoration(shape: BoxShape.circle),
                            child: _resolveImage(currentPost["profileImage"]?.toString()).isNotEmpty
                                ? CachedNetworkImage(
                                    placeholder: (context, url) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                    fit: BoxFit.cover,
                                    imageUrl: _resolveImage(currentPost["profileImage"].toString()),
                                    errorWidget: (context, url, error) => AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                                  )
                                : AppMediaImage(AppImages.profileImagePlaceHolder, fit: BoxFit.cover),
                          ).paddingOnly(right: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        (currentPost["name"] ?? "User").toString(),
                                        style: const TextStyle(
                                            fontFamily: 'abold',
                                            fontSize: 14.5,
                                            color: Colors.black),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                    VerificationTick(
                                      totalViews: currentPost["totalViews"] ?? 0,
                                      size: 14.5,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  displayDate,
                                  style: const TextStyle(
                                      fontFamily: 'amidum',
                                      fontSize: 12,
                                      color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () {
                      if (currentPost["userId"].toString() != userID) {
                        // ... Options Menu Logic ...
                        _showPostOptions(currentPost, index);
                      }
                    },
                    child: (currentPost["userId"].toString() == userID)
                        ? const SizedBox()
                        : Icon(
                            Icons.more_vert_outlined,
                            size: 24,
                            color: ThemeColor.grayIcon,
                          ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 5),

            // --- Content Layer (Live/Video/Image) ---
            ClipRRect(
              borderRadius: BorderRadius.circular(0), // Ensure clean bounds
              child: ColoredBox(
                color: Colors.white,
                child: GestureDetector(
                  onTap: () {
                     if (currentPost["isLive"] != true) {
                        Get.to(() => chat_all_u_can_vertical.VerticalVideoFeedView(initialIndex: index));
                     }
                  },
                  child: (currentPost["isLive"] == true)
                ? GestureDetector(
                    onTap: () async {
                      final verified18 = await AgeVerificationDialog.ensureVerified();
                      if (!verified18) return;
                      final userData = currentPost;
                      final String extractedUserId = (userData['userId'] is Map)
                          ? (userData['userId']['_id']?.toString() ?? '')
                          : (userData['userId']?.toString() ?? '');
                          
                      if (userData['isFake'] == true) {
                        Get.to(() => FakeLiveStreaming(
                              username: userData['name'] ?? 'User',
                              videourl: userData['video'] ?? '',
                              profileImage: userData['profileImage'] ?? '',
                              userCoin: "${userData['coin'] ?? 0}",
                              userId: extractedUserId,
                            ));
                      } else {
                        final String rToken = (userData['token'] ?? '').toString();
                        final String rChannel = (userData['channel'] ?? userData['liveStreamingId'] ?? userData['_id'] ?? '').toString();
                        final String rLiveId = (userData['liveStreamingId'] ?? userData['_id'] ?? '').toString();
                        final String rMongoId = (userData['_id'] ?? rLiveId).toString();
                        final ClientRoleType rRole = extractedUserId == userID ? ClientRoleType.clientRoleBroadcaster : ClientRoleType.clientRoleAudience;
                        final String? rTitle = (userData['roomName'] != null && userData['roomName'].toString().trim().isNotEmpty)
                            ? userData['roomName'].toString().trim()
                            : userData['roomTitle']?.toString();
                        final String? rNumber = userData['roomNumber']?.toString();

                        final bool isAudio = userData['isAudioLive'] == true || userData['type'] == 2;
                        final bool isVideoRoom = userData['isVideoRoom'] == true;
                        final bool isMulti = userData['isMultiLive'] == true || userData['type'] == 1;

                        if (isAudio) {
                          Get.to(() => AudioLiveScreen(
                            token: rToken,
                            liveRoomId: rLiveId,
                            channelName: rChannel,
                            liveHostId: extractedUserId,
                            clientRole: rRole,
                            mongoID: rMongoId,
                            liveHostName: userData['name']?.toString(),
                            liveHostImage: (userData['profileImage'] ?? userData['coverImage'])?.toString(),
                            backgroundSkin: userData['roomSkin']?.toString(),
                            roomTitle: rTitle,
                            roomNumber: rNumber,
                          ));
                        } else if (isVideoRoom) {
                          Get.to(() => VideoRoomScreen(
                            token: rToken,
                            liveRoomId: rLiveId,
                            channelName: rChannel,
                            liveHostId: extractedUserId,
                            clientRole: rRole,
                            mongoID: rMongoId,
                            liveHostName: userData['name']?.toString(),
                            liveHostImage: (userData['profileImage'] ?? userData['coverImage'])?.toString(),
                            roomTitle: rTitle,
                            roomNumber: rNumber,
                          ));
                        } else if (isMulti) {
                          Get.to(() => LiveUserScreen(
                            token: rToken,
                            liveRoomId: rLiveId,
                            channelName: rChannel,
                            liveHostId: extractedUserId,
                            clientRole: rRole,
                            mongoID: rMongoId,
                            isMultiLive: true,
                            liveHostName: userData['name']?.toString(),
                            liveHostImage: (userData['profileImage'] ?? userData['coverImage'])?.toString(),
                            backgroundSkin: userData['roomSkin']?.toString(),
                            roomTitle: rTitle,
                            roomNumber: rNumber,
                          ));
                        } else {
                          Get.to(() => LiveStreamingScreen(
                            token: rToken,
                            channelName: rChannel,
                            liveUserId: extractedUserId,
                            clientRole: rRole,
                            liveStreamingId: rLiveId,
                            liveUserName: userData['name'] ?? 'User',
                            liveUserImage: userData['profileImage'] ?? '',
                            mongoId: rMongoId,
                            userCoin: '${userData['coin'] ?? 0}',
                            followStatus: '0',
                            isMultiLive: isMulti,
                            isAudioLive: isAudio,
                          ));
                        }
                      }
                    },
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: 350, maxHeight: 500, maxWidth: Get.width, minWidth: Get.width),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: _resolveImage(currentPost["coverImage"] ?? currentPost["profileImage"]).isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: _resolveImage(currentPost["coverImage"] ?? currentPost["profileImage"]),
                                    fit: BoxFit.cover,
                                    placeholder: (c, u) => const ColoredBox(color: Color(0xFF0D0D2B)),
                                    errorWidget: (c, u, e) => const ColoredBox(color: Color(0xFF0D0D2B)),
                                  )
                                : const ColoredBox(color: Color(0xFF0D0D2B)),
                          ),
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.black.withOpacity(0.4), Colors.transparent, Colors.black.withOpacity(0.7)],
                                ),
                              ),
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: ThemeColor.pink,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [BoxShadow(color: ThemeColor.pink.withOpacity(0.5), blurRadius: 10)],
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                                      const SizedBox(width: 8),
                                      Text(
                                        currentPost["liveType"]?.toString().toUpperCase() ?? "JOIN LIVE",
                                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.4), blurRadius: 8)],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.circle, color: Colors.white, size: 8),
                                      SizedBox(width: 5),
                                      Text("LIVE", style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            bottom: 20,
                            left: 20,
                            child: Row(
                              children: [
                                const Icon(Icons.remove_red_eye_outlined, color: Colors.white70, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  "${(() {
                                    if (currentPost['view'] is List) {
                                      return (currentPost['view'] as List).length;
                                    } else if (currentPost['view'] is num) {
                                      return (currentPost['view'] as num).toInt();
                                    } else if (currentPost['view'] != null) {
                                      return int.tryParse(currentPost['view'].toString()) ?? 0;
                                    }
                                    return 0;
                                  })()} watching",
                                  style: const TextStyle(color: Colors.white, fontSize: 14),
                                ),
                                const SizedBox(width: 15),
                                AppMediaImage(AppImages.coinImages, height: 16),
                                const SizedBox(width: 4),
                                Text("${currentPost['coin'] ?? 0}",
                                    style: const TextStyle(color: Colors.white, fontSize: 14)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : (currentPost["video"] != null && currentPost["video"] != "" && currentPost["video"].toString() != "null")
                    ? Container(
                        color: Colors.black,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: 350, maxHeight: 500, maxWidth: Get.width, minWidth: Get.width),
                          child: PostVideoPlayer(
                            videoUrl: currentPost["video"].toString(),
                            thumbnailUrl: _resolveImage(currentPost["postImage"]?.toString()),
                            postId: currentPost["_id"]?.toString(),
                          ),
                        ),
                      )
                    : (() {
                        final String postImgStr = currentPost["postImage"]?.toString() ?? "";
                        final bool hasPostImage = postImgStr.isNotEmpty && postImgStr != "null";
                        if (!hasPostImage) return const SizedBox.shrink();

                        return GestureDetector(
                          onTap: () {
                              Get.to(() => chat_all_u_can_vertical.VerticalVideoFeedView(initialIndex: index));
                          },
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minHeight: 350, maxHeight: 500, maxWidth: Get.width, minWidth: Get.width),
                            child: CachedNetworkImage(
                              fit: BoxFit.cover,
                              filterQuality: FilterQuality.low,
                              imageUrl: _resolveImage(postImgStr),
                              placeholder: (context, url) =>
                                  Center(child: Image.asset(AppImages.postImagePlaceHolder, color: ThemeColor.white24, height: 170)),
                              errorWidget: (context, string, dynamic) =>
                                  Center(child: Icon(Icons.image_not_supported_outlined, color: ThemeColor.white38, size: 64)),
                            ),
                          ),
                        );
                      })(),
                ), // close GestureDetector
              ), // close ColoredBox
            ),
            if (isAICaptionActive && currentPost["aiCaption"] != null && currentPost["aiCaption"].toString().isNotEmpty)
              AICaptionDisplay(caption: currentPost["aiCaption"].toString()),
            Padding(
              padding: const EdgeInsets.only(
                top: 10,
                right: 10,
                left: 10,
                bottom: 15,
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 5,
                  ),
                  LikeButton(
                    isLiked: currentPost['isLike'],
                    size: 25,
                    circleColor: CircleColor(start: ThemeColor.pink, end: ThemeColor.pinklight),
                    bubblesColor: BubblesColor(
                      dotPrimaryColor: ThemeColor.pink,
                      dotSecondaryColor: ThemeColor.pinklight,
                    ),
                    onTap: (isLiked) async {
                      showPostController.sendLike(index, currentPost['_id']);
                      return !isLiked;
                    },
                    likeBuilder: (isLike) {
                      return (currentPost['isLike'])
                          ? SizedBox(
                              height: 35,
                              width: 35,
                              child: ImageIcon(
                                const AssetImage(
                                  "Images/Post_Screen/love_fill.png",
                                ),
                                 color: ThemeColor.pink,
                                size: 35,
                              ),
                            )
                          : SizedBox(
                              height: 35,
                              width: 35,
                              child: ImageIcon(
                                const AssetImage(
                                  "Images/Post_Screen/love.png",
                                ),
                                color: Colors.black87,
                                size: 35,
                              ),
                            );
                    },
                  ),
                  const SizedBox(
                    width: 15,
                  ),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (context) => DraggableScrollableSheet(
                          initialChildSize: 0.7,
                          maxChildSize: 0.9,
                          minChildSize: 0.4,
                          builder: (context, scrollController) => ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                            child: CommentScreen(
                              postID: currentPost["_id"].toString(),
                              index: index,
                              postScreenType: 0,
                              scrollController: scrollController,
                            ),
                          ),
                        ),
                      );
                    },
                    child: const SizedBox(
                      height: 28,
                      width: 28,
                      child: ImageIcon(
                        AssetImage(
                          "Images/Post_Screen/comment.png",
                        ),
                        //color: Color(0xffA7A7B3),
                        color: Colors.black87,
                        size: 23,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 20,
                  ),
                  GestureDetector(
                    onTap: () {
                      branchIOController.imageURL.value = currentPost["postImage"].toString();
                      branchIOController.initDeepLinkDataPost(
                          shareType: 2,
                          userId: currentPost["userId"].toString(),
                          postId: currentPost["_id"].toString());
                      branchIOController.generateLink();
                    },
                    child: const SizedBox(
                      height: 28.5,
                      width: 28.5,
                      child: ImageIcon(
                        AssetImage("Images/Post_Screen/share_post.png"),
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  const Spacer(),
                  (currentPost["userId"].toString() == userID)
                      ? const SizedBox()
                      : GestureDetector(
                          onTap: () {
                            Get.bottomSheet(
                              LuxuryGiftSheet(
                                hostName: currentPost["name"]?.toString() ?? "Creator",
                                hostImage: currentPost["userImage"]?.toString() ?? "",
                                hostId: currentPost["userId"]?.toString() ?? "",
                                seats: const [],
                                onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                                  int totalCost = gift.diamondPrice * multiplier;
                                  if (userDiamond.value >= totalCost) {
                                    userDiamond.value -= totalCost;
                                    getstorage.write("UserDiamond", userDiamond.value);
                                    showPostController.sendGift(
                                      giftId: gift.id,
                                      postId: currentPost["_id"].toString(),
                                      index: index,
                                      coin: totalCost,
                                    );
                                    Get.back();
                                    Fluttertoast.showToast(msg: "Sent ${gift.name} (x$multiplier) to ${currentPost['name']}! 💎");
                                  } else {
                                    Fluttertoast.showToast(msg: "Insufficient Diamonds", backgroundColor: Colors.red, textColor: Colors.white);
                                  }
                                },
                              ),
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                            );
                          },
                          child: const SizedBox(
                            height: 28,
                            width: 28,
                            child: ImageIcon(
                              AssetImage("Images/new_dis/gift.png"),
                              color: Colors.black87,
                            ),
                          ),
                        ),
                  const SizedBox(
                    width: 5,
                  ),
                ],
              ),
            ),
            // --- Instagram Style Footer ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Like Count
                  Text(
                    "${currentPost['like'] ?? 0} likes",
                    style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'abold'),
                  ),
                  const SizedBox(height: 6),
                  
                  // Username & Description
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(color: Colors.black87, fontSize: 14),
                      children: [
                        TextSpan(
                          text: "${currentPost['name'] ?? 'User'} ",
                          style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'abold'),
                        ),
                        TextSpan(
                          text: currentPost['description'].toString(),
                          style: const TextStyle(fontFamily: 'amidum'),
                        ),
                      ],
                    ),
                  ),
                  
                  // View all comments
                  if ((currentPost['comment'] ?? 0) > 0) ...[
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (context) => DraggableScrollableSheet(
                            initialChildSize: 0.7,
                            maxChildSize: 0.9,
                            minChildSize: 0.4,
                            builder: (context, scrollController) => ClipRRect(
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                              child: CommentScreen(
                                postID: currentPost["_id"].toString(),
                                index: index,
                                postScreenType: 0,
                                scrollController: scrollController,
                              ),
                            ),
                          ),
                        );
                      },
                      child: Text(
                        "View all ${currentPost['comment']} comments",
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ),
                  ],
                  
                  // Date
                  const SizedBox(height: 4),
                  Text(
                    displayDate, // already calculated at top of postView
                    style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPostOptions(Map currentPost, int index) {
    Get.bottomSheet(
      barrierColor: Colors.transparent,
      Container(
        height: 180,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(20),
            topLeft: Radius.circular(20),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        child: Column(
          children: [
            Container(
              height: 5,
              width: 50,
              decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
            ),
            const SizedBox(height: 25),
            GestureDetector(
              onTap: () {
                showPostController.blockRequest(blockUser: currentPost["userId"].toString());
              },
              child: Row(
                children: [
                   Image.asset("Images/Post_Screen/blocked.png", height: 24, width: 24, color: ThemeColor.blackback),
                   const SizedBox(width: 20),
                   const Text("Block User", style: TextStyle(color: Colors.black, fontSize: 18, fontFamily: 'amidum')),
                ],
              ),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () {
                Get.back();
                _showReportSheet(currentPost);
              },
              child: Row(
                children: [
                   Image.asset("Images/Post_Screen/megaphone.png", height: 24, width: 24, color: ThemeColor.blackback),
                   const SizedBox(width: 20),
                   const Text("Report Post", style: TextStyle(color: Colors.black, fontSize: 18, fontFamily: 'amidum')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showReportSheet(Map currentPost) {
    Get.bottomSheet(
      barrierColor: Colors.transparent,
      Container(
        height: 500,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(topRight: Radius.circular(20), topLeft: Radius.circular(20)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Text("Report ${currentPost['name']}", style: const TextStyle(color: Colors.black, fontSize: 18, fontFamily: 'abold')),
            const SizedBox(height: 20),
            Expanded(
              child: GetBuilder<ShowPostController>(
                builder: (c) => ListView(
                  children: [
                    _reportOption("Sexual Content", SingingCharacter.sexualContent, 0),
                    _reportOption("Violent Content", SingingCharacter.ViolentContent, 1),
                    _reportOption("Child Abuse", SingingCharacter.childAbuse, 2),
                    _reportOption("Spam", SingingCharacter.Spam, 3),
                    _reportOption("Other", SingingCharacter.Other, 4),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: GestureDetector(
                onTap: () {
                  showPostController.sendReport(
                    postID: currentPost["_id"].toString(),
                    postimage: currentPost["postImage"].toString()
                  );
                },
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(color: ThemeColor.pink, borderRadius: BorderRadius.circular(25)),
                  alignment: Alignment.center,
                  child: const Text("Submit", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reportOption(String title, SingingCharacter value, int index) {
    return ListTile(
      title: Text(title),
      leading: Radio<SingingCharacter>(
        value: value,
        groupValue: showPostController.character,
        activeColor: ThemeColor.pink,
        onChanged: (v) => showPostController.reportRedio(v, index),
      ),
    );
  }

  StatefulBuilder giftsheet(int index) {
    return StatefulBuilder(
      builder: (context, setState1) => Container(
        height: Get.height * 0.58,
        decoration: const BoxDecoration(
          color: ThemeColor.blackback,
          borderRadius: BorderRadius.only(topRight: Radius.circular(25), topLeft: Radius.circular(25)),
        ),
        child: Padding(
          padding: const EdgeInsets.only(
            top: 10,
          ),
          child: Column(
            children: [
              const SizedBox(
                height: 3,
              ),
              Container(
                height: 6,
                width: 50,
                decoration: BoxDecoration(color: ThemeColor.pink, borderRadius: const BorderRadius.all(Radius.circular(10))),
              ),
              const SizedBox(
                height: 6,
              ),
              Container(
                height: 40,
                width: Get.width,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    50,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Obx(() => Row(
                              children: [
                                AppMediaImage(AppImages.coinImages, height: 22),
                                const SizedBox(width: 8),
                                Text(
                                  "${userCoins.value} Stars",
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                              ],
                            )),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          myAppController.changeTabIndex(4);
                          Get.back();
                        },
                        child: Container(
                          height: 27,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                              border: Border.all(color: ThemeColor.pink, width: 1), borderRadius: BorderRadius.circular(100)),
                          alignment: Alignment.center,
                          child: const Text(
                            "+ Get Stars",
                            style: TextStyle(fontFamily: 'amidum', color: Colors.white, fontSize: 12.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Divider(color: ThemeColor.white10, thickness: 1),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: NotificationListener<OverscrollIndicatorNotification>(
                  onNotification: (notification) {
                    notification.disallowIndicator();
                    return false;
                  },
                  child: SingleChildScrollView(
                    child: SizedBox(
                      child: Obx(() => (showPostController.giftLoading.value)
                          ? Center(
                              child: CircularProgressIndicator(color: ThemeColor.pink),
                            )
                          : sticker()),
                    ),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
                decoration: const BoxDecoration(
                  color: ThemeColor.blackback,
                  border: Border(top: BorderSide(color: ThemeColor.white10)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Obx(() => Row(
                                children: [
                                  AppMediaImage(AppImages.coinImages, height: 24),
                                  const SizedBox(width: 8),
                                  Text(
                                    "${userCoins.value} Stars",
                                    style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              )),
                        ),
                        Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: ThemeColor.white10,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: ThemeColor.pink.withOpacity(0.5)),
                          ),
                          child: Obx(() => DropdownButton<int>(
                                value: showPostController.dropdownvalue.value,
                                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 20),
                                elevation: 16,
                                underline: const SizedBox(),
                                dropdownColor: ThemeColor.blackback,
                                items: showPostController.items.map((int value) {
                                  return DropdownMenuItem<int>(
                                    value: value,
                                    child: Text(" x$value", style: const TextStyle(color: Colors.white, fontSize: 16)),
                                  );
                                }).toList(),
                                onChanged: (int? newValue) {
                                  showPostController.dropdownvalue.value = newValue!;
                                },
                              )),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    GestureDetector(
                      onTap: () {
                        int i = showPostController.selectedGiftIndex.value;
                        int totalCost = showPostController.getGiftList[i].coin!.toInt() * showPostController.dropdownvalue.value;
                        if (userCoins.value >= totalCost) {
                          userCoins.value -= totalCost;
                          getstorage.write("UserCoins", userCoins.value);
                          showPostController.sendGift(
                              giftId: showPostController.getGiftList[i].id.toString(),
                              postId: showPostController.postData[index]["_id"].toString(),
                              index: index,
                              coin: totalCost);
                          showPostController.setGift();
                          Get.back();
                        } else {
                          Fluttertoast.showToast(msg: "Insufficient Stars", backgroundColor: ThemeColor.pink, textColor: Colors.white);
                        }
                      },
                      child: Container(
                        height: 52,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [ThemeColor.pink, ThemeColor.purple]),
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        alignment: Alignment.center,
                        child: const Text("Send Gift", style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    SizedBox(height: MediaQuery.of(Get.context!).padding.bottom + 10),
                  ],
                ),
              ),
              const SizedBox(
                height: 10,
              ),
            ],
          ),
        ),
      ),
    );
  }

  GridView sticker() {
    return GridView.builder(
      scrollDirection: Axis.vertical,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(left: 5, right: 5),
      shrinkWrap: true,
      itemCount: showPostController.getGiftList.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 100,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (BuildContext context, i) {
        return InkWell(
          onTap: () {
            showPostController.selectedGiftIndex.value = i;
          },
          child: Obx(
            () => Container(
              height: 78,
              decoration: (showPostController.selectedGiftIndex.value == i)
                  ? BoxDecoration(
                      color: ThemeColor.graymidum,
                      borderRadius: const BorderRadius.all(Radius.circular(12)),
                      border: Border.all(
                        color: ThemeColor.pink,
                      ),
                    )
                  : const BoxDecoration(color: Colors.transparent),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 55,
                    height: 55,
                    child: CachedNetworkImage(
                        imageUrl: () {
                          String url = showPostController.getGiftList[i].image?.toString() ?? "";
                          if (url.isEmpty) return "";
                          if (url.startsWith('http')) return url;
                          final base = Constant.BASE_URL;
                          return base.endsWith('/') ? base + url : '$base/$url';
                        }(),
                        fit: BoxFit.contain,
                        placeholder: (context, url) => const CircularProgressIndicator(color: ThemeColor.pink, strokeWidth: 2),
                        errorWidget: (context, url, error) => const Icon(Icons.error_outline, color: ThemeColor.pink)),
                  ),
                  const SizedBox(
                    height: 6,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: 11,
                        width: 11,
                        child: AppMediaImage(AppImages.coinImages),
                      ),
                      const SizedBox(
                        width: 4,
                      ),
                      Text(showPostController.getGiftList[i].coin.toString(),
                          style: const TextStyle(fontFamily: 'amidum', fontSize: 11.5, color: Colors.white)),
                    ],
                  )
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future cameraImage() async {
    try {
      final imagepike = await ImagePicker().pickImage(source: ImageSource.camera);
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      showPostController.proImage = imageTeam;
      Get.back();
      Get.bottomSheet(barrierColor: Colors.transparent, 
        isDismissible: false,
        Container(
          height: 500,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(topRight: Radius.circular(22), topLeft: Radius.circular(22)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(
                  height: 10,
                ),
                Align(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(),
                      GestureDetector(
                        onTap: () {
                          Get.back();
                        },
                        child: Container(
                          height: 30,
                          width: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            color: ThemeColor.blackback.withOpacity(0.08),
                          ),
                          child: Icon(Icons.close, color: ThemeColor.blackback.withOpacity(0.8)),
                        ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 12,
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(
                      height: 18,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: Container(
                        height: 200,
                        width: Get.width,
                        decoration: BoxDecoration(
                          color: ThemeColor.greAlpha20.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(13),
                          image: DecorationImage(
                            image: FileImage(showPostController.proImage!),
                            fit: BoxFit.fitHeight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 15,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: TextFormField(
                        controller: showPostController.discription,
                        minLines: 2,
                        maxLines: 4,
                        cursorColor: ThemeColor.blackback,
                        decoration: InputDecoration(
                          hintStyle: TextStyle(
                            color: ThemeColor.grayIcon,
                            fontFamily: "amidum",
                            fontSize: 18,
                          ),
                          hintText: "What's new?",
                          focusedErrorBorder:
                              OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          disabledBorder:
                              OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          fillColor: ThemeColor.greAlpha20.withOpacity(0.1),
                          filled: true,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 15,
                    ),
                    GestureDetector(
                      onTap: () async {
                        showPostController.send();
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20, right: 20),
                        child: Container(
                          height: 50,
                          width: Get.width,
                          decoration: BoxDecoration(
                            color: ThemeColor.pink,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          alignment: Alignment.center,
                          child: Obx(
                            () => (showPostController.postLoding.value)
                                ? Center(
                                    child: CircularProgressIndicator(color: ThemeColor.pink),
                                  )
                                : Text("Post", style: TextStyle(color: ThemeColor.white, fontSize: 18, fontFamily: 'abold')),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      );
    } on PlatformException catch (e) {
      log("$e");
    }
  }

  Future pickImage() async {
    try {
      final imagepike = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      showPostController.proImage = imageTeam;
      Get.back();
      Get.bottomSheet(barrierColor: Colors.transparent, 
        isDismissible: false,
        Container(
          height: 500,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: const BorderRadius.only(topRight: Radius.circular(22), topLeft: Radius.circular(22)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(
                  height: 10,
                ),
                Align(
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Spacer(),
                      // Container(
                      //   height: 6,
                      //   width: 70,
                      //   decoration: BoxDecoration(
                      //     borderRadius: BorderRadius.circular(50),
                      //     color: theme_Color.pink,
                      //   ),
                      // ),
                      // Spacer(),
                      GestureDetector(
                        onTap: () {
                          Get.back();
                        },
                        child: Container(
                          height: 30,
                          width: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(100),
                            color: ThemeColor.blackback.withOpacity(0.08),
                          ),
                          child: Icon(Icons.close, color: ThemeColor.blackback.withOpacity(0.8)),
                        ),
                      ),
                      const SizedBox(
                        width: 20,
                      ),
                    ],
                  ),
                ),
                const SizedBox(
                  height: 12,
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(
                      height: 18,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: Container(
                        height: 200,
                        width: Get.width,
                        decoration: BoxDecoration(
                          color: ThemeColor.greAlpha20.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(13),
                          image: DecorationImage(
                            image: FileImage(showPostController.proImage!),
                            fit: BoxFit.fitHeight,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 15,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 20, right: 20),
                      child: TextFormField(
                        minLines: 2,
                        maxLines: 4,
                        controller: showPostController.discription,
                        cursorColor: ThemeColor.blackback,
                        decoration: InputDecoration(
                          hintStyle: TextStyle(
                            color: ThemeColor.grayIcon,
                            fontFamily: "amidum",
                            fontSize: 18,
                          ),
                          hintText: "What's new?",
                          focusedErrorBorder:
                              OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          disabledBorder:
                              OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                          fillColor: ThemeColor.greAlpha20.withOpacity(0.1),
                          filled: true,
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 15,
                    ),
                    GestureDetector(
                      onTap: () async {
                        showPostController.send();
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(left: 20, right: 20),
                        child: Container(
                          height: 50,
                          width: Get.width,
                          decoration: BoxDecoration(
                            color: ThemeColor.pink,
                            borderRadius: BorderRadius.circular(100),
                          ),
                          alignment: Alignment.center,
                          child: Obx(
                            () => (showPostController.postLoding.value)
                                ? Center(
                                    child: CircularProgressIndicator(color: ThemeColor.pink),
                                  )
                                : Text("Post", style: TextStyle(color: ThemeColor.white, fontSize: 18, fontFamily: 'abold')),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(
                      height: 20,
                    ),
                  ],
                )
              ],
            ),
          ),
        ),
      );
    } on PlatformException catch (e) {
      log("fail$e");
    }
  }
}

class PostVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final String? thumbnailUrl;
  final String? postId;
  const PostVideoPlayer({Key? key, required this.videoUrl, this.thumbnailUrl, this.postId}) : super(key: key);

  @override
  _PostVideoPlayerState createState() => _PostVideoPlayerState();
}

class _PostVideoPlayerState extends State<PostVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isPlaying = false;
  bool _initialized = false;
  bool _tapped = false;

  @override
  void initState() {
    super.initState();
    _initializeController();
  }

  void _initializeController() {
    try {
      String finalUrl = widget.videoUrl;
      if (finalUrl.isEmpty || finalUrl == "null") return;
      
      if (!finalUrl.startsWith("http")) {
        String baseUrlClean = Constant.BASE_URL.endsWith("/") 
            ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
            : Constant.BASE_URL;
        String pathClean = finalUrl.startsWith("/") ? finalUrl : "/$finalUrl";
        finalUrl = baseUrlClean + pathClean;
      }
      
      _controller = VideoPlayerController.network(finalUrl)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _initialized = true;
            });
            _controller!.setVolume(0.0); // Mute initially so it doesn't play sound on load
            _controller!.setLooping(true);
          }
        }).catchError((e) {
          log("Video pre-initialization error: $e");
        });
    } catch (e) {
      log("Video pre-initialization sync error: $e");
    }
  }

  void _startVideo() {
    if (_tapped) return;
    if (_initialized && _controller != null) {
      setState(() {
        _tapped = true;
        _isPlaying = true;
      });
      _controller!.setVolume(1.0); // Unmute on play
      _controller!.play();
      _incrementView();
      return;
    }
    
    setState(() { _tapped = true; });
    try {
      String finalUrl = widget.videoUrl;
      if (finalUrl.isEmpty || finalUrl == "null") {
        setState(() { _tapped = false; });
        return;
      }
      if (!finalUrl.startsWith("http")) {
        String baseUrlClean = Constant.BASE_URL.endsWith("/") 
            ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
            : Constant.BASE_URL;
        String pathClean = finalUrl.startsWith("/") ? finalUrl : "/$finalUrl";
        finalUrl = baseUrlClean + pathClean;
      }
      
      _controller = VideoPlayerController.network(finalUrl)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _initialized = true;
              _isPlaying = true;
            });
            _controller!.setVolume(1.0);
            _controller!.setLooping(true);
            _controller!.play();
            
            // Increment views on backend
            _incrementView();
          }
        }).catchError((e) {
          log("Video playback error: $e");
          if (mounted) setState(() { _tapped = false; });
        });
    } catch (e) {
      log("Video player start sync error: $e");
      if (mounted) setState(() { _tapped = false; });
    }
  }

  Future<void> _incrementView() async {
    if (widget.postId == null) return;
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/") 
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1) 
          : Constant.BASE_URL;
      final response = await http.post(
        Uri.parse("$baseUrlClean/post/incrementViews?postId=${widget.postId}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        log("View incremented for ${widget.postId}");
      }
    } catch (e) {
      log("Error incrementing view: $e");
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_initialized && _controller != null) {
      return GestureDetector(
        onTap: () {
          setState(() {
            _isPlaying = !_isPlaying;
            if (_isPlaying) {
              _controller!.setVolume(1.0);
              _controller!.play();
              _incrementView();
            } else {
              _controller!.pause();
            }
          });
        },
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(child: ColoredBox(color: Colors.black)), // prevent grey bleed
            SizedBox.expand(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width,
                  height: _controller!.value.size.height,
                  child: VideoPlayer(_controller!),
                ),
              ),
            ),
            if (!_isPlaying)
              Container(
                decoration: BoxDecoration(
                  color: ThemeColor.black45,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(8),
                child: const Icon(Icons.play_arrow_rounded, size: 64, color: Colors.white),
              ),
          ],
        ),
      );
    }

    if (_tapped) {
      // Video loading after tap
      return Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: ColoredBox(color: Colors.black)), // prevent grey bleed
          if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty && widget.thumbnailUrl != "null")
            CachedNetworkImage(
              imageUrl: widget.thumbnailUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (c, u) => Container(color: Colors.black),
              errorWidget: (c, u, e) => Container(color: Colors.black),
            ),
          const CircularProgressIndicator(color: ThemeColor.pink),
        ],
      );
    }

    // Show thumbnail with play button (default until tapped/initialized)
    return GestureDetector(
      onTap: _startVideo,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(child: ColoredBox(color: Colors.black)), // prevent grey bleed
          if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty && widget.thumbnailUrl != "null")
            CachedNetworkImage(
              imageUrl: widget.thumbnailUrl!,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              placeholder: (c, u) => Container(color: Colors.black),
              errorWidget: (c, u, e) => Container(color: ThemeColor.black12),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: Colors.black,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.purple.withOpacity(0.3), Colors.blue.withOpacity(0.3)],
                ),
              ),
              child: const Center(child: Icon(Icons.videocam, color: ThemeColor.white24, size: 50)),
            ),
          Container(
            decoration: BoxDecoration(
              color: ThemeColor.black45,
              shape: BoxShape.circle,
            ),
            padding: const EdgeInsets.all(8),
            child: const Icon(Icons.play_arrow_rounded, size: 64, color: Colors.white),
          ),
          Positioned(
            bottom: 10,
            right: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: ThemeColor.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam, color: ThemeColor.offwhite, size: 14),
                  SizedBox(width: 4),
                  Text("Video", style: TextStyle(color: ThemeColor.offwhite, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

