import 'package:get/get.dart';

class HostComment {
  String message;
  String user;
  String image;
  String userID;
  int totalViews;
  dynamic level;
  String chatBubble;
  int vipLevel;
  String msgId;

  HostComment(
      {required this.message,
      required this.user,
      required this.image,
      required this.userID,
      this.totalViews = 0,
      this.level = 0,
      this.chatBubble = "",
      this.vipLevel = 0,
      this.msgId = ""});
}

RxList<HostComment> dummyCommentList = <HostComment>[].obs;
