import 'package:get/get.dart';

class HostComment {
  String message;
  String user;
  String image;
  String userID;
  int totalViews;
  dynamic level;

  HostComment(
      {required this.message,
      required this.user,
      required this.image,
      required this.userID,
      this.totalViews = 0,
      this.level = 0});
}

RxList<HostComment> dummyCommentList = <HostComment>[].obs;
