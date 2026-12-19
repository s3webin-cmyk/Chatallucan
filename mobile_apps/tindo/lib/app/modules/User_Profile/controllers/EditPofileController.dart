import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';

import 'package:get/get.dart';

import '../../../API_Services/edite_profile_service.dart';

class EditProfileController extends GetxController {
  Future updateUser(String name, String bio, String gender, String dob) async {
    Get.showOverlay(
      asyncFunction: () async {
        try {
          var data = await UpdateUserService.updateUser(
              name: name, bio: bio, gender: gender, dob: dob);
          log("Update User Result: $data");
          if (data != null) {
            userUpdateImage = null; // Clear image state on success
            Fluttertoast.showToast(
              msg: "Profile updated successfully!",
              backgroundColor: ThemeColor.pink,
              textColor: Colors.white,
            );
            try {
              if (Get.isRegistered<UserProfileController>()) {
                Get.find<UserProfileController>().profileget();
              }
            } catch (_) {}
            Get.back();
          } else {
            Fluttertoast.showToast(
              msg: "Failed to update profile. Please try again.",
              backgroundColor: Colors.redAccent,
              textColor: Colors.white,
            );
          }
        } catch (e) {
          log("Error in updateUser: $e");
          Fluttertoast.showToast(
            msg: "Error updating profile: $e",
            backgroundColor: Colors.redAccent,
            textColor: Colors.white,
          );
        }
      },
      loadingWidget: const Center(child: CircularProgressIndicator(color: ThemeColor.pink)),
    );
  }
}
