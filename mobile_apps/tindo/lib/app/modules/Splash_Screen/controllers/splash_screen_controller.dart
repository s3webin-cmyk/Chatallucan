import 'dart:async';
import 'dart:developer';

import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/setting_model.dart';
import 'package:chat_all_u_can/app/API_Models/update_fcm_model.dart';
import 'package:chat_all_u_can/app/API_Models/user_profile_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/update_fcm_services.dart';
import 'package:chat_all_u_can/app/API_Services/userprofile_services.dart';
import 'package:chat_all_u_can/app/Branch_IO/BranchIOController.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/Message_Show.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/VideoCallreceive.dart';
import 'package:chat_all_u_can/app/modules/home/views/Live%20Streaming/LiveStreamingScreen.dart';
import 'package:chat_all_u_can/app/modules/home/views/notification_screen.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../API_Services/setting_services.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/controllers/QuickLogincontrooler.dart';
import 'package:chat_all_u_can/app/modules/Splash_Screen/views/QuickLoginScreen.dart';
import '../../../API_Models/login_model.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import '../../../data/APP_variables/payment_releted.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import 'package:chat_all_u_can/app/routes/app_pages.dart';
import '../../My_App/views/my_app_view.dart';

class SplashScreenController extends GetxController {
  BranchIOController branchIOController = Get.put(BranchIOController());
  //TODO: Implement SplashScreenController
  var success = false.obs;
  var notActive = false.obs;
  var userBlock = false.obs;
  var profileData;
  var coinget = false.obs;
  UserProfileModel? userProfileModel;
  Settingmodel? settingmodel;
  UpdateFcmModel? updatefcmModel;

  @override
  void onInit() {
    super.onInit();
    initFirebase();
    settingCall();
    if (getstorage.read('login') == true) {
      userID = (getstorage.read("UserID") ?? "").toString();
      userName = (getstorage.read("UserName") ?? "").toString();
      final savedProfile = (getstorage.read("UserProfile") ?? "").toString();
      userProfile.value = savedProfile.isNotEmpty ? "$savedProfile?t=${DateTime.now().millisecondsSinceEpoch}" : "";
      final rawCoins = getstorage.read("UserCoins");
      userCoins.value = rawCoins is int ? rawCoins : (num.tryParse("${rawCoins ?? 0}")?.toInt() ?? 0);
      userGender = (getstorage.read("Gender") ?? "").toString();
      userBio = (getstorage.read("UserBio") ?? "").toString();
      userDOB = (getstorage.read("UserDOB") ?? "").toString();
      isVip.value = parseSafeBool(getstorage.read("isVip"));
      isAppAdmin.value = parseSafeBool(getstorage.read("isAppAdmin"));
      isAppAgent.value = parseSafeBool(getstorage.read("isAppAgent"));
      userVipLevel.value = (num.tryParse("${getstorage.read("userVipLevel") ?? 0}")?.toInt() ?? 0);
      currentPendant.value = (getstorage.read("currentPendant") ?? "").toString();
      updateFCM();
    }
    _connectGlobalSocket();
  }

  String _connectedSocketUserId = "";

  void ensureGlobalSocketConnected() {
    if (userID.isNotEmpty && _connectedSocketUserId != userID) {
      _connectGlobalSocket();
    }
  }

  void _connectGlobalSocket() {
    _connectedSocketUserId = userID;
    try {
      socketOrNull?.disconnect();
      socketOrNull?.dispose();
    } catch (_) {}
    final token = (getstorage.read("authToken") ?? "").toString().trim();
    final builder = io.OptionBuilder()
        .setTransports(['websocket'])
        .enableForceNew()
        .setQuery({"globalRoom": userID});
    if (token.isNotEmpty) {
      builder
          .setAuth({'token': token})
          .setExtraHeaders({'Authorization': 'Bearer $token'});
    }
    final s = io.io(Constant.BASE_URL, builder.build());
    socket = s;

    void applyBalancePayload(dynamic data) {
      if (data is! Map) return;
      final parsedCoin = num.tryParse("${data["coin"]}")?.toInt();
      if (parsedCoin != null) {
        userCoins.value = parsedCoin;
        getstorage.write("UserCoins", userCoins.value);
      }
      final parsedDiamond = num.tryParse("${data["diamond"]}")?.toInt();
      if (parsedDiamond != null) {
        userDiamond.value = parsedDiamond;
        getstorage.write("userDiamond", userDiamond.value);
      }
      final parsedVipCoins = num.tryParse("${data["vipCoinBalance"]}")?.toInt();
      if (parsedVipCoins != null) {
        userVipCoins.value = parsedVipCoins;
      }
      final parsedStars = num.tryParse("${data["starBalance"]}")?.toInt();
      if (parsedStars != null) {
        userVipStars.value = parsedStars;
      }
    }

    s.off("vipUpdated");
    s.on("vipUpdated", (data) {
      log("Real-time VIP Updated: $data");
      if (data is Map) {
        isVip.value = parseSafeBool(data["isVip"]);
        userVipLevel.value = num.tryParse("${data["vipLevel"] ?? 0}")?.toInt() ?? 0;
        if (data["currentPendant"] != null && data["currentPendant"].toString().isNotEmpty) {
          currentPendant.value = data["currentPendant"].toString();
          getstorage.write("currentPendant", currentPendant.value);
        }
        final parsedDiamond = num.tryParse("${data["diamond"]}")?.toInt();
        if (parsedDiamond != null) {
          userDiamond.value = parsedDiamond;
          getstorage.write("userDiamond", userDiamond.value);
        }
        final parsedCoin = num.tryParse("${data["coin"]}")?.toInt();
        if (parsedCoin != null) {
          userCoins.value = parsedCoin;
          getstorage.write("UserCoins", userCoins.value);
        }
        getstorage.write("isVip", isVip.value);
        getstorage.write("userVipLevel", userVipLevel.value);
        Fluttertoast.showToast(
          msg: "🎉 Real-Time Update: VIP Level ${userVipLevel.value} Privileges Granted!",
          backgroundColor: Colors.amber,
          textColor: Colors.black,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    });

    s.off("balanceUpdated");
    s.on("balanceUpdated", applyBalancePayload);
    s.off("balanceUpdate");
    s.on("balanceUpdate", applyBalancePayload);
    s.off("walletUpdate");
    s.on("walletUpdate", applyBalancePayload);

    s.off("currencyReceived");
    s.on("currencyReceived", (data) {
      log("Real-time Currency Received: $data");
      if (data is Map) {
        final sender = data["senderName"] ?? "A user";
        final type = data["type"] ?? "coins";
        final amount = data["amount"] ?? 0;
        final customMsg = (data["message"] ?? "").toString().trim();
        final body = customMsg.isNotEmpty ? customMsg : "💰 $sender sent you $amount $type!";
        Get.snackbar(
          "💰 Transfer Received",
          body,
          snackPosition: SnackPosition.TOP,
          backgroundColor: Colors.green.shade700,
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        Fluttertoast.showToast(
          msg: body,
          backgroundColor: Colors.green,
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    });

    s.off("giftNotification");
    s.on("giftNotification", (data) {
      log("Real-time Gift Notification: $data");
      if (data is Map) {
        final sender = data["senderName"] ?? "A user";
        final giftName = data["giftName"] ?? "Gift";
        final gCount = data["count"] ?? 1;
        final msg = (data["message"] ?? "🎁 $sender sent you $giftName x$gCount!").toString();
        Get.snackbar(
          "🎁 Gift Received!",
          msg,
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF6B48FF),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
        );
        Fluttertoast.showToast(
          msg: msg,
          backgroundColor: const Color(0xFF6B48FF),
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    });

    s.off("roomInvitation");
    s.on("roomInvitation", (data) {
      log("Real-time Room Invitation: $data");
      if (data is Map) {
        final host = data["hostName"] ?? "Host";
        Fluttertoast.showToast(
          msg: "🎉 $host invited you to join their live room!",
          backgroundColor: const Color(0xFF7B3AF5),
          textColor: Colors.white,
          toastLength: Toast.LENGTH_LONG,
        );
      }
    });

    s.off("callRequest");
    s.on("callRequest", (data) {
      if (data is! Map) return;
      if (bgCall.value) {
        log("==============================");
      } else {
        Get.to(() => VideoCallreceive(
              callerName: '${data["callerName"] ?? ""}',
              callerImage: '${data["callerImage"] ?? ""}',
              callID: '${data["callId"] ?? ""}',
              receiveCallData: data,
            ));
      }
    });

    s.connect();
  }

  Future settingCall() async {
    var data = await SettingService.settingService();
    if (data != null && data.status == true && data.setting != null && data.setting!.isAppActive == true) {
      settingmodel = data;
      log("${data.status}");
      success = data.status!.obs;
      log("Success value :: ${success.value}");
      log("Setting is active or not :: ${settingmodel!.setting!.isAppActive}");
      
      final setting = settingmodel!.setting!;
      plusCoins.value = setting.coin?.toInt() ?? 0;
      plusdiamond.value = setting.diamond?.toInt() ?? 0;
      withdrawLimit.value = setting.withdrawLimit?.toInt() ?? 0;
      videoCallCharge = setting.videoCallCharge?.toInt() ?? 0;
      //// ==== StripPay ===== \\\\\
      stripActive = setting.stripeSwitch ?? false;
      stripPublishableKey = (setting.stripePublishableKey ?? "").toString();
      Stripe.publishableKey = stripPublishableKey;
      log("Stripe publishable key loaded");
      //// ==== GooglePay ===== \\\\
      googlepayActive.value = setting.googlePlaySwitch ?? true;
      ///// ====== RazorPay ==== \\\\
      razorPayActive = setting.razorPay ?? false;
      appId = setting.agoraKey ?? "";
      getstorage.write("agoraKey", appId);
      privacyPolicyLink = setting.privacyPolicyLink ?? "";
      termAndCondition = setting.termAndCondition ?? "";
      contactSupport = setting.contactSupport ?? "";
      howToWithdraw = setting.howToWithdraw ?? "";
      // Feature flags from admin panel
      isStoryActive = settingmodel!.setting!.isStory ?? true;
      isQRCodeActive = settingmodel!.setting!.isQRCode ?? true;
      isVerificationActive = settingmodel!.setting!.isVerification ?? true;
      isHashtagsActive = settingmodel!.setting!.isHashtags ?? true;
      isVideoCallActive = settingmodel!.setting!.isVideoCall ?? true;
      isLiveStreamingActive = settingmodel!.setting!.isLiveStreaming ?? true;
      isMessageRequestActive = settingmodel!.setting!.isMessageRequest ?? true;
      isPKBattleActive = settingmodel!.setting!.isPKBattle ?? false;
      isAICaptionActive = settingmodel!.setting!.isAICaption ?? false;
      isWatermarkActive = settingmodel!.setting!.isWatermark ?? false;
      isAdActive = settingmodel!.setting!.isAdActive ?? false;
      isContentFilteringActive = settingmodel!.setting!.isContentFiltering ?? false;
      isMultiLiveActive = settingmodel!.setting!.isMultiLive ?? false;
      isAudioBoardActive = settingmodel!.setting!.isAudioBoard ?? false;
      admobBannerId = settingmodel!.setting!.admobBannerId ?? '';
      admobInterstitialId = settingmodel!.setting!.admobInterstitialId ?? '';
      log("plusCoins:- ${plusCoins.value} plusdiamond:- ${plusdiamond.value} videoCallCharge:-$videoCallCharge");
      
      profileData = await UserProfileServices().userProfileServices(userID, userID);
      
      if (profileData == null || profileData["message"] == "Login user not exist") {
        getstorage.write("login", false);
        Get.offAllNamed(Routes.LOGIN);
      } else if (getstorage.read('login') == true) {
        branchIOController.listenDynamicLinks();
        profileGet();
      } else {
        Get.offAllNamed(Routes.LOGIN);
      }
    } else {
      notActive.value = true;
      Fluttertoast.showToast(
          msg: "Network Error: Unable to connect to Chat All U Can services.",
          toastLength: Toast.LENGTH_LONG,
          gravity: ToastGravity.BOTTOM,
          backgroundColor: Colors.red,
          textColor: Colors.white);
      // Fallback to login if not active or network failed
      Future.delayed(const Duration(seconds: 3), () {
        Get.offAllNamed(Routes.LOGIN);
      });
    }
  }

  Future updateFCM() async {
    var data = await UpdateFCMServices().updateFCMServices();
    updatefcmModel = data;
  }

  //// ====== FireBase Notification ======= \\\\\
  Future profileGet() async {
    profileData = await UserProfileServices().userProfileServices(userID, userID);
    final userProfileMap = (profileData is Map && profileData["userProfile"] is Map)
        ? profileData["userProfile"] as Map
        : null;
    final isBlocked = parseSafeBool(userProfileMap?["isBlock"]);
    final isLoggedIn = getstorage.read('login') == true;

    if (profileData is Map &&
        profileData["status"] == true &&
        userProfileMap != null &&
        isLoggedIn &&
        !isBlocked) {
      userCoins.value = num.tryParse("${userProfileMap["coin"] ?? 0}")?.toInt() ?? 0;

      // Update global verification status
      isVerified.value = parseSafeBool(userProfileMap["isVerified"]);
      log("Global isVerified status set to: ${isVerified.value}");

      userDiamond.value = num.tryParse("${userProfileMap["diamond"] ?? 0}")?.toInt() ?? 0;
      getstorage.write("UserCoins", userCoins.value);
      getstorage.write("userDiamond", userDiamond.value);
      if (notificationVisit.value == false && branchIOVisit.value == false) {
        final verified18 = await AgeVerificationDialog.ensureVerified();
        if (verified18) {
          Get.offAll(const MyApp());
        }
      }
    } else if (!isLoggedIn && (userProfileMap == null || !isBlocked)) {
      Get.offAllNamed(Routes.LOGIN);
    } else {
      if (isBlocked) {
        userBlock.value = true;
      }
      log("============>>> Status =${profileData is Map ? profileData["status"] : null}");
    }
  }

  initFirebase() async {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    NotificationSettings settings = await messaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    try {
      FirebaseMessaging messaging = FirebaseMessaging.instance;
      await messaging.getToken().then((value) {
        fcmToken = value ?? '';
        log("Fcm Token :: $fcmToken");
      });
    } catch (e) {
      log("Error FCM token: $e");
    }
    RemoteMessage? initialMessage = await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      log("notificationVisit with start :- ${notificationVisit.value}");
      notificationVisit.value = !notificationVisit.value;
      log("notificationVisit with SetState :- ${notificationVisit.value}");
      handleMessage(initialMessage);
    }

    FirebaseMessaging.onMessageOpenedApp.listen((event) {
      log("this is event log :- $event");
      handleMessage(event);
    });

    FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) {
        log('Got a message whilst in the foreground!');
        log('Message data: ${message.data}');

        if (message.notification != null) {
          log('Message also contained a notification: ${message.notification}');
        }
        const AndroidInitializationSettings initializationSettingsAndroid =
            AndroidInitializationSettings('mipmap/ic_launcher');
        flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
        flutterLocalNotificationsPlugin
            ?.initialize(const InitializationSettings(android: initializationSettingsAndroid),
                onDidReceiveNotificationResponse: (payload) {
          log("payload is:- $payload");
          handleMessage(message);
        });
        _showNotificationWithSound(message);
      },
    );
  }

  Future<void> handleMessage(RemoteMessage message) async {
    if (message.data['type'] == 'ADMIN') {
      Get.to(() => const NotificationScreen());
    } else if (message.data['type'] == 'CHAT') {
      Get.to(() => MessageShow(
          images: message.data['senderProfileImage'],
          name: message.data['senderName'],
          userId2: message.data["senderId"],
          chatRoomId: message.data["chatRoom"],
          senderId: userID));
    } else if (message.data['type'] == 'LIVE') {
      log("followstatus :: ${message.data["followstatus"]}");

      Get.to(
        () => LiveStreamingScreen(
          token: "${message.data["token"]}",
          channelName: "${message.data["channel"]}",
          liveUserId: "${message.data["_id"]}",
          clientRole: ClientRoleType.clientRoleAudience,
          liveStreamingId: "${message.data["liveStreamingId"]}",
          liveUserName: "${message.data["name"]}",
          liveUserImage: "${message.data["profileImage"]}",
          mongoId: "${message.data["mongoId"]}",
          userCoin: '${message.data["diamond"]}',
          followStatus: '',
          isMultiLive: message.data["isMultiLive"] == "true" || message.data["isMultiLive"] == true,
          isAudioLive: message.data["isAudioLive"] == "true" || message.data["isAudioLive"] == true,
        ),
      );
    }
  }

  Future _showNotificationWithSound(RemoteMessage message) async {
    final notif = message.notification;
    if (notif == null && message.data.isEmpty) return;
    final title = notif?.title ?? (message.data['title']?.toString() ?? 'Chat All U Can');
    final body = notif?.body ?? (message.data['body']?.toString() ?? message.data['message']?.toString() ?? '');
    if (title.isEmpty && body.isEmpty) return;

    var androidPlatformChannelSpecifics = const AndroidNotificationDetails(
      '0',
      'tiki_india',
      channelDescription: 'hello',
      //  icon: 'mipmap/ic_launcher',
      importance: Importance.max,
      priority: Priority.high,
    );

    var platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
    );
    await flutterLocalNotificationsPlugin?.show(
      message.hashCode,
      title,
      body,
      platformChannelSpecifics,
      payload: 'Custom_Sound',
    );
  }
}
