import 'dart:developer' as dev;
import 'package:get/get.dart';

import '../../../API_Models/user_thumblist_model.dart';
import '../../../API_Services/banner_services.dart';
import '../../../API_Services/notification_services.dart';
import '../../../API_Services/userthumblist_service.dart';
import '../../../data/APP_variables/AppVariable.dart';

class HomeController extends GetxController {
  var initialIndex = 0.obs;
  var images = [].obs;
  List<String> bannerUri = [];
  final userThumbListModel = Rxn<UserThumbListModel>();
  var isLoading = true.obs;
  var bannerList;
  var selectedCountry = "Global".obs;
  var unreadNotificationCount = 0.obs;

  List<String> get countries {
    List<String> list = ["Global"];
    if (userThumbListModel.value?.user != null) {
      var fetched = userThumbListModel.value!.user!
          .map((e) => e.country?.trim() ?? "")
          .where((c) => c.isNotEmpty && c.toLowerCase() != "unknown")
          .toSet()
          .toList();
      fetched.sort();
      list.addAll(fetched);
    }
    return list;
  }
  
  @override
  void onInit() {
    super.onInit();
    banner();
    thumbList();
    fetchNotificationCount();
  }

  Future fetchNotificationCount() async {
    try {
      var data = await NotificationServices().notificationServics();
      if (data != null && data.status == true) {
        final list = data.notification ?? const [];
        unreadNotificationCount.value =
            list.where((element) => element.isRead == false).length;
      }
    } catch (e) {
      dev.log("HomeController: Error fetching notification count: $e");
    }
  }

  Future banner() async {
    try {
      var bannerData = await BannerServices().bannerServices();
      if (bannerData != null && bannerData.banner != null) {
        bannerList = bannerData.banner;
        images.clear();
        bannerUri.clear();
        for (final element in bannerData.banner!) {
          final img = element.image?.toString() ?? "";
          if (img.isNotEmpty) {
            images.add(img);
            bannerUri.add(element.url?.toString() ?? "");
          }
        }
      }
    } catch (e) {
      dev.log("HomeController: Error fetching banners: $e");
    }
  }

  Future thumbList() async {
    isLoading.value = true;
    try {
      var data = await UserThumbListService().userThumblistService();
      if (data != null && data.user != null) {
        userThumbListModel.value = data;
      } else {
        userThumbListModel.value = null;
      }
    } catch (e) {
      dev.log("HomeController: Error fetching thumb list: $e");
    } finally {
      isLoading.value = false; // CRITICAL: Stop loading state no matter what
      update();
    }
  }

  void setFilter(String country) {
    selectedCountry.value = country;
    thumbList();
  }
}
