import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/family_services.dart';
import 'package:chat_all_u_can/app/API_Models/family_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/controllers/user_profile_controller.dart';

class FamilyController extends GetxController {
  var isLoading = false.obs;
  var myFamily = Rxn<Family>();
  var allFamilies = <Family>[].obs;

  @override
  void onInit() {
    fetchMyFamily();
    fetchAllFamilies();
    super.onInit();
  }

  void applyMyFamilyResponse(dynamic response) {
    if (response is Map && response['status'] == true && response['family'] is Map) {
      myFamily.value = Family.fromJson(response['family']);
    } else {
      myFamily.value = null;
    }
  }

  Future<void> fetchMyFamily() async {
    try {
      isLoading(true);
      var response = await FamilyServices.getMyFamily(userID);
      applyMyFamilyResponse(response);
    } catch (e) {
      log("Error fetching my family: $e");
      myFamily.value = null;
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchAllFamilies() async {
    try {
      var response = await FamilyServices.getAllFamilies();
      if (response != null && response['status'] == true && response['families'] is List) {
        var list = <Family>[];
        for (final v in response['families']) {
          if (v is Map) {
            list.add(Family.fromJson(v));
          }
        }
        allFamilies.assignAll(list);
      }
    } catch (e) {
      log("Error fetching all families: $e");
    }
  }

  Future<bool> createFamily(String name, String bio, File? imageFile) async {
    try {
      isLoading(true);
      var response = await FamilyServices.createFamily(userID, name, bio, imageFile?.path);
      if (response != null && response['status'] == true) {
        Fluttertoast.showToast(msg: "Family Created Successfully!");
        fetchMyFamily();
        fetchAllFamilies();
        
        // Refresh profile to show updated coins
        if (Get.isRegistered<UserProfileController>()) {
          Get.find<UserProfileController>().profileget();
        }
        return true;
      } else {
        Fluttertoast.showToast(
          msg: response?['message'] ?? "Error creating family",
          backgroundColor: Colors.redAccent
        );
        return false;
      }
    } finally {
      isLoading(false);
    }
  }

  Future<void> joinFamily(String familyId) async {
    try {
      isLoading(true);
      var response = await FamilyServices.joinFamily(userID, familyId);
      if (response != null && response['status'] == true) {
        Fluttertoast.showToast(msg: "Joined Family Successfully!");
        fetchMyFamily();
        fetchAllFamilies();
      } else {
        Fluttertoast.showToast(msg: response?['message'] ?? "Error joining family");
      }
    } finally {
      isLoading(false);
    }
  }
}
