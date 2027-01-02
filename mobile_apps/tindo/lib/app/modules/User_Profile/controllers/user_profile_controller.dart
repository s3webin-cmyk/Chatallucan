import 'dart:developer';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/getuser_profile_model.dart';

import '../../../API_Services/edite_profile_service.dart';
import '../../../API_Services/userprofile_services.dart';
import '../../../data/APP_variables/AppVariable.dart';

class UserProfileController extends GetxController {
  var isLoding = true.obs;
  var postLoding = false.obs;
  var profileData;
  RxBool isPostNull = false.obs;
  GetUserProfileModel? getUserProfileModel;

  @override
  void onInit() {
    profileget();
    super.onInit();
  }

  profileget() async {
    log("message:::::::::::");
    profileData =
        await UserProfileServices().userProfileServices(userID, userID);
    applyProfileData(profileData);
  }

  void applyProfileData(dynamic data) {
    if (data == null || data is! Map) {
      isLoding.value = false;
      return;
    }
    profileData = data;
    getUserProfileModel = GetUserProfileModel.fromJson(profileData);

    if (getUserProfileModel?.userProfile?.userPost?.isEmpty ?? true) {
      isPostNull.value = true;
    } else {
      isPostNull.value = false;
    }
    final userProfileMap = profileData["userProfile"];
    if (profileData["status"] == true && userProfileMap is Map) {
      isLoding.value = false;
      userCoins.value = num.tryParse("${userProfileMap["coin"] ?? 0}")?.toInt() ?? 0;

      if (userProfileMap["diamond"] != null) {
        userDiamond.value = num.tryParse("${userProfileMap["diamond"]}")?.toInt() ?? userDiamond.value;
      }
      userVipCoins.value = num.tryParse("${userProfileMap["vipCoinBalance"] ?? 0}")?.toInt() ?? 0;
      userVipStars.value = num.tryParse("${userProfileMap["starBalance"] ?? 0}")?.toInt() ?? 0;

      isVerified.value = parseSafeBool(userProfileMap["isVerified"]);
      userTotalViews.value = num.tryParse("${userProfileMap["totalViews"] ?? 0}")?.toInt() ?? 0;
      userLevel.value = num.tryParse("${userProfileMap["level"] ?? 1}")?.toInt() ?? 1;
      userSpentCoin.value = num.tryParse("${userProfileMap["spentCoin"] ?? 0}")?.toInt() ?? 0;
      userPurchasedCoin.value = num.tryParse("${userProfileMap["purchasedCoin"] ?? 0}")?.toInt() ?? 0;
      isVip.value = parseSafeBool(userProfileMap["isVip"]);
      userVipLevel.value = num.tryParse("${userProfileMap["vipLevel"] ?? 0}")?.toInt() ?? 0;
      userVipExp.value = num.tryParse("${userProfileMap["vipExp"] ?? 0.0}")?.toDouble() ?? 0.0;
      currentPendant.value = (userProfileMap["currentPendant"] ?? "").toString();
      String rawFrame = (userProfileMap["currentFrame"] ?? "").toString();
      if (rawFrame.isEmpty && userVipLevel.value > 0) {
        rawFrame = "vip_badge_${userVipLevel.value}";
      }
      getstorage.write("isVip", isVip.value);
      getstorage.write("userVipLevel", userVipLevel.value);
      getstorage.write("currentPendant", currentPendant.value);
      getstorage.write("currentFrame", rawFrame);
      getstorage.write("chatBubble", (userProfileMap["chatBubble"] ?? "").toString());
      getstorage.write("equippedEntryAnimation", (userProfileMap["equippedEntryAnimation"] ?? "").toString());

      bool adminStatus = parseSafeBool(userProfileMap["isAppAdmin"]) ||
          parseSafeBool(userProfileMap["isAdmin"]);
      isAppAdmin.value = adminStatus;
      getstorage.write("isAppAdmin", adminStatus);

      bool agentStatus = parseSafeBool(userProfileMap["isAgent"]);
      isAppAgent.value = agentStatus;
      getstorage.write("isAppAgent", agentStatus);

      if (userProfileMap["profileImage"] != null) {
        String pImg = userProfileMap["profileImage"].toString();
        getstorage.write("UserProfile", pImg);
        userProfile.value = "$pImg?t=${DateTime.now().millisecondsSinceEpoch}";
        userProfile.refresh();
      }
      if (userProfileMap["name"] != null) {
        userName = userProfileMap["name"].toString();
        getstorage.write("UserName", userName);
      }
      if (userProfileMap["email"] != null) {
        getstorage.write("UserEmail", userProfileMap["email"].toString());
      }
      if (userProfileMap["bio"] != null) {
        userBio = userProfileMap["bio"].toString();
        getstorage.write("UserBio", userBio);
      }
      if (userProfileMap["gender"] != null) {
        userGender = userProfileMap["gender"].toString();
        getstorage.write("Gender", userGender);
      }
      if (userProfileMap["dob"] != null) {
        userDOB = userProfileMap["dob"].toString();
        getstorage.write("UserDOB", userDOB);
      }

      update();
      log("=====${profileData["status"]}");
    } else {
      isLoding.value = false;
    }
  }

  Future<bool> updateProfilePhoto(File imageFile) async {
    final profile = profileData?["userProfile"];
    final String name = (profile?["name"] ?? userName).toString();
    final String bio = (profile?["bio"] ?? userBio).toString();
    final String gender = (profile?["gender"] ??
            (userGender.isNotEmpty ? userGender : "Female"))
        .toString();
    final String dob = (profile?["dob"] ??
            (userDOB.isNotEmpty ? userDOB : "01/01/2000"))
        .toString();
    final String? idName = profile?["idName"]?.toString();

    userUpdateImage = imageFile;
    try {
      final data = await UpdateUserService.updateUser(
        name: name.isNotEmpty ? name : "User",
        bio: bio,
        gender: gender,
        dob: dob,
        idName: idName,
      );
      if (data != null && data["status"] == true) {
        await profileget();
        Fluttertoast.showToast(
          msg: "Profile photo updated!",
          backgroundColor: Colors.green,
          textColor: Colors.white,
        );
        return true;
      } else {
        Fluttertoast.showToast(
          msg: (data != null && data["message"] != null)
              ? data["message"].toString()
              : "Failed to update profile photo",
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
        return false;
      }
    } catch (e) {
      log("Error updating profile photo: $e");
      Fluttertoast.showToast(
        msg: "Error updating profile photo: $e",
        backgroundColor: Colors.redAccent,
        textColor: Colors.white,
      );
      return false;
    } finally {
      userUpdateImage = null;
    }
  }
}
