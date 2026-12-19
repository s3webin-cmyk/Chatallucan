import 'package:get/get.dart';

class RelatesComment {
  String userName;
  String userProfile;
  String userDiscription;
  String date;
  int totalViews;

  RelatesComment({
    required this.userName,
    required this.userProfile,
    required this.date,
    required this.userDiscription,
    this.totalViews = 0,
  });
}

RxList<RelatesComment> relatesCommentData = <RelatesComment>[].obs;
