import 'dart:developer';
import 'dart:convert';
import 'package:http/http.dart' as http;

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/Model/Message_Sceen_Model/DummyChatModel.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/record_button.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/my_app_controller.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/my_app_view.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../controllers/messageShow_controller.dart';
import 'CoustomeWidget/receiver_message_bubble.dart';
import 'CoustomeWidget/sender_message_bubble.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/ChatSettingsScreen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/custom/AvatarFrameWidget.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LuxuryGiftSheet.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LuxuryEmojiSheet.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class MessageShow extends StatefulWidget {
  final String images;
  final String name;
  final String userId2;
  final String chatRoomId;
  final String senderId;

  const MessageShow({
    Key? key,
    required this.images,
    required this.name,
    required this.userId2,
    required this.chatRoomId,
    required this.senderId,
  }) : super(key: key);

  @override
  State<MessageShow> createState() => _MessageShowState();
}

class _MessageShowState extends State<MessageShow> with SingleTickerProviderStateMixin {
  MessageShowController messageShowController = Get.put(MessageShowController());
  MyAppController myAppController = Get.put(MyAppController());

  FocusNode focusNode = FocusNode();

  int _targetAge = 22;
  String _targetGender = "female";
  int _targetDiamond = 0;
  int _targetLevel = 1;
  String _targetFrame = "";
  String _targetChatBubble = "";

  ///Voice Message ///
  late AnimationController animationController;
  io.Socket? _chatSocket;
  final Set<String> _seenMessageKeys = {};
  String _lastSentMessage = "";
  DateTime? _lastSentAt;
  bool _isSendingText = false;

  @override
  void initState() {
    // RESET CONTROLLER STATE FIRST
    messageShowController.clearState();
    messageShowController.onFileUploaded = (int messageType, String mediaUrl, String? serverMsgId) {
      if (serverMsgId != null && serverMsgId.isNotEmpty) {
        _seenMessageKeys.add("id:$serverMsgId");
      }
      _appendDateMarker(DateFormat.yMd().format(DateTime.now()), "");
      setMessage(
        date: DateFormat.jm().format(DateTime.now()),
        message: mediaUrl,
        messageType: messageType,
        senderId: widget.senderId,
      );
    };

    connect();
    messageShowController.topicId = widget.chatRoomId;
    messageShowController.oldChat(topicId: widget.chatRoomId);
    messageShowController.fetchGiftlist(); // Load gifts when chat opens
    _fetchTargetUserProfile();

    animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    super.initState();
  }

  Map<String, String> _authHeaders({bool json = false}) {
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    return {
      "key": Constant.SECRET_KEY,
      if (json) "Content-Type": "application/json",
      if (token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  Future<void> _fetchTargetUserProfile() async {
    if (widget.userId2.isEmpty) return;
    final loginId = userID.isNotEmpty ? userID : widget.senderId;
    if (loginId.isEmpty) return;
    try {
      final uri = Uri.parse("${Constant.BASE_URL}${Constant.userProfileUrl}").replace(
        queryParameters: {"loginUserId": loginId, "profileUserId": widget.userId2},
      );
      final res = await http.get(
        uri,
        headers: _authHeaders(),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final u = data["userProfile"] ?? data["user"];
        if (data["status"] == true && u is Map && mounted) {
          setState(() {
            _targetAge = num.tryParse("${u["age"] ?? ""}")?.toInt() ?? (20 + (widget.userId2.hashCode.abs() % 8));
            _targetGender = (u["gender"] ?? "female").toString().toLowerCase();
            _targetDiamond = num.tryParse("${u["totalGiftEarnings"] ?? u["diamond"] ?? 0}")?.toInt() ?? 0;
            _targetLevel = num.tryParse("${u["level"] ?? 1}")?.toInt() ?? 1;
            _targetFrame = (u["currentFrame"] ?? "").toString();
            _targetChatBubble = (u["chatBubble"] ?? "").toString();
          });
        }
      }
    } catch (e) {
      log("Error fetching target profile in chat: $e");
    }
  }

  @override
  void dispose() {
    log("Disposing MessageShow View...");
    messageShowController.onFileUploaded = null;
    try {
      _chatSocket?.off("chat");
      _chatSocket?.off("chatSeen");
      _chatSocket?.off("chatRoomJoined");
      _chatSocket?.disconnect();
      _chatSocket?.dispose();
      _chatSocket = null;
    } catch (_) {}
    focusNode.dispose();
    animationController.dispose();
    Get.delete<MessageShowController>(); // FORCE CLEANUP ON CLOSE
    super.dispose();
  }

  void _appendDateMarker(String datePart0, String dateStr) {
    final now = DateTime.now();
    final yesterday = now.subtract(const Duration(days: 1));
    final nowDate = DateFormat.yMd().format(now);
    final previousDate = DateFormat.yMd().format(yesterday);

    if (nowDate == datePart0 || dateStr.contains(nowDate)) {
      messageShowController.dateYt.add("Today");
    } else if (previousDate == datePart0 || dateStr.contains(previousDate)) {
      messageShowController.dateYt.add("Yesterday");
    } else {
      messageShowController.dateYt.add(datePart0.isNotEmpty ? datePart0 : "Recently");
    }

    if (messageShowController.position.isEmpty) {
      messageShowController.position.add(1);
    } else if (messageShowController.dateYt.last ==
        messageShowController.dateYt[messageShowController.dateYt.length - 2]) {
      messageShowController.position.add(0);
    } else {
      messageShowController.position.add(1);
    }
  }

  void connect() {
    if (widget.chatRoomId.isEmpty || widget.chatRoomId == "undefined" || widget.chatRoomId == "null") {
      log("Connection cancelled: Invalid chatRoomId [${widget.chatRoomId}]");
      return;
    }
    log("Connecting to Socket with Room: ${widget.chatRoomId}");
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .enableForceNew()
        .setQuery({
          "chatRoom": widget.chatRoomId,
          if (widget.senderId.isNotEmpty) "globalRoom": widget.senderId,
        });
    if (token.isNotEmpty) {
      builder
          .setAuth({'token': token})
          .setExtraHeaders({'Authorization': 'Bearer $token'});
    }
    _chatSocket = io.io(Constant.BASE_URL, builder.build());
    _chatSocket!.off("chat");
    _chatSocket!.off("chatSeen");
    _chatSocket!.on("chatSeen", (data) {
      if (data is! Map) return;
      final topicId = (data["topicId"] ?? "").toString().trim();
      final seenBy = (data["seenBy"] ?? "").toString().trim();
      if (topicId == widget.chatRoomId && seenBy != widget.senderId) {
        messageShowController.markAllOutgoingAsSeen();
        if (mounted) setState(() {});
      }
    });
    _chatSocket!.on("chat", (msg) {
      log("Socket Message Received: $msg");
      if (msg is! Map) {
        final errText = msg?.toString().trim() ?? "";
        if (errText.isNotEmpty) {
          Fluttertoast.showToast(msg: errText, backgroundColor: Colors.redAccent, textColor: Colors.white);
        }
        return;
      }
      if (msg["topicId"] != null && msg["topicId"].toString() != widget.chatRoomId) {
        return;
      }

      try {
        final String msgId = msg["_id"]?.toString() ?? "";
        final String clientMsgId = msg["clientMsgId"]?.toString() ?? "";
        final String rawMessage = msg["message"]?.toString() ?? "";
        final String senderId = msg["senderId"]?.toString() ?? "";
        final int msgType = num.tryParse("${msg["messageType"] ?? 0}")?.toInt() ?? 0;

        if (clientMsgId.isNotEmpty && _seenMessageKeys.contains("c:$clientMsgId")) {
          return;
        }
        if (msgId.isNotEmpty && _seenMessageKeys.contains("id:$msgId")) {
          return;
        }
        if (clientMsgId.isNotEmpty) _seenMessageKeys.add("c:$clientMsgId");
        if (msgId.isNotEmpty) _seenMessageKeys.add("id:$msgId");

        String dateStr = msg["date"]?.toString() ?? "";
        String finalTime = "00:00 AM";
        String datePart0 = "";

        if (dateStr.contains(", ")) {
          List<String> dateParts = dateStr.split(", ");
          datePart0 = dateParts[0];
          List<String> time = dateParts[1].split(":");
          if (time.length >= 2) {
            List<String> pmdate = [];
            if (time.length > 2) {
              pmdate = time[2].split(" ");
            } else {
              pmdate = ["", "AM"]; // Fallback
            }
            String ampm = pmdate.length > 1 ? pmdate[1] : "AM";
            finalTime = "${time[0]}:${time[1]} $ampm";
          }
        } else {
          // Fallback for non-comma dates (ISO or other)
          log("Date format non-standard: $dateStr");
          DateTime dt = DateTime.tryParse(dateStr) ?? DateTime.now();
          finalTime = DateFormat.jm().format(dt);
          datePart0 = DateFormat.yMd().format(dt);
        }

        _appendDateMarker(datePart0, dateStr);

        setMessage(
          date: finalTime,
          message: rawMessage,
          messageType: msgType,
          senderId: senderId,
          coin: msg["coin"]?.toString(),
          chatBubble: msg["chatBubble"]?.toString(),
          isRead: msg["isRead"] == true,
        );
        if (senderId.isNotEmpty && senderId != widget.senderId) {
          _chatSocket?.emit("markChatRead", {
            "topicId": widget.chatRoomId,
            "userId": widget.senderId,
            if (msgId.isNotEmpty) "messageId": msgId,
          });
        }
      } catch (e) {
        log("Error parsing message: $e");
      }
    });
    _chatSocket!.onConnect((data) {
      log("Socket Connected successfully for room: ${widget.chatRoomId}");
      _chatSocket?.emit("joinChatRoom", {
        "topicId": widget.chatRoomId,
        "userId": widget.senderId,
      });
      _chatSocket?.emit("markChatRead", {
        "topicId": widget.chatRoomId,
        "userId": widget.senderId,
      });
    });
    _chatSocket!.connect();
  }

  void _submitCurrentInput() {
    if (_isSendingText) return;
    final text = messageShowController.messageTaxtController.text.trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    if (_lastSentMessage == text &&
        _lastSentAt != null &&
        now.difference(_lastSentAt!).inMilliseconds < 1000) {
      return;
    }
    _isSendingText = true;
    _lastSentMessage = text;
    _lastSentAt = now;
    messageShowController.messageTaxtController.clear();
    sendMessage(text);
    Future.delayed(const Duration(milliseconds: 250), () {
      _isSendingText = false;
    });
  }

  void sendMessage(String message) async {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    final clientMsgId = "${widget.senderId}_${DateTime.now().microsecondsSinceEpoch}";
    (_chatSocket ?? socket).emit("chat", {
      "topicId": widget.chatRoomId,
      "senderId": widget.senderId,
      "message": trimmed,
      "messageType": 0,
      "receiverId": widget.userId2,
      "clientMsgId": clientMsgId,
      "chatBubble": (getstorage.read("chatBubble") ?? "").toString(),
    });
  }

  void setMessage({
    required String date,
    required String message,
    required int messageType,
    required String senderId,
    String? coin,
    String? chatBubble,
    bool isRead = false,
  }) {
    if (!mounted) return;
    ChatShowModel messageModel = ChatShowModel(
        messageType: messageType,
        message: message,
        profilePic: "",
        messageTime: date,
        senderID: senderId,
        coin: coin,
        chatBubble: chatBubble);
    setState(() {
      messageShowController.isReadList.add(isRead);
      messageShowController.oldChatList.add(messageModel);
      log("===${messageShowController.oldChatList.last.senderID}");
    });
    if (messageShowController.scrollController.hasClients) {
      messageShowController.scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Get.focusScope?.unfocus();
      },
      child: WillPopScope(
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
            backgroundColor: Colors.white,
            elevation: 0,
            automaticallyImplyLeading: false,
            toolbarHeight: 65,
            titleSpacing: 10,
            title: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      if (notificationVisit.value == true) {
                        Get.offAll(const MyApp());
                      } else {
                        Get.back();
                      }
                    },
                    child: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 24),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (widget.userId2.isNotEmpty) {
                          Get.to(() => SecondUserProfileView(userID: widget.userId2));
                        }
                      },
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AvatarFrameWidget(
                                imageUrl: widget.images,
                                size: 40,
                                frameId: _targetFrame,
                              ),
                              Positioned(
                                bottom: -5,
                                left: -5,
                                right: -5,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.purple.withOpacity(0.8),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text("${65 + (widget.userId2.hashCode.abs() % 30)}% Match", textAlign: TextAlign.center, style: const TextStyle(fontSize: 7, color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  widget.name,
                                  style: const TextStyle(fontFamily: 'abold', fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: (_targetGender == "female" ? Colors.pink : Colors.blue).withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(_targetGender == "female" ? Icons.female : Icons.male, size: 11, color: _targetGender == "female" ? Colors.pink : Colors.blue),
                                            const SizedBox(width: 2),
                                            Text("$_targetAge", style: TextStyle(fontSize: 9, color: _targetGender == "female" ? Colors.pink : Colors.blue, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(color: Colors.amber.withOpacity(0.15), borderRadius: BorderRadius.circular(4)),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.stars, size: 10, color: Colors.amber),
                                            const SizedBox(width: 2),
                                            Text("Lv.$_targetLevel", style: const TextStyle(fontSize: 9, color: Colors.amber, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(color: Colors.blue.withOpacity(0.12), borderRadius: BorderRadius.circular(4)),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.diamond, size: 10, color: Colors.blue),
                                            const SizedBox(width: 2),
                                            Text("$_targetDiamond", style: const TextStyle(fontSize: 9, color: Colors.blue, fontWeight: FontWeight.bold)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Get.to(() => ChatSettingsScreen(
                        name: widget.name,
                        image: widget.images,
                        chatRoomId: widget.chatRoomId,
                        receiverId: widget.userId2,
                      ));
                    },
                    child: const Icon(Icons.more_horiz, color: Colors.black54, size: 28),
                  ),
                ],
              ),
          ),
          body: NotificationListener<OverscrollIndicatorNotification>(
            onNotification: (overscroll) {
              overscroll.disallowIndicator();
              return false;
            },
            child: Column(
              children: [
                Expanded(
                  child: Obx(() {
                    if (messageShowController.oldcharIsLoding.value) {
                      return Center(
                          child: CircularProgressIndicator(
                        color: ThemeColor.pink,
                      ));
                    }
                    return ListView.builder(
                      controller: messageShowController.scrollController,
                      shrinkWrap: true,
                      reverse: true,
                      itemCount: messageShowController.oldChatList.length,
                      itemBuilder: (context, index) {
                        final reversedIndex = messageShowController.oldChatList.length - 1 - index;
                        if (reversedIndex < 0 || reversedIndex >= messageShowController.oldChatList.length) return const SizedBox.shrink();
                        
                        bool showDate = reversedIndex < messageShowController.position.length && messageShowController.position[reversedIndex] == 1;
                        String dateText = reversedIndex < messageShowController.dateYt.length ? messageShowController.dateYt[reversedIndex] : "";

                        if (messageShowController.oldChatList[reversedIndex].senderID != userID) {
                          return Column(
                            children: [
                              if (showDate && dateText.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  dateText,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 5),
                              ],
                              ReceiverMessageBubble(
                                message: messageShowController.oldChatList[reversedIndex].message,
                                time: messageShowController.oldChatList[reversedIndex].messageTime,
                                profilePic: widget.images,
                                messageType: messageShowController.oldChatList[reversedIndex].messageType,
                                callType: (messageShowController.oldChatList[reversedIndex].messageType == 5)
                                    ? messageShowController.oldChatList[reversedIndex].callType
                                    : 0,
                                coin: messageShowController.oldChatList[reversedIndex].coin,
                                frameId: _targetFrame,
                                chatBubble: (messageShowController.oldChatList[reversedIndex].chatBubble ?? "").isNotEmpty
                                    ? messageShowController.oldChatList[reversedIndex].chatBubble
                                    : _targetChatBubble,
                              ),
                            ],
                          );
                        } else {
                          final myEquippedBubble = (getstorage.read("chatBubble") ?? "").toString();
                          final msgBubble = (messageShowController.oldChatList[reversedIndex].chatBubble ?? "").isNotEmpty
                              ? messageShowController.oldChatList[reversedIndex].chatBubble
                              : myEquippedBubble;
                          return Column(
                            children: [
                              if (showDate && dateText.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(
                                  dateText,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 5),
                              ],
                              SenderMessageBubble(
                                message: messageShowController.oldChatList[reversedIndex].message,
                                time: messageShowController.oldChatList[reversedIndex].messageTime,
                                profilePic: userProfile.value,
                                messageType: messageShowController.oldChatList[reversedIndex].messageType,
                                index: reversedIndex,
                                coin: messageShowController.oldChatList[reversedIndex].coin,
                                chatBubble: msgBubble,
                                isRead: (reversedIndex < messageShowController.isReadList.length)
                                    ? messageShowController.isReadList[reversedIndex]
                                    : false,
                              ),
                            ],
                          );
                        }
                      },
                    );
                  }),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -2),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      // Quick Replies
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildQuickReply("Kaise ho?"),
                            const SizedBox(width: 10),
                            _buildQuickReply("Hello! Sab theek?"),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      
                      // Text Input Row
                      Row(
                        children: [
                          const Icon(Icons.keyboard_alt_outlined, color: Colors.grey, size: 24),
                          const SizedBox(width: 8),
                          const Icon(Icons.mic_none_outlined, color: Colors.grey, size: 24),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.grey.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: messageShowController.messageTaxtController,
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      cursorColor: const Color(0xFF6B48FF),
                                      textInputAction: TextInputAction.send,
                                      onSubmitted: (val) {
                                        _submitCurrentInput();
                                      },
                                      decoration: const InputDecoration(
                                        hintText: "Write here...",
                                        hintStyle: TextStyle(color: Colors.black45, fontSize: 14),
                                        border: InputBorder.none,
                                        contentPadding: EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                                      ),
                                    ),
                                  ),
                                     GestureDetector(
                                       onTap: () {
                                         FocusScope.of(context).unfocus();
                                         LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
                                           messageShowController.messageTaxtController.text += emoji;
                                           messageShowController.messageTaxtController.selection = TextSelection.fromPosition(
                                             TextPosition(offset: messageShowController.messageTaxtController.text.length),
                                           );
                                         });
                                       },
                                       child: const Icon(Icons.emoji_emotions_outlined, color: Colors.amber, size: 22),
                                     ),
                                    const SizedBox(width: 8),
                                    GestureDetector(
                                      onTap: _submitCurrentInput,
                                      child: Container(
                                        padding: const EdgeInsets.all(4),
                                        decoration: const BoxDecoration(
                                          color: Color(0xFF6B48FF),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(Icons.arrow_upward, color: Colors.white, size: 16),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                Get.bottomSheet(pickImages());
                              },
                              child: const Icon(Icons.add_circle_outline, color: Colors.grey, size: 24),
                            ),
                          ],
                        ),
                        const SizedBox(height: 15),
                      
                        // Bottom Icons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _buildBottomActionIcon(Icons.mic, "Voice message"),
                            _buildBottomActionIcon(Icons.image, "Image sending"),
                            _buildBottomActionIcon(Icons.card_giftcard, "Gifts"),
                            _buildBottomActionIcon(Icons.currency_exchange, "Direct Transfer (5% Fee)"),
                            _buildBottomActionIcon(Icons.call, "Voice call"),
                            _buildBottomActionIcon(Icons.videocam, "Video call"),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }

  Widget _buildQuickReply(String text) {
    return GestureDetector(
      onTap: () {
        messageShowController.messageTaxtController.text = text;
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.pink.withOpacity(0.05),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.pink.withOpacity(0.2)),
        ),
        child: Text(text, style: const TextStyle(color: Colors.pink, fontSize: 13, fontWeight: FontWeight.w500)),
      ),
    );
  }

  Widget _buildBottomActionIcon(IconData icon, String tooltip) {
    return GestureDetector(
      onTap: () {
        if (icon == Icons.image) {
          Get.bottomSheet(pickImages());
        } else if (icon == Icons.currency_exchange) {
          _showDirectTransferDialog();
        } else if (icon == Icons.card_giftcard) {
          Get.bottomSheet(
            LuxuryGiftSheet(
              hostName: widget.name,
              hostImage: widget.images,
              hostId: widget.userId2,
              seats: const [],
              allowRecipientSelection: false,
              onSendGift: (gift, recipientId, recipientName, recipientImage, multiplier) {
                _handleSendLuxuryGift(gift, recipientId, multiplier);
              },
            ),
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
          );
        } else if (icon == Icons.videocam || icon == Icons.call) {
          messageShowController.makeCall(
            callerUserID: widget.senderId,
            receiverUserID: widget.userId2,
            receiverImage: widget.images,
            receiverName: widget.name,
          );
        } else {
          Fluttertoast.showToast(msg: "$tooltip is coming soon", backgroundColor: Colors.black87, textColor: Colors.white);
        }
      },
      child: Icon(
        icon,
        color: icon == Icons.currency_exchange ? Colors.amberAccent : ThemeColor.pink,
        size: 28,
      ),
    );
  }

  void _showDirectTransferDialog() {
    String selectedCurrency = "Diamond";
    final amountController = TextEditingController(text: "100");

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
          int amount = int.tryParse(amountController.text.trim()) ?? 0;
          int fee = (amount * 0.05).round();
          int recipientReceives = (amount - fee).clamp(0, 999999999);

          return Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: Color(0xFF1E1E2C),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Direct Currency Transfer",
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.amber.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amberAccent.withOpacity(0.4)),
                        ),
                        child: const Text("5% Platform Fee", style: TextStyle(color: Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Text("Select Currency", style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => selectedCurrency = "Diamond"),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selectedCurrency == "Diamond" ? const Color(0xFF6B48FF).withOpacity(0.3) : const Color(0xFF2A2A3E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: selectedCurrency == "Diamond" ? const Color(0xFF6B48FF) : Colors.transparent, width: 1.5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text("💎", style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Obx(() => Text("Diamonds (${userDiamond.value})", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => selectedCurrency = "Coin"),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selectedCurrency == "Coin" ? const Color(0xFF6B48FF).withOpacity(0.3) : const Color(0xFF2A2A3E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: selectedCurrency == "Coin" ? const Color(0xFF6B48FF) : Colors.transparent, width: 1.5),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text("🪙", style: TextStyle(fontSize: 18)),
                                const SizedBox(width: 8),
                                Obx(() => Text("Coins (${userCoins.value})", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11))),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  const Text("Transfer Amount", style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    onChanged: (_) => setSheetState(() {}),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF2A2A3E),
                      hintText: "Enter amount",
                      hintStyle: const TextStyle(color: Colors.white38),
                      prefixIcon: Icon(selectedCurrency == "Diamond" ? Icons.diamond : Icons.monetization_on, color: const Color(0xFFFFD700)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Sent Amount:", style: TextStyle(color: Colors.white70, fontSize: 12)),
                            Text("$amount ${selectedCurrency}s", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Platform Fee (5%):", style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                            Text("-$fee ${selectedCurrency}s", style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Recipient Receives:", style: TextStyle(color: Colors.greenAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                            Text("$recipientReceives ${selectedCurrency}s", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6B48FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () async {
                        if (amount <= 0) {
                          Fluttertoast.showToast(msg: "Please enter a valid amount");
                          return;
                        }
                        if (selectedCurrency == "Diamond" && userDiamond.value < amount) {
                          Fluttertoast.showToast(msg: "Insufficient Diamonds");
                          return;
                        }
                        if (selectedCurrency == "Coin" && userCoins.value < amount) {
                          Fluttertoast.showToast(msg: "Insufficient Coins");
                          return;
                        }
                        Get.back();
                        try {
                          final res = await http.post(
                            Uri.parse("${Constant.BASE_URL}user/directTransfer"),
                            headers: _authHeaders(json: true),
                            body: jsonEncode({
                              "senderId": widget.senderId,
                              "receiverId": widget.userId2,
                              "currency": selectedCurrency.toLowerCase(),
                              "amount": amount,
                            }),
                          );
                          if (res.statusCode == 200) {
                            final data = jsonDecode(res.body);
                            if (data["status"] == true) {
                              if (selectedCurrency == "Diamond") {
                                userDiamond.value = (data["senderDiamond"] ?? (userDiamond.value - amount)).toInt();
                                getstorage.write("UserDiamond", userDiamond.value);
                              } else {
                                userCoins.value = (data["senderCoin"] ?? (userCoins.value - amount)).toInt();
                                getstorage.write("UserCoins", userCoins.value);
                              }
                              sendMessage("💸 Sent $amount ${selectedCurrency}s (Recipient received $recipientReceives after 5% fee)");
                              Fluttertoast.showToast(msg: data["message"] ?? "Transfer successful!", backgroundColor: Colors.green);
                            } else {
                              Fluttertoast.showToast(msg: data["message"] ?? "Transfer failed", backgroundColor: Colors.red);
                            }
                          }
                        } catch (e) {
                          Fluttertoast.showToast(msg: "Error making transfer: $e", backgroundColor: Colors.red);
                        }
                      },
                      child: const Text("Confirm & Send Directly", style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    ).whenComplete(() {
      Future.delayed(const Duration(milliseconds: 300), amountController.dispose);
    });
  }

  ///Image Picker bottom sheet
  Widget pickImages() {
    return SafeArea(
      child: Container(
        height: 185,
        decoration: BoxDecoration(
            color: ThemeColor.blackback,
            borderRadius: const BorderRadius.only(topRight: Radius.circular(22), topLeft: Radius.circular(22))),
        child: Column(
          children: [
            const SizedBox(
              height: 10,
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
              height: 10,
            ),
            Divider(
              height: 1,
              color: ThemeColor.grayinsta.withOpacity(0.16),
              thickness: 0.8,
            ),
            const SizedBox(
              height: 15,
            ),
          Padding(
            padding: const EdgeInsets.only(left: 15, right: 15),
            child: InkWell(
              onTap: () => messageShowController.cameraImage(),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: ThemeColor.graymidum,
                  border: Border.all(color: ThemeColor.pink.withOpacity(0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 26,
                      width: 26,
                      child: ImageIcon(const AssetImage("Images/Message/camera.png"), color: ThemeColor.pink),
                    ).paddingSymmetric(horizontal: 10),
                    Text(
                      "Take a photo",
                      style: TextStyle(fontFamily: 'amidum', fontSize: 16, color: ThemeColor.white, fontWeight: FontWeight.w600),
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
              onTap: () => messageShowController.pickImage(),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: ThemeColor.graymidum,
                  border: Border.all(color: ThemeColor.pink.withOpacity(0.5)),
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
                        color: ThemeColor.pink,
                      ),
                    ),
                    const SizedBox(
                      width: 10,
                    ),
                    Text(
                      "Choose from Gallery",
                      style: TextStyle(fontFamily: 'amidum', fontSize: 16, color: ThemeColor.white, fontWeight: FontWeight.w600),
                    )
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(
            height: 10,
          ),
        ],
      ),
    ),);
  }

  void _handleSendLuxuryGift(LuxuryGiftModel gift, String recipientId, int multiplier) {
    final int diamondEq = gift.diamondEquivalentFor(gift.selectedCurrency, multiplier);
    final String clientMsgId = "${widget.senderId}_${DateTime.now().microsecondsSinceEpoch}";
    _seenMessageKeys.add("c:$clientMsgId");

    String formattedGiftUrl = (() {
      String url = gift.image;
      if (url.isEmpty) return "";
      if (url.startsWith('http') || url.startsWith('Images/')) return url;
      final base = Constant.BASE_URL;
      return base.endsWith('/') ? base + url : '$base/$url';
    }());

    (_chatSocket ?? socket).emit("chat", {
      "topicId": widget.chatRoomId,
      "senderId": widget.senderId,
      "receiverId": recipientId.isNotEmpty ? recipientId : widget.userId2,
      "clientMsgId": clientMsgId,
      "gift": {
        "_id": gift.id,
        "id": gift.id,
        "name": gift.name,
        "image": gift.image,
        "coin": gift.diamondPrice,
        "diamondPrice": gift.diamondPrice,
      },
      "message": formattedGiftUrl,
      "messageType": 1,
      "coin": diamondEq,
      "count": multiplier,
      "currencyType": gift.selectedCurrency,
      "isDiamond": gift.selectedCurrency != "coin",
    });

    // Keep dateYt/position in sync with optimistic bubble; echoed socket packet is deduped via clientMsgId.
    _appendDateMarker(DateFormat.yMd().format(DateTime.now()), "");
    setMessage(
      date: DateFormat('hh:mm a').format(DateTime.now()),
      message: formattedGiftUrl,
      messageType: 1,
      senderId: userID,
      coin: diamondEq.toString(),
    );

    Fluttertoast.showToast(msg: "Sent ${gift.name} (x$multiplier) successfully! 💎", backgroundColor: ThemeColor.green);
  }

  ///Gift Sheet
  Widget giftsheet() {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(Get.context!).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: ThemeColor.blackback,
        borderRadius: BorderRadius.only(topRight: Radius.circular(25), topLeft: Radius.circular(25)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(height: 5, width: 45, decoration: BoxDecoration(color: ThemeColor.white24, borderRadius: BorderRadius.circular(5))),
            const SizedBox(height: 15),
            const Text("Send Gifts (Coins)", style: TextStyle(color: ThemeColor.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            const SizedBox(height: 10),
            const Divider(color: ThemeColor.white10, thickness: 1),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: Get.height * 0.4),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                physics: const BouncingScrollPhysics(),
                child: Obx(() => (messageShowController.giftLoading.value)
                    ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator(color: ThemeColor.pink)))
                    : sticker()),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Obx(() => Row(
                            children: [
                              AppMediaImage(AppImages.coinImages, height: 28),
                              const SizedBox(width: 8),
                              Text(
                                "${userCoins.value} Stars",
                                style: const TextStyle(color: Colors.yellowAccent, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ],
                          )),
                      Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: ThemeColor.white10,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: ThemeColor.pink.withOpacity(0.5), width: 1.5),
                        ),
                        child: Obx(() => DropdownButtonHideUnderline(
                          child: DropdownButton<int>(
                                value: messageShowController.dropdownvalue.value,
                                icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 22),
                                elevation: 16,
                                dropdownColor: ThemeColor.blackback,
                                items: messageShowController.items.map((int value) {
                                  return DropdownMenuItem<int>(
                                    value: value,
                                    child: Text(" x$value", style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                                  );
                                }).toList(),
                                onChanged: (int? newValue) {
                                  if (newValue != null) {
                                    messageShowController.dropdownvalue.value = newValue;
                                  }
                                },
                              ),
                        )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  GestureDetector(
                    onTap: () {
                      int i = messageShowController.selectedGiftIndex.value;
                      if (messageShowController.getGiftList.isEmpty) return;
                      
                      int totalCost = (messageShowController.getGiftList[i].coin?.toInt() ?? 0) * messageShowController.dropdownvalue.value;
                      if (userCoins.value >= totalCost) {
                        final clientMsgId = "${widget.senderId}_${DateTime.now().microsecondsSinceEpoch}";
                        userCoins.value -= totalCost;
                        getstorage.write("UserCoins", userCoins.value);

                        (_chatSocket ?? socket).emit("chat", {
                          "topicId": widget.chatRoomId,
                          "senderId": widget.senderId,
                          "receiverId": widget.userId2,
                          "clientMsgId": clientMsgId,
                          "gift": messageShowController.getGiftList[i].toJson(),
                          "message": (() {
                            String url = messageShowController.getGiftList[i].image?.toString() ?? "";
                            if (url.isEmpty) return "";
                            if (url.startsWith('http')) return url;
                            final base = Constant.BASE_URL;
                            return base.endsWith('/') ? base + url : '$base/$url';
                          }()),
                          "messageType": 1,
                          "coin": totalCost,
                          "count": messageShowController.dropdownvalue.value,
                        });
                        
                        Get.back();
                        Fluttertoast.showToast(msg: "Gift sent successfully!", backgroundColor: ThemeColor.green);
                      } else {
                        Fluttertoast.showToast(msg: "Insufficient Stars", backgroundColor: ThemeColor.pink, textColor: Colors.white);
                      }
                    },
                    child: Container(
                      height: 54,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [ThemeColor.pink, ThemeColor.purple]),
                        borderRadius: BorderRadius.circular(27),
                        boxShadow: [BoxShadow(color: ThemeColor.pink.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
                      ),
                      alignment: Alignment.center,
                      child: const Text("Send Gift", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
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

  ///Gift sheet GiftImage
  GridView sticker() {
    return GridView.builder(
      scrollDirection: Axis.vertical,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(left: 5, right: 5),
      shrinkWrap: true,
      itemCount: messageShowController.getGiftList.length,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 100,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (BuildContext context, i) {
        return InkWell(
          onTap: () {
            messageShowController.selectedGiftIndex.value = i;
          },
          child: Obx(
            () => Container(
              height: 78,
              decoration: (messageShowController.selectedGiftIndex.value == i)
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
                          String url = messageShowController.getGiftList[i].image?.toString() ?? "";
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
                      Text(messageShowController.getGiftList[i].coin.toString(),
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
}
