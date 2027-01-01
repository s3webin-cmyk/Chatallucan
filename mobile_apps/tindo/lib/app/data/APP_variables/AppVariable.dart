import 'dart:io';

import 'package:camera/camera.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

/// ====== LIVE USER THUMLIST WAVE ======= \\\
String waveLottie = "lottie/wave.json";

/// ====== CAMERA FUNCTION ======= \\\
List<CameraDescription> cameras = [];

/// ====== GETX STORAGE ======= \\\
var getstorage = GetStorage();

/// Helper to safely parse booleans from storage / json without type errors
bool parseSafeBool(dynamic val, {bool defaultValue = false}) {
  if (val == null) return defaultValue;
  if (val is bool) return val;
  if (val is num) return val != 0;
  String s = val.toString().toLowerCase().trim();
  if (s == "true" || s == "1") return true;
  if (s == "false" || s == "0") return false;
  return defaultValue;
}

/// Ensures every displayed Room/User ID is compact and strictly numeric (6-8 digits).
String formatNumericId(String? rawId, {String? preferredNumeric}) {
  final pref = (preferredNumeric ?? "").trim();
  if (pref.isNotEmpty && pref != "null" && RegExp(r'^\d+$').hasMatch(pref)) {
    return pref.length > 8 ? pref.substring(0, 8) : pref;
  }
  final raw = (rawId ?? "").trim();
  if (raw.isEmpty || raw == "null") return "100001";
  if (RegExp(r'^\d+$').hasMatch(raw)) {
    return raw.length > 8 ? raw.substring(0, 8) : raw;
  }
  int hash = 0;
  for (int i = 0; i < raw.length; i++) {
    hash = ((hash * 31) + raw.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  return (100000 + (hash % 900000)).toString();
}

/// Filters active joined room viewers (excluding users who already left with isAdd == false).
List<dynamic> filterActiveViewers(dynamic rawViewList) {
  if (rawViewList is! List) return [];
  final Set<String> seen = {};
  final List<dynamic> result = [];
  for (var item in rawViewList) {
    if (item is Map) {
      if (item['isAdd'] == false) continue;
      final uid = (item['userId'] ?? item['_id'] ?? item['id'] ?? '').toString().trim();
      if (uid.isNotEmpty) {
        if (seen.contains(uid)) continue;
        seen.add(uid);
      }
      result.add(item);
    } else if (item != null) {
      result.add(item);
    }
  }
  return result;
}


/// ====== Reportsheet ======= \\\
enum SingingCharacter { sexualContent, ViolentContent, childAbuse, Spam, Other }

///// ====== login variables ======= \\\\\\
String androidId = "";
String fcmToken = "";
String userID = "";
String userUniqueId = "";
String userName = "";
String userGender = "";
RxString userProfile = "".obs;
RxInt userCoins = 0.obs;
RxInt userDiamond = 0.obs;
RxInt userVipCoins = 0.obs;
RxInt userVipStars = 0.obs;
String userBio = "";
String userDOB = "";
RxBool isVerified = false.obs;
RxInt userTotalViews = 0.obs;
RxInt userLevel = 1.obs;
RxInt userSpentCoin = 0.obs;
RxInt userPurchasedCoin = 0.obs;
RxBool isVip = false.obs;
RxInt userVipLevel = 0.obs;
RxDouble userVipExp = 0.0.obs;
RxBool isAppAdmin = false.obs;
RxBool isAppAgent = false.obs;
RxString currentPendant = "".obs;
File? userUpdateImage;

///// ====== SOCKETS ======= \\\\\\
io.Socket? _socket;
io.Socket? _liveSocket;
io.Socket? _liveStreamingSocket;

io.Socket _createIdleSocketPlaceholder() {
  return io.io(
    'http://127.0.0.1:0',
    io.OptionBuilder().disableAutoConnect().build(),
  );
}

io.Socket? get socketOrNull => _socket;
io.Socket? get liveSocketOrNull => _liveSocket;
io.Socket? get liveStreamingSocketOrNull => _liveStreamingSocket;

io.Socket get socket => _socket ??= _createIdleSocketPlaceholder();
set socket(io.Socket value) => _socket = value;

io.Socket get liveSocket => _liveSocket ??= _createIdleSocketPlaceholder();
set liveSocket(io.Socket value) => _liveSocket = value;

io.Socket get liveStreamingSocket =>
    _liveStreamingSocket ??= _createIdleSocketPlaceholder();
set liveStreamingSocket(io.Socket value) => _liveStreamingSocket = value;

///// ====== AGORA ======= \\\\\\
final infoString = <String>[];
String appId = "1157aaab348246c98c316680d6e8ebac";
String appCertificate = "20cd864973c248a5b81a23d7da51cd88";
RxInt plusCoins = 0.obs;
RxInt plusdiamond = 0.obs;
int videoCallCharge = 0;
RxInt withdrawLimit = 0.obs;
RxBool googlepayActive = true.obs;

//// ======== Notification ======== \\\\\\
FirebaseMessaging? messaging;
FlutterLocalNotificationsPlugin? flutterLocalNotificationsPlugin;
RxBool notificationVisit = false.obs;
RxInt unreadNotificationCount = 0.obs;

//// ======== BranchIO ======== \\\\\\
RxBool branchIOVisit = false.obs;

String privacyPolicyLink = "";
String termAndCondition = "";
String contactSupport = "";
String howToWithdraw = "";
var bgCall = false.obs;

// ======= Feature Flags (set from backend settings on app startup) =======
bool isStoryActive = true;
bool isQRCodeActive = true;
bool isVerificationActive = true;
bool isHashtagsActive = true;
bool isVideoCallActive = true;
bool isLiveStreamingActive = true;
bool isMessageRequestActive = true;
bool isPKBattleActive = false;
bool isAICaptionActive = false;
bool isWatermarkActive = false;
bool isAdActive = false;
bool isContentFilteringActive = false;
bool isMultiLiveActive = false;
bool isAudioBoardActive = false;
String admobBannerId = "";
String admobInterstitialId = "";


//// ======== Quick Login Image ======== \\\\\\
List<String> quickLoginFemale = [
  "Images/quick_login_image/female/1.jpg",
  "Images/quick_login_image/female/2.jpg",
  "Images/quick_login_image/female/3.jpg",
  "Images/quick_login_image/female/4.jpg",
  "Images/quick_login_image/female/5.jpg",
  "Images/quick_login_image/female/6.jpg",
  "Images/quick_login_image/female/7.jpg",
  "Images/quick_login_image/female/8.jpg",
  "Images/quick_login_image/female/9.jpg",
  "Images/quick_login_image/female/10.jpg",
];

List<String> quickLoginMale = [
  "Images/quick_login_image/male/1.jpg",
  "Images/quick_login_image/male/2.jpg",
  "Images/quick_login_image/male/3.jpg",
  "Images/quick_login_image/male/4.jpg",
  "Images/quick_login_image/male/5.jpg",
  "Images/quick_login_image/male/6.jpg",
  "Images/quick_login_image/male/7.jpg",
  "Images/quick_login_image/male/8.jpg",
  "Images/quick_login_image/male/9.jpg",
  "Images/quick_login_image/male/10.jpg",
];

//// ======== Google Login Image ======== \\\\\\
List<String> googleLoginImage = [
  "Images/quick_login_image/female/1.jpg",
  "Images/quick_login_image/female/2.jpg",
  "Images/quick_login_image/female/3.jpg",
  "Images/quick_login_image/female/4.jpg",
  "Images/quick_login_image/female/5.jpg",
  "Images/quick_login_image/female/6.jpg",
  "Images/quick_login_image/female/7.jpg",
  "Images/quick_login_image/female/8.jpg",
  "Images/quick_login_image/female/9.jpg",
  "Images/quick_login_image/female/10.jpg",
  "Images/quick_login_image/male/1.jpg",
  "Images/quick_login_image/male/2.jpg",
  "Images/quick_login_image/male/3.jpg",
  "Images/quick_login_image/male/4.jpg",
  "Images/quick_login_image/male/5.jpg",
  "Images/quick_login_image/male/6.jpg",
  "Images/quick_login_image/male/7.jpg",
  "Images/quick_login_image/male/8.jpg",
  "Images/quick_login_image/male/9.jpg",
  "Images/quick_login_image/male/10.jpg",
];