import 'dart:developer';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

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
  final isGoogleLoading = false.obs;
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
    try {
      var contry = await UserLocation.userLocation();
      if (contry?.country != null && contry!.country!.trim().isNotEmpty) {
        log("${contry.country}");
        userCountry = contry.country!;
        update();
      } else {
        userCountry ??= "India";
      }
    } catch (e) {
      log("userLocation error: $e");
      userCountry ??= "India";
    }
  }

  void _showGoogleError(String msg) {
    Fluttertoast.showToast(
      msg: msg,
      toastLength: Toast.LENGTH_LONG,
      gravity: ToastGravity.CENTER,
      backgroundColor: Colors.red,
      textColor: Colors.white,
      fontSize: 16.0,
    );
  }

  Future googleLogin() async {
    if (isGoogleLoading.value) return null;
    isGoogleLoading.value = true;
    try {
      await userLocation();
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        _showGoogleError("Google sign-in cancelled.");
        return null;
      }
      _user = googleUser;
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(accessToken: googleAuth.accessToken, idToken: googleAuth.idToken);
      await FirebaseAuth.instance.signInWithCredential(credential);
      if (FirebaseAuth.instance.currentUser != null) {
        final String? firebaseIdToken = await FirebaseAuth.instance.currentUser?.getIdToken();

        ///=====call API====== ///

        googleLoginImage.shuffle();

        File? file;
        try {
          file = await RemoteAssetService.instance.writeTempAvatarFile(googleLoginImage.first);
        } catch (e) {
          log("Google avatar temp file error: $e");
        }

        final safeGoogleName = (user.displayName != null && user.displayName!.trim().isNotEmpty)
            ? user.displayName!.trim()
            : user.email.split('@').first;

        LoginModel? data = await LoginServices().loginServices(
          identity: androidId,
          platformType: platform ?? (Platform.isIOS ? 1 : 0),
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

        if (data == null) {
          _showGoogleError("Connection Error. Please try again.");
        } else if (data.status == false) {
          if (data.isRegistrationRequired == true) {
            QuickLoginController quickLoginController = Get.put(QuickLoginController());
            quickLoginController.isRegistrationRequired.value = true;
            quickLoginController.nameController.text = safeGoogleName;
            quickLoginController.pendingIdToken = (firebaseIdToken != null && firebaseIdToken.isNotEmpty)
                ? firebaseIdToken
                : googleAuth.idToken;
            Get.to(() => const QuickLoginScreen());
          } else {
            _showGoogleError(data.message ?? "Login failed");
          }
        } else if (data.status == true) {
          Get.offAll(const MyApp());
        }
      } else {
        _showGoogleError("Firebase Google sign-in failed. Please try again.");
      }
    } on PlatformException catch (e) {
      log("Google sign-in PlatformException: ${e.code} ${e.message}");
      final details = "${e.code} ${e.message ?? ''}";
      if (details.contains("10:") || details.contains("sign_in_failed")) {
        _showGoogleError("Google Sign-In configuration error (10). Register release SHA-1 in Firebase Console & update google-services.json.");
      } else {
        _showGoogleError(e.message ?? "Google Sign-In failed (${e.code}).");
      }
    } on FirebaseAuthException catch (e) {
      log("Google sign-in FirebaseAuthException: ${e.code} ${e.message}");
      _showGoogleError(e.message ?? "Authentication failed (${e.code}).");
    } catch (e) {
      log("Google sign-in error: $e");
      _showGoogleError("Google Sign-In error: $e");
    } finally {
      isGoogleLoading.value = false;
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
