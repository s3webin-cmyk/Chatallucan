import 'dart:developer';

import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/getuser_profile_model.dart';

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
    if (profileData == null) {
      isLoding.value = false;
      return;
    }
    getUserProfileModel = GetUserProfileModel.fromJson(profileData);

    if (getUserProfileModel?.userProfile?.userPost?.isEmpty ?? true) {
      isPostNull.value = true;
    } else {
      isPostNull.value = false;
    }
    if (profileData != null && profileData["status"] == true) {
      isLoding.value = false;
      if (profileData["userProfile"]["coin"] is int) {
        userCoins.value = profileData["userProfile"]["coin"];
      } else {
        userCoins.value = double.parse(profileData["userProfile"]["coin"].toString()).toInt();
      }

      if (profileData["userProfile"]["diamond"] != null) {
        if (profileData["userProfile"]["diamond"] is int) {
          userDiamond.value = profileData["userProfile"]["diamond"];
        } else {
          userDiamond.value = double.parse(profileData["userProfile"]["diamond"].toString()).toInt();
        }
      }
      userVipCoins.value = int.tryParse((profileData["userProfile"]["vipCoinBalance"] ?? 0).toString()) ?? 0;
      userVipStars.value = int.tryParse((profileData["userProfile"]["starBalance"] ?? 0).toString()) ?? 0;

      isVerified.value = parseSafeBool(profileData["userProfile"]["isVerified"]);
      userTotalViews.value = (profileData["userProfile"]["totalViews"] ?? 0).toInt();
      userLevel.value = (profileData["userProfile"]["level"] ?? 1).toInt();
      userSpentCoin.value = (profileData["userProfile"]["spentCoin"] ?? 0).toInt();
      userPurchasedCoin.value = (profileData["userProfile"]["purchasedCoin"] ?? 0).toInt();
      isVip.value = parseSafeBool(profileData["userProfile"]["isVip"]);
      userVipLevel.value = (profileData["userProfile"]["vipLevel"] ?? 0).toInt();
      userVipExp.value = double.parse((profileData["userProfile"]["vipExp"] ?? 0.0).toString());
      currentPendant.value = profileData["userProfile"]["currentPendant"] ?? "";
      String rawFrame = (profileData["userProfile"]["currentFrame"] ?? "").toString();
      if (rawFrame.isEmpty && userVipLevel.value > 0) {
        rawFrame = "vip_badge_${userVipLevel.value}";
      }
      getstorage.write("isVip", isVip.value);
      getstorage.write("userVipLevel", userVipLevel.value);
      getstorage.write("currentPendant", currentPendant.value);
      getstorage.write("currentFrame", rawFrame);
      getstorage.write("chatBubble", (profileData["userProfile"]["chatBubble"] ?? "").toString());
      getstorage.write("equippedEntryAnimation", (profileData["userProfile"]["equippedEntryAnimation"] ?? "").toString());

      bool adminStatus = parseSafeBool(profileData["userProfile"]["isAppAdmin"]) ||
          parseSafeBool(profileData["userProfile"]["isAdmin"]);
      isAppAdmin.value = adminStatus;
      getstorage.write("isAppAdmin", adminStatus);

      bool agentStatus = parseSafeBool(profileData["userProfile"]["isAgent"]);
      isAppAgent.value = agentStatus;
      getstorage.write("isAppAgent", agentStatus);

      if (profileData["userProfile"]["profileImage"] != null) {
        String pImg = profileData["userProfile"]["profileImage"].toString();
        getstorage.write("UserProfile", pImg);
        userProfile.value = "$pImg?t=${DateTime.now().millisecondsSinceEpoch}";
        userProfile.refresh();
      }
      if (profileData["userProfile"]["name"] != null) {
        userName = profileData["userProfile"]["name"].toString();
        getstorage.write("UserName", userName);
      }
      if (profileData["userProfile"]["email"] != null) {
        getstorage.write("UserEmail", profileData["userProfile"]["email"].toString());
      }
      if (profileData["userProfile"]["bio"] != null) {
        userBio = profileData["userProfile"]["bio"].toString();
        getstorage.write("UserBio", userBio);
      }
      if (profileData["userProfile"]["gender"] != null) {
        userGender = profileData["userProfile"]["gender"].toString();
        getstorage.write("Gender", userGender);
      }
      if (profileData["userProfile"]["dob"] != null) {
        userDOB = profileData["userProfile"]["dob"].toString();
        getstorage.write("UserDOB", userDOB);
      }

      update();
      log("=====${profileData["status"]}");
    }
  }
}
