import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';

import '../../../API_Services/login_services.dart';
import '../../../API_Services/userlocation_services.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../views/my_app_view.dart';
import '../../ads/app_ads.dart';
import '../../Splash_Screen/controllers/QuickLogincontrooler.dart';
import '../../Splash_Screen/views/QuickLoginScreen.dart';
import '../../../API_Models/login_model.dart';
import '../../../services/remote_asset_service.dart';

class MyAppController extends GetxController {
  //TODO: Implement MyAppController

  final googleSignIn = GoogleSignIn();
  GoogleSignInAccount? _user;
  GoogleSignInAccount get user => _user!;
  var tabIndex = 1;
  int? platform;
  String? userCountry;
  @override
  void onInit() {
    super.onInit();
    AppInterstitialAd.load();
    if (Platform.isAndroid) {
      platform = 0;
    } else if (Platform.isIOS) {
      platform = 1;
    }
  }

  void changeTabIndex(int index) {
    AppInterstitialAd.show();
    tabIndex = index;
    update();
  }

  Future userLocation() async {
    var contry = await UserLocation.userLocation();
    log("${contry!.country}");
    userCountry = contry.country!;
    update();
  }

  Future googleLogin() async {
    await userLocation();
    try {
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;
      _user = googleUser;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(accessToken: googleAuth.accessToken, idToken: googleAuth.idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (FirebaseAuth.instance.currentUser != null) {
        final String? firebaseIdToken = await FirebaseAuth.instance.currentUser?.getIdToken();

        ///=====call API====== ///

        googleLoginImage.shuffle();

        File file = await RemoteAssetService.instance.writeTempAvatarFile(googleLoginImage.first);

        final safeGoogleName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : user.email.split('@').first;

        LoginModel? data = await LoginServices().loginServices(
          identity: androidId,
          platformType: platform!,
          fcmToken: fcmToken,
          loginType: "1",
          email: user.email,
          username: safeGoogleName,
          country: userCountry ?? "India",
          profileImage: file,
          gender: '',
          idToken: (firebaseIdToken != null && firebaseIdToken.isNotEmpty)
              ? firebaseIdToken
              : googleAuth.idToken,
        );

        if (data != null) {
          if (data.status == false) {
            if (data.isRegistrationRequired == true) {
              QuickLoginController quickLoginController = Get.put(QuickLoginController());
              quickLoginController.isRegistrationRequired.value = true;
              quickLoginController.nameController.text = safeGoogleName;
              quickLoginController.pendingIdToken = (firebaseIdToken != null && firebaseIdToken.isNotEmpty)
                  ? firebaseIdToken
                  : googleAuth.idToken;
              Get.to(() => const QuickLoginScreen());
            } else {
              Fluttertoast.showToast(
                  msg: data.message ?? "Login failed",
                  toastLength: Toast.LENGTH_LONG,
                  gravity: ToastGravity.CENTER,
                  backgroundColor: Colors.red,
                  textColor: Colors.white,
                  fontSize: 16.0);
            }
          } else if (data.status == true) {
            Get.offAll(const MyApp());
          }
        }
      }
    } on FirebaseAuthException catch (e) {
      log(e.code);
    }
  }

  Future logOut() async {
    try {
      if (await googleSignIn.isSignedIn()) {
        await googleSignIn.signOut();
      }
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      log("Logout error: $e");
    }
  }
}
