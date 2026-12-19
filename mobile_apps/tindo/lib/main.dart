import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:chat_all_u_can/app/services/diag_log.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'app/data/APP_variables/AppVariable.dart';
import 'app/data/APP_variables/payment_releted.dart';
import 'app/routes/app_pages.dart';
import 'package:chat_all_u_can/app/modules/My_App/views/global_room_overlay.dart';

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) => true;
  }
}

Future<void> backgroundNotification(RemoteMessage message) async {
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Container();
  };
  RenderErrorBox.backgroundColor = Colors.transparent;
  RenderErrorBox.textStyle = ui.TextStyle(color: Colors.transparent);
  await messaging.requestPermission(
    alert: true,
    announcement: false,
    badge: true,
    carPlay: false,
    criticalAlert: false,
    provisional: false,
    sound: true,
  );

  log('Got a message whilst in the foreground!');
  log('Message data: ${message.data}');

  if (message.notification != null) {
    log('Message also contained a notification: ${message.notification}');
  }
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings("@drawable/ic_launcher");
  flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  flutterLocalNotificationsPlugin?.initialize(const InitializationSettings(android: initializationSettingsAndroid),
      onDidReceiveBackgroundNotificationResponse: (message) {
    log("background opened response");
  });
  var androidPlatformChannelSpecifics = const AndroidNotificationDetails(
    '0',
    'tiki_india',
    channelDescription: 'hello',
    importance: Importance.max,
    icon: "@drawable/ic_launcher",
    priority: Priority.high,
  );

  var platformChannelSpecifics = NotificationDetails(
    android: androidPlatformChannelSpecifics,
  );
  await flutterLocalNotificationsPlugin?.show(
    message.hashCode,
    message.notification!.title.toString(),
    message.notification!.body.toString(),
    platformChannelSpecifics,
    payload: 'Custom_Sound',
  );
}

Future<void> main() async {
  HttpOverrides.global = MyHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  
  // OPTIMIZATION: Restore system overlays in a post-frame callback to prevent 
  // Android Accessibility Floating Menu (Ashy Overlay) from auto-triggering.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  });

  await Firebase.initializeApp();
  await GetStorage.init();
  //// ==== Branch IO ====== \\\\
  if (Platform.isAndroid) {
    // FlutterBranchSdk.validateSDKIntegration();
  }
  //// ====== Identity ======== \\\\\\\
  DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
  if (Platform.isAndroid) {
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    androidId = androidInfo.id;
  } else if (Platform.isIOS) {
    IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
    androidId = iosInfo.identifierForVendor ?? "";
  }
  log("Android Id :: $androidId");
  //// ====== fcm Token ======== \\\\\\\
  ///************** FCM token ************************\\\
  try {
    FirebaseMessaging messaging = FirebaseMessaging.instance;
    await messaging.getToken().then((value) {
      fcmToken = value!;
      log("Fcm Token :: $fcmToken");
    });
  } catch (e) {
    log("Error FCM token: $e");
  }
  FirebaseMessaging.onBackgroundMessage(backgroundNotification);
  log("FCM == $fcmToken");

  //// ====== StripePey ======== \\\\\\\
  Stripe.publishableKey = stripPublishableKey;

  if (getstorage.read('login') == true) {
    // Early session loading to prevent race conditions in feed initialization
    userID = getstorage.read("UserID") ?? "";
    userUniqueId = (getstorage.read("UserUniqueId") ?? "").toString();
    userName = getstorage.read("UserName") ?? "";
    userProfile.value = getstorage.read("UserProfile") ?? "";
    if (getstorage.read("UserCoins") != null) {
      if (getstorage.read("UserCoins") is int) {
        userCoins.value = getstorage.read("UserCoins");
      } else {
        userCoins.value = double.parse(getstorage.read("UserCoins").toString()).toInt();
      }
    }
    userGender = getstorage.read("Gender") ?? "";
    userBio = getstorage.read("UserBio") ?? "";
    userDOB = getstorage.read("UserDOB") ?? "";
    appId = getstorage.read("agoraKey") ?? "";
    appCertificate = getstorage.read("agoraCertificate") ?? "";
    isAppAdmin.value = parseSafeBool(getstorage.read("isAppAdmin"));
    isAppAgent.value = parseSafeBool(getstorage.read("isAppAgent"));
    isVip.value = parseSafeBool(getstorage.read("isVip"));
    log("Early Session Loaded: UserID=$userID");
  } else {
    getstorage.write('login', false);
  }
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
  ));
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    log("Global FlutterError: ${details.exceptionAsString()}\n${details.stack}");
    DiagLog.send("DART_FLUTTER_ERROR", "${details.exceptionAsString()}\n${details.stack}");
  };
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    DiagLog.send("DART_PLATFORM_ERROR", "$error\n$stack");
    return true;
  };
  ErrorWidget.builder = (FlutterErrorDetails details) {
    log("Global ErrorWidget caught: ${details.exceptionAsString()}\n${details.stack}");
    DiagLog.send("DART_ERROR_WIDGET", "${details.exceptionAsString()}\n${details.stack}");
    return const SizedBox.shrink();
  };

  runZonedGuarded(() {
    runApp(
    GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: "Chat All U Can",
        builder: (context, child) {
          return Stack(
            children: [
              if (child != null) child,
              const GlobalRoomOverlay(),
            ],
          );
        },
        theme: ThemeData(
          scaffoldBackgroundColor: Colors.black,
          canvasColor: Colors.black, // Ensures navigation transitions are black
          brightness: Brightness.dark,
          dividerColor: ThemeColor.colorGrey,
          hintColor: ThemeColor.textGray,
          disabledColor: ThemeColor.colorGrey2,
          colorScheme: const ColorScheme.dark(
            surface: Colors.black, 
            background: Colors.black,
            primary: ThemeColor.purple,
            secondary: ThemeColor.pink,
            onSurface: ThemeColor.offwhite,
          ),
          chipTheme: const ChipThemeData(
            backgroundColor: ThemeColor.white10,
            selectedColor: Color(0x1AFF2D55),
            labelStyle: TextStyle(color: ThemeColor.offwhite),
            secondaryLabelStyle: TextStyle(color: Color(0xFFFF2D55)),
          ),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.white),
            titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
          ),
        ),
        darkTheme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: Colors.black,
          canvasColor: Colors.black,
          dividerColor: ThemeColor.colorGrey,
          hintColor: ThemeColor.textGray,
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.black,
            elevation: 0,
            iconTheme: IconThemeData(color: Colors.white),
            titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
          ),
          brightness: Brightness.dark,
        ),
        themeMode: ThemeMode.dark,
        initialRoute: AppPages.initial,
        getPages: AppPages.routes,
       ),
    ),
  );
  }, (error, stack) {
    DiagLog.send("DART_ZONE_ERROR", "$error\n$stack");
  });
}

// User Id :: 64c8fb4d21ebc033de318884