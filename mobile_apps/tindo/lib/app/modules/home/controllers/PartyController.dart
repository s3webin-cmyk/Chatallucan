import 'dart:convert';
import 'dart:developer';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/My_App/controllers/global_room_manager.dart';

class PartyController extends GetxController {
  var isLoading = true.obs;
  var banners = [].obs;
  var liveUsers = [].obs;
  var recommendUsers = [].obs;
  var selectedCategory = 'Recommend'.obs;

  // Sub-tabs for "Related" tab (Image 4 & 5: 0=Recently, 1=Following, 2=Managed)
  var relatedSubTab = 0.obs;
  var recentRooms = <dynamic>[].obs;
  var followingRooms = <dynamic>[].obs;
  var managedAdmins = <dynamic>[].obs;
  var managedRooms = <dynamic>[].obs;
  var isManagedLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    _loadRecentRooms();
    fetchPartyData();
    fetchManagedAdmins();
    try {
      socket.off("roomStartedGlobally");
      socket.off("roomEnded");
      socket.off("roomClosedGlobally");
      socket.off("roomAdminsUpdated");
      socket.off("roomAdminRoleUpdated");
      socket.on("roomStartedGlobally", (data) {
        log("[PartyController] roomStartedGlobally received, refreshing party data");
        fetchPartyData();
      });
      socket.on("roomEnded", (data) {
        log("[PartyController] roomEnded received, refreshing party data");
        fetchPartyData();
      });
      socket.on("roomClosedGlobally", (data) {
        log("[PartyController] roomClosedGlobally received, refreshing party data");
        fetchPartyData();
      });
      socket.on("roomAdminsUpdated", (data) {
        log("[PartyController] roomAdminsUpdated received, refreshing managed admins");
        fetchManagedAdmins();
      });
      socket.on("roomAdminRoleUpdated", (data) {
        log("[PartyController] roomAdminRoleUpdated received, refreshing managed rooms");
        fetchManagedAdmins();
      });
    } catch (e) {
      log("[PartyController] Error attaching socket listeners: $e");
    }
    try {
      ever(globalRoomManager.isMinimized, (_) {
        Future.microtask(() {
          if (!isClosed) fetchPartyData();
        });
      });
      ever(globalRoomManager.activeRoom, (_) {
        Future.microtask(() {
          if (!isClosed) fetchPartyData();
        });
      });
    } catch (e) {
      log("[PartyController] Error attaching globalRoomManager listeners: $e");
    }
  }

  void setCategory(String category) {
    selectedCategory.value = category;
  }

  void setRelatedSubTab(int index) {
    relatedSubTab.value = index;
    if (index == 2) {
      fetchManagedAdmins();
    }
  }

  void _loadRecentRooms() {
    try {
      var stored = getstorage.read("recent_rooms_list_v2");
      if (stored != null && stored is List) {
        recentRooms.value = stored;
      }
    } catch (e) {
      log("Error loading recent rooms: $e");
    }
  }

  void recordVisitedRoom(Map<String, dynamic> room) {
    try {
      List<dynamic> list = List.from(recentRooms);
      list.removeWhere((r) =>
          r['liveStreamingId'] == room['liveStreamingId'] ||
          r['_id'] == room['_id'] ||
          r['channel'] == room['channel']);
      list.insert(0, room);
      if (list.length > 20) {
        list = list.sublist(0, 20);
      }
      recentRooms.value = list;
      getstorage.write("recent_rooms_list_v2", list);
    } catch (e) {
      log("Error saving recent room: $e");
    }
  }

  Future<void> fetchManagedAdmins() async {
    isManagedLoading.value = true;
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/")
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1)
          : Constant.BASE_URL;

      final responses = await Future.wait([
        http.get(
          Uri.parse("$baseUrlClean/liveUser/getRoomAdmins?hostId=$userID"),
          headers: {"key": Constant.SECRET_KEY},
        ),
        http.get(
          Uri.parse("$baseUrlClean/liveUser/myAdminRooms?userId=$userID"),
          headers: {"key": Constant.SECRET_KEY},
        ),
      ]);

      if (responses[0].statusCode == 200) {
        var data = jsonDecode(responses[0].body);
        if (data['status'] == true && data['admins'] != null) {
          managedAdmins.value = data['admins'];
        }
      }
      if (responses[1].statusCode == 200) {
        var data2 = jsonDecode(responses[1].body);
        if (data2['status'] == true && data2['rooms'] != null) {
          managedRooms.value = data2['rooms'];
        }
      }
    } catch (e) {
      log("Error fetching managed admins & rooms: $e");
    } finally {
      isManagedLoading.value = false;
    }
  }

  Future<void> fetchPartyData() async {
    isLoading.value = true;
    try {
      String baseUrlClean = Constant.BASE_URL.endsWith("/")
          ? Constant.BASE_URL.substring(0, Constant.BASE_URL.length - 1)
          : Constant.BASE_URL;

      // 1. Fetch Banners
      try {
        final bannerResponse = await http.get(
          Uri.parse("$baseUrlClean/banner"),
          headers: {"key": Constant.SECRET_KEY},
        );
        if (bannerResponse.statusCode == 200) {
          var bannerData = jsonDecode(bannerResponse.body);
          if (bannerData['status'] == true && bannerData['banner'] != null) {
            banners.value = bannerData['banner'];
          }
        }
      } catch (e) {
        log("Banner fetch error: $e");
      }

      // 2. Fetch Live Hosts
      List fetchedRooms = [];
      final effectiveUserId = userID.isNotEmpty
          ? userID
          : (getstorage.read("userID") ?? "").toString();
      if (effectiveUserId.isNotEmpty) {
        try {
          final liveUserResponse = await http.get(
            Uri.parse("$baseUrlClean/liveUser/liveHostList?loginUserId=$effectiveUserId"),
            headers: {"key": Constant.SECRET_KEY},
          );
          if (liveUserResponse.statusCode == 200) {
            var liveUserData = jsonDecode(liveUserResponse.body);
            if (liveUserData['status'] == true) {
              fetchedRooms = liveUserData['user'] ?? liveUserData['liveUser'] ?? [];
            }
          }
        } catch (e) {
          log("Live user fetch error: $e");
        }
      }

      // Only real active rooms, no fake users
      List realRooms = fetchedRooms.where((r) => r['isFake'] != true).toList();
      liveUsers.value = realRooms;

      // Filter Following rooms
      followingRooms.value = realRooms.where((r) => r['isFollow'] == true).toList();

      // Only recommend real active users if any exist
      recommendUsers.value = realRooms.map((room) {
        return {
          "name": room['name'] ?? "Host",
          "image": room['profileImage'] ?? "",
          "isLive": true,
          "liveStreamingId": room['liveStreamingId'] ?? room['_id'],
        };
      }).toList();
    } catch (e) {
      log("Error fetching party data: $e");
    } finally {
      isLoading.value = false;
    }
  }
}
