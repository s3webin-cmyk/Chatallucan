import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:chat_all_u_can/app/API_Services/userlocation_services.dart';

import '../../../API_Models/login_model.dart';
import '../../../API_Services/login_services.dart';
import 'package:chat_all_u_can/app/custom/AgeVerificationDialog.dart';
import '../../../data/APP_variables/AppVariable.dart';
import '../../My_App/views/my_app_view.dart';
import '../views/QuickLoginScreen.dart';
import '../../../services/remote_asset_service.dart';

class QuickLoginController extends GetxController {
  var maleUser = true.obs;
  var femaleUser = false.obs;
  var isLoading = false.obs;

  var currentAddress = "";
  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController locationController = TextEditingController();
  TextEditingController referralController = TextEditingController();
  TextEditingController otpController = TextEditingController();
  var isRegistrationRequired = true.obs;
  String? pendingIdToken;
  var isLoginMode = false.obs;
  var isOtpMode = true.obs;
  var otpSent = false.obs;
  var otpCooldown = 0.obs;
  Timer? _otpTimer;
  List<String> nicName = [
    "Edward Bailey",
    "Thomas Bailey",
    "Lily Adams",
    "Isabella Kennedy",
    "Charlotte Bailey",
    "Kennedy Marshall",
    "Jackson Edward",
  ];

  ///Tologin
  int? platform;
  String logintype = "1";
  String gender = "";

  @override
  void onInit() {
    super.onInit();
    if (Platform.isAndroid) {
      platform = 0;
    } else if (Platform.isIOS) {
      platform = 1;
    }
    userLocation();
//    location();
  }

  Future userLocation() async {
    var contry = await UserLocation.userLocation();
    log("${contry!.country}");
    locationController.text = contry.country!;
    update();
  }

  void goToRegistration() {
    isRegistrationRequired.value = true;
    isLoginMode.value = false;
    otpSent.value = false;
    otpController.clear();
    nameController.clear();
    emailController.clear();
    Get.to(() => const QuickLoginScreen());
  }

  void goToLogin() {
    isRegistrationRequired.value = false;
    isLoginMode.value = true;
    isOtpMode.value = true;
    otpSent.value = false;
    otpController.clear();
    nameController.clear();
    emailController.clear();
    Get.to(() => const QuickLoginScreen());
  }

  void _startOtpCooldown([int seconds = 60]) {
    _otpTimer?.cancel();
    otpCooldown.value = seconds;
    _otpTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (otpCooldown.value <= 1) {
        otpCooldown.value = 0;
        t.cancel();
      } else {
        otpCooldown.value--;
      }
    });
  }

  Future<void> sendEmailOtp() async {
    final email = emailController.text.trim().toLowerCase();
    if (email.isEmpty || !email.contains('@')) {
      Fluttertoast.showToast(msg: "Please enter a valid email address");
      return;
    }
    if (otpCooldown.value > 0) return;
    try {
      isLoading(true);
      final res = await LoginServices().sendEmailOtp(email: email);
      if (res["status"] == true) {
        otpSent.value = true;
        _startOtpCooldown(60);
        Fluttertoast.showToast(msg: res["message"]?.toString() ?? "OTP sent to your email.");
      } else {
        Fluttertoast.showToast(msg: res["message"]?.toString() ?? "Failed to send OTP.");
      }
    } finally {
      isLoading(false);
    }
  }

  Future<void> verifyEmailOtpLogin() async {
    final email = emailController.text.trim().toLowerCase();
    final otp = otpController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      Fluttertoast.showToast(msg: "Please enter a valid email address");
      return;
    }
    if (otp.length < 4) {
      Fluttertoast.showToast(msg: "Please enter the OTP sent to your email");
      return;
    }
    try {
      isLoading(true);
      final data = await LoginServices().verifyEmailOtp(
        email: email,
        otp: otp,
        identity: androidId,
        platformType: platform ?? (Platform.isIOS ? 1 : 0),
        fcmToken: fcmToken,
        requireExisting: true,
      );
      if (data == null) {
        Fluttertoast.showToast(msg: "Connection Error. Please try again.");
        return;
      }
      if (data.status == false) {
        if (data.isRegistrationRequired == true) {
          Fluttertoast.showToast(msg: "No account found with this email. Please sign up first.");
        } else {
          Fluttertoast.showToast(msg: data.message ?? "Invalid OTP. Please try again.");
        }
        return;
      }
      isVerified.value = parseSafeBool(data.user?.isVerified);
      final verified18 = await AgeVerificationDialog.ensureVerified();
      if (verified18) {
        Get.offAll(() => const MyApp());
      }
    } finally {
      isLoading(false);
    }
  }

  Future<void> submit() async {
    try {
      isLoading(true);
      if (femaleUser.value == true || maleUser.value == true) {
        if (nameController.text.isEmpty || emailController.text.isEmpty) {
          Fluttertoast.showToast(
              msg: "Enter Name and Email",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.BOTTOM,
              backgroundColor: Colors.white,
              textColor: Colors.black,
              fontSize: 16.0);
          return;
        }

        // Check for maleUser or femaleUser value
        if (maleUser.value) {
          gender = "male";
        } else {
          gender = "female";
        }

        ///=====call API====== ///

        quickLoginFemale.shuffle();
        quickLoginMale.shuffle();

        final chosen = gender == "female" ? quickLoginFemale.first : quickLoginMale.first;
        File file = await RemoteAssetService.instance.writeTempAvatarFile(chosen);

        LoginModel? data;
        if (isRegistrationRequired.value) {
          data = await LoginServices().signupServices(
            identity: androidId,
            platformType: platform!,
            fcmToken: fcmToken,
            loginType: logintype,
            email: emailController.text.trim().toLowerCase(),
            username: nameController.text,
            country: locationController.text,
            gender: gender,
            agentCode: referralController.text,
            profileImage: file,
            idToken: pendingIdToken,
          );
        } else {
          data = await LoginServices().loginServices(
            identity: androidId,
            platformType: platform!,
            fcmToken: fcmToken,
            loginType: logintype,
            email: emailController.text.trim().toLowerCase(),
            username: nameController.text,
            country: locationController.text,
            gender: gender,
            profileImage: file,
            idToken: pendingIdToken,
          );
        }

        if (data != null && data.status == true) {
          isVerified.value = parseSafeBool(data.user?.isVerified);
          final verified18 = await AgeVerificationDialog.ensureVerified();
          if (verified18) {
            Get.offAll(const MyApp());
          }
        } else {
          Fluttertoast.showToast(
              msg: (data != null && data.message != null) ? data.message! : "Connection Error. Please try again.",
              toastLength: Toast.LENGTH_SHORT,
              gravity: ToastGravity.BOTTOM,
              backgroundColor: Colors.white,
              textColor: Colors.black,
              fontSize: 16.0);
        }
      } else {
        Fluttertoast.showToast(
            msg: "Select Your gender",
            toastLength: Toast.LENGTH_SHORT,
            gravity: ToastGravity.BOTTOM,
            timeInSecForIosWeb: 1,
            backgroundColor: Colors.white,
            textColor: Colors.black,
            fontSize: 16.0);
      }
    } catch (e) {
      log("Submit error: $e");
    } finally {
      isLoading(false);
    }
  }

  Future<void> checkQuickLogin() async {
    try {
      isLoading(true);
      if (emailController.text.isEmpty) {
        Fluttertoast.showToast(msg: "Please enter your email to login");
        return;
      }
      LoginModel? data = await LoginServices().loginServices(
        identity: androidId,
        platformType: platform ?? (Platform.isIOS ? 1 : 0),
        fcmToken: fcmToken,
        loginType: logintype,
        email: emailController.text.trim().toLowerCase(),
        username: "",
        country: "",
        gender: "",
        requireExisting: true,
      );
      if (data == null) {
        Fluttertoast.showToast(msg: "Connection Error. Please try again.");
        return;
      }
      if (data.status == false) {
        if (data.isRegistrationRequired == true) {
          // If we are already on QuickLoginScreen, don't redirect, just show message
          Fluttertoast.showToast(msg: "No account found with this email. Please create a new account.");
        } else {
          // Likely blocked or other error
          final msg = data.message ?? "Your account has been restricted. Please contact support.";
          if (Get.overlayContext != null) {
            Get.defaultDialog(
              title: "Access Denied",
              middleText: msg,
              textConfirm: "OK",
              confirmTextColor: Colors.white,
              onConfirm: () => Get.back(),
            );
          } else {
            Fluttertoast.showToast(msg: msg);
          }
        }
      } else if (data.user?.name == "" || data.user?.country == "") {
        Get.to(() => const QuickLoginScreen());
      } else {
        isVerified.value = parseSafeBool(data.user?.isVerified);
        final verified18 = await AgeVerificationDialog.ensureVerified();
        if (verified18) {
          Get.offAll(() => const MyApp());
        }
      }
      log("User name get :: ${data.user?.name}");
    } finally {
      isLoading(false);
    }
  }

  /// Image Piker
  File? proImage;

  Future cameraImage() async {
    try {
      final imagepike = await ImagePicker().pickImage(source: ImageSource.camera);
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      proImage = imageTeam;
      update();
      Get.back();
    } on PlatformException catch (e) {
      log("$e");
    }
  }

  Future pickImage() async {
    try {
      final imagepike = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (imagepike == null) return;

      final imageTeam = File(imagepike.path);
      proImage = imageTeam;
      update();
      Get.back();
    } on PlatformException catch (e) {
      log("fail $e");
    }
  }

  void chooseName() {
    nicName.shuffle();
    nameController.text = nicName[0];
    update();
  }

  @override
  void onClose() {
    _otpTimer?.cancel();
    nameController.dispose();
    emailController.dispose();
    locationController.dispose();
    referralController.dispose();
    otpController.dispose();
    super.onClose();
  }
}
