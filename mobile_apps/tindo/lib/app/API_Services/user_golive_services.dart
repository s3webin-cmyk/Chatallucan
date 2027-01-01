import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../API_Models/user_golive_model.dart';
import 'app_url.dart';

class UserGoLive extends GetxService {
  Future<UserGoLiveModel?> userGoLiveService({
    required String userId,
    bool isMultiLive = false,
    bool isAudioLive = false,
    bool isVideoRoom = false,
    File? couverImage,
    String? skin,
    String? roomTitle,
    String? adminId,
    String? adminName,
    String? adminImage,
  }) async {
    var uri = Uri.parse(Constant.BASE_URL + Constant.liveUser);
    log(userId);
    var request = http.MultipartRequest("POST", uri);

    if (couverImage == null) {
    } else {
      var addImage = await http.MultipartFile.fromPath('coverImage', couverImage.path);
      request.files.add(addImage);
    }
    request.headers.addAll(AuthHeaders.headers());

    Map<String, String> requestBody = <String, String>{
      "userId": userId,
      "isMultiLive": isMultiLive.toString(),
      "isAudioLive": isAudioLive.toString(),
      "isVideoRoom": isVideoRoom.toString(),
    };
    if (skin != null) {
      requestBody["roomSkin"] = skin;
    }
    if (roomTitle != null && roomTitle.trim().isNotEmpty) {
      requestBody["roomTitle"] = roomTitle.trim();
    }
    if (adminId != null && adminId.trim().isNotEmpty) {
      requestBody["adminId"] = adminId.trim();
    }
    if (adminName != null && adminName.trim().isNotEmpty) {
      requestBody["adminName"] = adminName.trim();
    }
    if (adminImage != null && adminImage.trim().isNotEmpty) {
      requestBody["adminImage"] = adminImage.trim();
    }
    request.fields.addAll(requestBody);
    try {
      var res1 = await request.send();
      var res = await http.Response.fromStream(res1);

      if (res.statusCode == 200) {
        try {
          return UserGoLiveModel.fromJson(jsonDecode(res.body));
        } catch (e) {
          log("UserGoLiveModel.fromJson error: $e");
          return null;
        }
      } else {
        log("response.statuscode== ${res.statusCode}");
      }
    } catch (e) {
      log("Network or API error in userGoLiveService: $e");
    }
    return null;
  }
}
