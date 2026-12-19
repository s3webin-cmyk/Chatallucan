import 'dart:developer';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/ranking_model.dart';
import 'package:chat_all_u_can/app/API_Services/ranking_services.dart';

class RankingController extends GetxController {
  var isLoading = false.obs;
  
  var gifterList = <RankingItem>[].obs;
  var receiverList = <RankingItem>[].obs;
  var familyList = <RankingItem>[].obs;

  @override
  void onInit() {
    fetchAllRankings();
    super.onInit();
  }

  Future<void> fetchAllRankings() async {
    try {
      isLoading(true);
      await Future.wait([
        fetchRankings("gifter"),
        fetchRankings("receiver"),
        fetchRankings("family"),
      ]);
    } finally {
      isLoading(false);
    }
  }

  Future<void> fetchRankings(String type) async {
    try {
      var response = await RankingServices.getRanking(type);
      if (response != null && response['status'] == true && response['list'] != null) {
        var items = <RankingItem>[];
        response['list'].forEach((v) {
          try {
            items.add(RankingItem.fromJson(v));
          } catch (e) {
            log("Error parsing ranking item: $e");
          }
        });
        
        if (type == "gifter") {
          gifterList.assignAll(items);
        } else if (type == "receiver") {
          receiverList.assignAll(items);
        } else if (type == "family") {
          familyList.assignAll(items);
        }
      }
    } catch (e) {
      log("Error fetching rankings ($type): $e");
    }
  }
}
