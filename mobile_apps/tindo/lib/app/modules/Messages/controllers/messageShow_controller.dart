import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:chat_all_u_can/app/API_Models/getgift_model.dart';
import 'package:chat_all_u_can/app/API_Models/makecall_model.dart';
import 'package:chat_all_u_can/app/API_Models/send_chatfile_model.dart';
import 'package:chat_all_u_can/app/API_Services/create_chattopic_services.dart';
import 'package:chat_all_u_can/app/API_Services/getgift_services.dart';
import 'package:chat_all_u_can/app/API_Services/makecall_services.dart';
import 'package:chat_all_u_can/app/API_Services/sendchatfile_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Model/Message_Sceen_Model/DummyChatModel.dart';

import '../../../API_Models/createchat_topic_model.dart';
import '../../../API_Models/oldchat_model.dart';
import '../../../API_Services/oldchat_services.dart';

class MessageShowController extends GetxController {
  var selectedGiftIndex;
  File? proImage;
  //List<DummyChatModel> messages = [];
  final ScrollController scrollController = ScrollController();
  TextEditingController textEditingController = TextEditingController();
  final TextEditingController messageTaxtController = TextEditingController();

  bool isButtonDisabled = true;

  var items = [1, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50];
  var dropdownvalue = 1.obs;
//  var sendVale = 1.obs;

  ///Gift
  var getGiftList = <Gift>[].obs;
  var giftLoading = true.obs;

  ///Chat Topic
  CreateChatTopicModel? chatTopicModel;
  String? topicId;

  /// old Chat
  OldChatModel? oldChatModel;
  var oldChatList = <ChatShowModel>[].obs;
  var isReadList = <bool>[].obs;
  var oldcharIsLoding = true.obs;
  var oldchatAllDataloding = true.obs;

  /// Date ///
  String messagestaus = "";
  String messageShowstaus = "ABC";
  List<String> dateYt = [];
  List<int> position = [];

  ///Make Call
  MakeCallModel? makeCallModel;

  ///send ChatFile
  SendChatFileModel? sendChatFileModel;

  @override
  void onInit() {
    clearState();
    selectedGiftIndex = 0.obs;
    messageTaxtController.addListener(() {
      validateField(messageTaxtController.text);
    });

    super.onInit();
  }

  void clearState() {
    log("Clearing MessageShowController State...");
    oldChatList.clear();
    isReadList.clear();
    dateYt.clear();
    position.clear();
    topicId = null;
    oldcharIsLoding.value = true;
    oldchatAllDataloding.value = true;
    messagestaus = "";
    messageShowstaus = "ABC";
    update();
  }

  @override
  void onClose() {
    scrollController.dispose();
    textEditingController.dispose();
    messageTaxtController.dispose();
    super.onClose();
  }

  /// Camera and Gallary Image Picker
  Future cameraImage() async {
    try {
      final imagepike =
          await ImagePicker().pickImage(source: ImageSource.camera);
      if (imagepike == null) return;
      final imageTeam = File(imagepike.path);
      proImage = imageTeam;
      if (proImage != null) {
        log("==========$proImage");
        sendChatFile("2", proImage!);
      }
      Get.back();
      update();
    } on PlatformException catch (e) {
      log("$e");
    }
  }

  Future pickImage() async {
    try {
      final imagepike =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      proImage = imageTeam;
      if (proImage != null) {
        log("==========$proImage");
        sendChatFile("2", proImage!);
      }
      Get.back();
      update();
    } on PlatformException catch (e) {
      log("fail$e");
    }
  }

  // Real-time chat logic is handled by Message_Show.dart via the socket.
  // Legacy dummy methods removed to prevent 'hardcoded' message confusion.

  /// OnTab Message send
  void onTabSend() {
    // onTabSend is now handled primarily by the Message_Show.dart UI
    // to ensure direct socket communication.
    log("onTabSend called in controller");
  }

  ///Text fiel validation
  void validateField(text) {
    if (messageTaxtController.text.isEmpty ||
        messageTaxtController.text.isBlank == true) {
      isButtonDisabled = true;
      update();
    } else {
      isButtonDisabled = false;
      update();
    }
  }

  /// ==== FetchGiftList ==== \\\
  Future fetchGiftlist() async {
    try {
      log("++++");
      giftLoading(true);
      var getGiftData = await GetGiftService.getGift();
      if (getGiftData?.gift != null) {
        getGiftList.value = getGiftData!.gift!;
      }
      log("Get Gift Data Is :- ${jsonEncode(getGiftData)}");
    } finally {
      giftLoading(false);
      log("++++");
    }
  }

  /// Create Chat Topic
  Future chatTopic({required String userID2}) async {
    var data =
        await CreateChatTopicServices().createChatTopic(userId2: userID2);
    chatTopicModel = data;
    final createdTopicId = chatTopicModel?.chatTopic?.id?.toString() ?? "";
    if (data?.status == true && createdTopicId.isNotEmpty) {
      log("==================================$createdTopicId");
      oldChat(topicId: createdTopicId);
      topicId = createdTopicId;
      log("=====TOPIC====$topicId");
    }
  }

  void markAllOutgoingAsSeen() {
    for (int i = 0; i < isReadList.length; i++) {
      if (!isReadList[i]) {
        isReadList[i] = true;
      }
    }
    isReadList.refresh();
  }

  /// old chat
  Future oldChat({required String topicId}) async {
    if (topicId.isEmpty || topicId == "undefined" || topicId == "null") {
      log("oldChat cancelled: Invalid topicId [$topicId]");
      oldcharIsLoding.value = false;
      oldchatAllDataloding.value = false;
      return;
    }
    log("===============ChatTOPIc == $topicId");
    var data = await OldChatServices().oldChatServices(topicId: topicId);
    oldChatModel = data;
    oldChatList.clear();
    isReadList.clear();
    dateYt.clear();
    position.clear();
    messagestaus = "";
    messageShowstaus = "ABC";
    if (data != null && data.status == true && data.chat != null) {
      data.chat!.forEach((element) {
        try {
          String dateStr = element.date?.toString() ?? "";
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
                pmdate = ["", "AM"];
              }
              String ampm = pmdate.length > 1 ? pmdate[1] : "AM";
              finalTime = "${time[0]}:${time[1]} $ampm";
            }
          } else {
            DateTime dt = DateTime.tryParse(dateStr) ?? DateTime.now();
            finalTime = DateFormat.jm().format(dt);
            datePart0 = DateFormat.yMd().format(dt);
          }

          var now = DateTime.now();
          final yesterDay = now.subtract(const Duration(days: 1));
          String nowDate = DateFormat.yMd().format(now);
          String yesterDate = DateFormat.yMd().format(yesterDay);

          if (nowDate == datePart0 || dateStr.contains(nowDate)) {
            dateYt.add("Today");
          } else if (yesterDate == datePart0 || dateStr.contains(yesterDate)) {
            dateYt.add("Yesterday");
          } else {
            dateYt.add(datePart0.isNotEmpty ? datePart0 : "Recently");
          }

        final int msgType = element.messageType?.toInt() ?? 0;
        final bool msgIsRead = element.isRead == true;
        if (msgType == 0 || msgType == 1) {
          isReadList.add(msgIsRead);
          oldChatList.add(ChatShowModel(
              messageType: msgType,
              message: "${element.message ?? ""}",
              profilePic: "",
              messageTime: finalTime,
              senderID: "${element.senderId ?? ""}",
              coin: element.coin?.toString(),
              chatBubble: element.chatBubble));
        } else if (msgType == 3) {
          final videoUrl = (element.video?.toString().trim().isNotEmpty == true)
              ? element.video.toString().trim()
              : (element.message?.toString() ?? "");
          isReadList.add(msgIsRead);
          oldChatList.add(ChatShowModel(
              messageType: msgType,
              message: videoUrl,
              profilePic: "",
              messageTime: finalTime,
              senderID: "${element.senderId ?? ""}",
              coin: element.coin?.toString(),
              chatBubble: element.chatBubble));
        } else if (msgType == 2) {
          isReadList.add(msgIsRead);
          oldChatList.add(ChatShowModel(
              messageType: msgType,
              message: "${element.image ?? ""}",
              profilePic: "",
              messageTime: finalTime,
              senderID: "${element.senderId ?? ""}",
              coin: element.coin?.toString(),
              chatBubble: element.chatBubble));
        } else if (msgType == 4) {
          isReadList.add(msgIsRead);
          oldChatList.add(ChatShowModel(
              messageType: msgType,
              message: "${element.audio ?? ""}",
              profilePic: "",
              messageTime: finalTime,
              senderID: "${element.senderId ?? ""}",
              coin: element.coin?.toString(),
              chatBubble: element.chatBubble));
        } else if (msgType == 5) {
          isReadList.add(msgIsRead);
          oldChatList.add(ChatShowModel(
            messageType: msgType,
            message: "${element.callDuration ?? ""}",
            profilePic: "",
            messageTime: finalTime,
            senderID: "${element.senderId ?? ""}",
            callType: element.callType,
            coin: element.coin?.toString(),
          ));
        }
        } catch (e) {
          log("Error processing element in oldChat: $e");
        }
      });

      for (int i = 0; i < dateYt.length; i++) {
        log("********$messageShowstaus********$messagestaus");
        if (i > 0) {
          messageShowstaus = dateYt[i];
        }
        if (messagestaus != messageShowstaus) {
          messagestaus = dateYt[i];
          log("====== $messagestaus ======");
          position.add(1);
        } else {
          position.add(0);
        }
        if (i == 0) {
          messageShowstaus = dateYt[i];
        }
      }
      oldchatAllDataloding.value = false;
      oldcharIsLoding.value = false;
      update();
      // if (oldchatAllDataloding.value == false) {
      //   await Future.delayed(Duration(seconds: 2));
      //   WidgetsBinding.instance.addPostFrameCallback((_) {
      //     scrollController.animateTo(
      //       scrollController.position.maxScrollExtent,
      //       duration: Duration(milliseconds: 500),
      //       curve: Curves.easeOut,
      //     );
      //   });
      //   oldcharIsLoding.value = false;
      //   update();
      // }
    } else {
      log("OLD Chat =====>>>>>>>>>>>>> Status False");
      oldchatAllDataloding.value = false;
      oldcharIsLoding.value = false;
    }
    update();
  }

  /// Optional callback registered by Message_Show to append/emit uploaded media bubbles.
  void Function(int messageType, String mediaUrl, String? serverMsgId)? onFileUploaded;

  /// send ChatFile
  Future sendChatFile(String messageType, File sendData) async {
    log("++++++$topicId");
    final resolvedTopicId = (topicId ?? "").trim();
    if (resolvedTopicId.isEmpty) return;
    var data = await SendChatFileServices().sendChatFile(
        topicId: resolvedTopicId,
        messageType: messageType,
        senderId: userID,
        sendData: sendData);
    sendChatFileModel = data;
    final uploaded = sendChatFileModel?.chat;
    if (sendChatFileModel?.status == true && uploaded != null) {
      final int parsedType = int.tryParse(messageType) ?? (uploaded.messageType?.toInt() ?? 2);
      String mediaUrl = "";
      if (parsedType == 2) {
        mediaUrl = (uploaded.image ?? uploaded.message ?? "").toString();
      } else if (parsedType == 3) {
        mediaUrl = (uploaded.video ?? uploaded.message ?? "").toString();
      } else if (parsedType == 4) {
        mediaUrl = (uploaded.audio ?? uploaded.message ?? "").toString();
      } else {
        mediaUrl = (uploaded.message ?? "").toString();
      }
      if (mediaUrl.isNotEmpty) {
        if (onFileUploaded != null) {
          onFileUploaded!(parsedType, mediaUrl, uploaded.id);
        } else {
          final now = DateTime.now();
          dateYt.add("Today");
          if (position.isEmpty || (dateYt.length >= 2 && dateYt[dateYt.length - 2] != "Today")) {
            position.add(1);
          } else {
            position.add(0);
          }
          isReadList.add(uploaded.isRead == true);
          oldChatList.add(ChatShowModel(
            messageType: parsedType,
            message: mediaUrl,
            profilePic: "",
            messageTime: DateFormat.jm().format(now),
            senderID: userID,
          ));
          update();
        }
      }
    }
  }

  /// Make Call
  Future makeCall(
      {required String callerUserID,
      required String receiverUserID,
      required String receiverImage,
      required String receiverName}) async {
    var data = await MakeCallServices().mekeCallServices(
        callerUserID: callerUserID,
        receiverUserID: receiverUserID,
        callerImage: userProfile.value,
        callerName: userName,
        receiverImage: receiverImage,
        receiverName: receiverName);
    makeCallModel = data;
  }
}
