import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/createchat_topic_model.dart';
import 'package:chat_all_u_can/app/API_Services/create_chattopic_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/Message_Show.dart';

import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import '../../User_Profile/controllers/SecondUserProfileController.dart';
import '../../home/controllers/LiveStreaming_controller.dart';
import '../../home/views/VerificationTick.dart';
import '../../Coins/views/CurrencyTransferDialog.dart';
import '../../home/controllers/PartyController.dart';
import '../controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class ProfileDailog extends StatefulWidget {
  final String userId;
  final bool isBroadcaster;
  final bool isAdmin;
  final String? liveRoomId;
  final String? hostId;
  final VoidCallback? onKick;
  final VoidCallback? onBlock;

  const ProfileDailog({
    Key? key,
    required this.userId,
    this.isBroadcaster = false,
    this.isAdmin = false,
    this.liveRoomId,
    this.hostId,
    this.onKick,
    this.onBlock,
  }) : super(key: key);

  @override
  State<ProfileDailog> createState() => _ProfileDailogState();
}

class _ProfileDailogState extends State<ProfileDailog> {
  MyAppController myAppController = Get.put(MyAppController());
  SecondUserProfileController userProfileController =
      Get.put(SecondUserProfileController());
  LiveStreamingController liveStreamingController =
      Get.put(LiveStreamingController());
  var items = [
    ' x1',
    ' x5',
    'x10',
    'x15',
    'x20',
    'x25',
    'x30',
    'x35',
    'x40',
    'x45',
    'x50'
  ];
  String dropdownvalue = ' x1';
  String discription = "luv❤my❤friends👈 🌹🌹 this is discription ♥♥ 🎁🎁🎁 ";

  ///Chat Topic
  CreateChatTopicModel? chatTopicModel;
  bool _isTargetRoomAdmin = false;

  @override
  void initState() {
    super.initState();
    chatTopic(userID2: widget.userId);
    _checkRoomAdminStatus();
    setState(() {
      userProfileController.profileget(widget.userId);
    });
  }

  Future<void> _checkRoomAdminStatus() async {
    if (widget.liveRoomId == null) return;
    try {
      final res = await http.get(
        Uri.parse("${Constant.BASE_URL}liveUser/roomProfile?liveStreamingId=${widget.liveRoomId}"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["profile"] != null) {
          final admins = data["profile"]["admins"] as List<dynamic>? ?? [];
          if (mounted) {
            setState(() {
              _isTargetRoomAdmin = admins.map((a) => a.toString()).contains(widget.userId);
            });
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _toggleRoomAdmin(String targetName) async {
    if (widget.liveRoomId == null) return;
    final action = _isTargetRoomAdmin ? "remove" : "add";
    try {
      final res = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/assignRoomAdmin"),
        headers: {"Content-Type": "application/json", "key": Constant.SECRET_KEY},
        body: jsonEncode({
          "liveStreamingId": widget.liveRoomId,
          "hostId": userID,
          "targetUserId": widget.userId,
          "action": action,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true) {
          setState(() {
            _isTargetRoomAdmin = !_isTargetRoomAdmin;
          });
          try {
            if (Get.isRegistered<PartyController>()) {
              Get.find<PartyController>().fetchManagedAdmins();
            }
          } catch (_) {}
          Fluttertoast.showToast(
            msg: _isTargetRoomAdmin ? "$targetName is now a Room Admin" : "$targetName is no longer a Room Admin",
            backgroundColor: Colors.purple,
          );
        } else {
          Fluttertoast.showToast(
            msg: data["message"]?.toString() ?? "Unable to update room admin",
            backgroundColor: Colors.redAccent,
            toastLength: Toast.LENGTH_LONG,
          );
        }
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error assigning room admin: $e");
    }
  }

  /// Create Chat Topic
  Future chatTopic({required String userID2}) async {
    log("++++++++++++$userID2#############$userID");
    var data =
        await CreateChatTopicServices().createChatTopic(userId2: userID2);
    chatTopicModel = data;
    if (data!.status == true) {
      // isLoading.value = false;
      log("==========================******========${chatTopicModel!.chatTopic!.id.toString()}");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () => (userProfileController.isLoding.value)
          ? Center(
              child: CircularProgressIndicator(color: ThemeColor.pink),
            )
          : Container(
              height: 540,
              decoration: BoxDecoration(
                color: ThemeColor.blackback,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: DefaultTabController(
                length: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                  const SizedBox(
                    height: 8,
                  ),
                  Align(
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          height: 6,
                          width: 70,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(50),
                            color: ThemeColor.pink,
                          ),
                        ),
                        // Spacer(),
                        // Icon(
                        //   Icons.more_vert_outlined,
                        //   size: 28,
                        //   color: theme_Color.gray_icon,
                        // ),
                        // SizedBox(
                        //   width: 15,
                        // ),
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 5,
                  ),
                  const SizedBox(height: 15),
                  const TabBar(
                    indicatorColor: ThemeColor.pink,
                    labelColor: ThemeColor.pink,
                    unselectedLabelColor: Colors.white70,
                    tabs: [
                      Tab(text: "Info"),
                      Tab(text: "Badges"),
                      Tab(text: "Gifts"),
                      Tab(text: "Guardian"),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // TAB 1: INFO
                        SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 15),
                              Padding(
                    padding: const EdgeInsets.only(left: 15, right: 15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Colors.transparent,
                          backgroundImage: NetworkImage(
                            userProfileController.postData["userProfile"]
                                    ["profileImage"]
                                .toString(),
                          ),
                        ),
                        const SizedBox(
                          width: 20,
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  userProfileController.postData["userProfile"]
                                          ["name"]
                                      .toString(),
                                  style: TextStyle(
                                    color: ThemeColor.white,
                                    fontSize: 18,
                                    fontFamily: 'abold',
                                  ),
                                ),
                                VerificationTick(
                                  totalViews: userProfileController.postData["userProfile"]["totalViews"] ?? 0,
                                  size: 18,
                                ),
                              ],
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            Text(
                              userProfileController.postData["userProfile"]
                                      ["country"]
                                  .toString(),
                              style: TextStyle(
                                  color: ThemeColor.grayIcon.withOpacity(0.7),
                                  fontFamily: "amidum",
                                  fontSize: 15),
                            ),
                            const SizedBox(
                              height: 5,
                            ),
                            ConstrainedBox(
                              constraints: const BoxConstraints(
                                  maxHeight: 100, maxWidth: 200),
                              child: Text(
                                userProfileController.postData["userProfile"]
                                        ["bio"]
                                    .toString(),
                                style: TextStyle(
                                    color:
                                        ThemeColor.white.withOpacity(0.92),
                                    fontFamily: "amidum",
                                    fontSize: 15),
                              ),
                            )
                          ],
                        )
                      ],
                    ),
                  ),
                  const SizedBox(
                    height: 15,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 15, right: 15),
                    child: Container(
                      height: 90,
                      width: Get.width,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: ThemeColor.textGray.withOpacity(0.8),
                            width: 0.6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          GestureDetector(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  userProfileController.postData["userProfile"]
                                          ["diamond"]
                                      .toString(),
                                  style: TextStyle(
                                    fontFamily: 'abold',
                                    fontSize: 17,
                                    color: ThemeColor.white,
                                  ),
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AppMediaImage(AppImages.coinImages,
                                      color:
                                      ThemeColor.white.withOpacity(0.6),
                                      height: 10,
                                      width: 10,),
                                    Text(
                                      "Earned",
                                      style: TextStyle(
                                        fontFamily: 'amidum',
                                        fontSize: 13,
                                        color: ThemeColor.white
                                            .withOpacity(0.6),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Container(
                            height: 45,
                            width: 1,
                            color: ThemeColor.textGray.withOpacity(0.8),
                          ),
                          GestureDetector(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  userProfileController.postData["userProfile"]
                                          ["totalLike"]
                                      .toString(),
                                  style: TextStyle(
                                    fontFamily: 'abold',
                                    fontSize: 17,
                                    color: ThemeColor.white,
                                  ),
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Text(
                                  "   Like   ",
                                  style: TextStyle(
                                    fontFamily: 'amidum',
                                    fontSize: 13,
                                    color:
                                        ThemeColor.white.withOpacity(0.6),
                                  ),
                                )
                              ],
                            ),
                          ),
                          Container(
                            height: 45,
                            width: 1,
                            color: ThemeColor.textGray.withOpacity(0.8),
                          ),
                          GestureDetector(
                            //onTap: () => Get.to(FanScreen()),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  userProfileController.postData["userProfile"]
                                          ["followers"]
                                      .toString(),
                                  style: TextStyle(
                                    fontFamily: 'abold',
                                    fontSize: 17,
                                    color: ThemeColor.white,
                                  ),
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Text(
                                  "Followers",
                                  style: TextStyle(
                                    fontFamily: 'amidum',
                                    fontSize: 13,
                                    color:
                                        ThemeColor.white.withOpacity(0.6),
                                  ),
                                )
                              ],
                            ),
                          ),
                          Container(
                            height: 45,
                            width: 1,
                            color: ThemeColor.graylight,
                          ),
                          GestureDetector(
                            // onTap: () => Get.to(FollowingScreen()),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  userProfileController.postData["userProfile"]
                                          ["following"]
                                      .toString(),
                                  style: TextStyle(
                                    fontFamily: 'abold',
                                    fontSize: 17,
                                    color: ThemeColor.white,
                                  ),
                                ),
                                const SizedBox(
                                  height: 5,
                                ),
                                Text(
                                  "Following",
                                  style: TextStyle(
                                    fontFamily: 'amidum',
                                    fontSize: 13,
                                    color:
                                        ThemeColor.white.withOpacity(0.6),
                                  ),
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 15,
                  ),

                  ///last Follow ,and Message (Never show Follow on self)
                  if (widget.userId != userID)
                    Padding(
                    padding: const EdgeInsets.only(left: 15, right: 15),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Obx(
                          () => GestureDetector(
                              onTap: () {
                                //userProfileController.changevalue();
                                userProfileController.followRequest();
                              },
                              child: (userProfileController.isfollow.value)
                                  ? Container(
                                      alignment: Alignment.center,
                                      height: 55,
                                      width: Get.width / 1.7,
                                      decoration: BoxDecoration(
                                        color: ThemeColor.graylight,
                                        borderRadius: BorderRadius.circular(50),
                                      ),
                                      child: (userProfileController.indicater ==
                                              false)
                                          ? Text(
                                              "Unfollow",
                                              style: TextStyle(
                                                fontFamily: 'abold',
                                                fontSize: 16,
                                                color: ThemeColor.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            )
                                          : SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            ),
                                    )
                                  : Container(
                                      alignment: Alignment.center,
                                      height: 55,
                                      width: Get.width / 1.7,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(50),
                                        color: ThemeColor.pink,
                                      ),
                                      child: (userProfileController.indicater ==
                                              false)
                                          ? Text(
                                              "Follow",
                                              style: TextStyle(
                                                fontFamily: 'abold',
                                                fontSize: 16,
                                                color: ThemeColor.white,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            )
                                          : SizedBox(
                                              height: 20,
                                              width: 20,
                                              child: CircularProgressIndicator(
                                                color: Colors.white,
                                                strokeWidth: 2,
                                              ),
                                            ),
                                    )),
                        ),
                        GestureDetector(
                          onTap: () {
                            final topicId = chatTopicModel?.chatTopic?.id?.toString() ?? "";
                            if (topicId.isEmpty) {
                              Fluttertoast.showToast(msg: "Opening chat, please try again.");
                              return;
                            }
                            final userProf = userProfileController.postData?["userProfile"];
                            Get.to(() => MessageShow(
                              images: (userProf?["profileImage"] ?? "").toString(),
                              name: (userProf?["name"] ?? "User").toString(),
                              userId2: widget.userId,
                              chatRoomId: topicId,
                              senderId: userID,
                            ));
                          },
                          child: Container(
                            height: Get.height / 14.5,
                            width: Get.width / 7,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(100),
                              border: Border.all(color: ThemeColor.greAlpha20),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14.5),
                              child: Image.asset(
                                  "Images/Post_Screen/comment.png",
                                  color: Colors.white,
                                  fit: BoxFit.fill),
                            ),
                          ),
                        ),
                        if (widget.isBroadcaster && isMultiLiveActive && widget.userId != userID)
                          GestureDetector(
                            onTap: () {
                              final payload = {
                                "userId": widget.userId,
                                "name": userName,
                                "profileImage": userProfile.value,
                                if (widget.liveRoomId != null) "liveRoom": widget.liveRoomId,
                              };
                              bool emitted = false;
                              try {
                                liveSocket.emit("inviteSeat", payload);
                                emitted = true;
                              } catch (_) {}
                              if (!emitted) {
                                try {
                                  liveStreamingSocket.emit("inviteSeat", payload);
                                  emitted = true;
                                } catch (_) {}
                              }
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                Get.back();
                              }
                              Fluttertoast.showToast(
                                msg: emitted ? "Invitation sent to stage." : "Invite sent.",
                              );
                            },
                            child: Container(
                              height: Get.height / 14.5,
                              width: Get.width / 4,
                              decoration: BoxDecoration(
                                color: ThemeColor.pink,
                                borderRadius: BorderRadius.circular(100),
                              ),
                              child: const Center(
                                child: Text(
                                  "Invite",
                                  style: TextStyle(color: ThemeColor.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (widget.userId != userID) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFFFB300),
                                foregroundColor: Colors.black,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              icon: const Icon(Icons.monetization_on, color: Colors.black87, size: 18),
                              label: const Text(
                                "Send Coins",
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              onPressed: () {
                                String targetName = userProfileController.postData["userProfile"]?["name"]?.toString() ?? "User";
                                CurrencyTransferDialog.show(
                                  context: context,
                                  targetUserId: widget.userId,
                                  targetUserName: targetName,
                                  initialCurrency: 'coin',
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00E5FF),
                                foregroundColor: Colors.black,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(25),
                                ),
                              ),
                              icon: const Icon(Icons.diamond, color: Colors.black87, size: 18),
                              label: const Text(
                                "Send Diamonds",
                                style: TextStyle(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              onPressed: () {
                                String targetName = userProfileController.postData["userProfile"]?["name"]?.toString() ?? "User";
                                CurrencyTransferDialog.show(
                                  context: context,
                                  targetUserId: widget.userId,
                                  targetUserName: targetName,
                                  initialCurrency: 'diamond',
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (widget.userId != userID &&
                      widget.userId.toString().trim() != (widget.hostId ?? "").toString().trim() &&
                      (widget.isBroadcaster ||
                          widget.isAdmin ||
                          isAppAdmin.value ||
                          parseSafeBool(getstorage.read("isAppAdmin")))) ...[
                    const SizedBox(height: 10),
                    if ((widget.hostId != null && widget.hostId!.trim() == userID) ||
                        isAppAdmin.value ||
                        parseSafeBool(getstorage.read("isAppAdmin")))
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isTargetRoomAdmin ? const Color(0xFF311B92) : const Color(0xFF673AB7),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                            ),
                            icon: Icon(_isTargetRoomAdmin ? Icons.shield : Icons.shield_outlined, color: Colors.white, size: 16),
                            label: Text(
                              _isTargetRoomAdmin ? "Remove Room Admin" : "Set as Room Admin",
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            onPressed: () {
                              String targetName = userProfileController.postData["userProfile"]?["name"]?.toString() ?? "User";
                              _toggleRoomAdmin(targetName);
                            },
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      child: Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD32F2F),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                              ),
                              icon: const Icon(Icons.exit_to_app, color: Colors.white, size: 16),
                              label: const Text(
                                "Kick Out",
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              onPressed: () {
                                String targetName = userProfileController.postData["userProfile"]?["name"]?.toString() ?? "User";
                                Get.defaultDialog(
                                  title: "Kick User",
                                  titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                                  middleText: "Are you sure you want to kick $targetName from the room?",
                                  middleTextStyle: const TextStyle(color: Colors.white70),
                                  backgroundColor: const Color(0xFF1E1B2E),
                                  textConfirm: "Kick",
                                  textCancel: "Cancel",
                                  confirmTextColor: Colors.white,
                                  cancelTextColor: Colors.white70,
                                  buttonColor: Colors.red,
                                  onConfirm: () {
                                    Get.back(); // close confirm
                                    Get.back(); // close profile dialog
                                    if (widget.onKick != null) {
                                      widget.onKick!();
                                    } else if (widget.liveRoomId != null) {
                                      liveSocket.emit("kickUser", {
                                        "userId": widget.userId,
                                        "name": targetName,
                                        "liveRoom": widget.liveRoomId,
                                      });
                                    }
                                    Fluttertoast.showToast(msg: "$targetName kicked from room", backgroundColor: Colors.redAccent);
                                  },
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF212121),
                                foregroundColor: Colors.redAccent,
                                elevation: 0,
                                side: const BorderSide(color: Colors.redAccent, width: 1.2),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                              ),
                              icon: const Icon(Icons.block, color: Colors.redAccent, size: 16),
                              label: const Text(
                                "Block User",
                                style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              onPressed: () {
                                String targetName = userProfileController.postData["userProfile"]?["name"]?.toString() ?? "User";
                                Get.defaultDialog(
                                  title: "Block User",
                                  titleStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                                  middleText: "Are you sure you want to block $targetName and remove them from the room?",
                                  middleTextStyle: const TextStyle(color: Colors.white70),
                                  backgroundColor: const Color(0xFF1E1B2E),
                                  textConfirm: "Block & Kick",
                                  textCancel: "Cancel",
                                  confirmTextColor: Colors.white,
                                  cancelTextColor: Colors.white70,
                                  buttonColor: Colors.red[900],
                                  onConfirm: () async {
                                    Get.back(); // close confirm
                                    Get.back(); // close profile dialog
                                    if (widget.onBlock != null) {
                                      widget.onBlock!();
                                    }
                                    liveSocket.emit("blockUserFromRoom", {
                                      "userId": widget.userId,
                                      "hostId": userID,
                                      "name": targetName,
                                      "liveRoom": widget.liveRoomId,
                                    });
                                    try {
                                      await http.post(
                                        Uri.parse("${Constant.BASE_URL}block?from=$userID&to=${widget.userId}"),
                                        headers: {"key": Constant.SECRET_KEY},
                                      );
                                    } catch (_) {}
                                    Fluttertoast.showToast(msg: "$targetName blocked and removed", backgroundColor: Colors.redAccent);
                                  },
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 15),
                            ],
                          ),
                        ),
                        // TAB 2: BADGES
                        const Center(child: Text("Badges will appear here", style: TextStyle(color: Colors.white70))),
                        // TAB 3: GIFTS
                        const Center(child: Text("Gifts will appear here", style: TextStyle(color: Colors.white70))),
                        // TAB 4: GUARDIAN
                        const Center(child: Text("Guardian info will appear here", style: TextStyle(color: Colors.white70))),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
