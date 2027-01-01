import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/send_chatfile_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class SendChatFileServices extends GetxService {
  Future<SendChatFileModel?> sendChatFile({
    required String topicId,
    required String messageType,
    required String senderId,
    required File sendData,
  }) async {
    try {
      log("===IMGEPATH=${sendData.path}");
      log("====MESSAGETYPE=$messageType");
      log("====Topic=$topicId");
      log("====sender=$senderId");
      var uri = Uri.parse(Constant.BASE_URL + Constant.sendChatFileUrl);
      log("====uri  =$uri");
      var request = http.MultipartRequest("POST", uri);
      http.MultipartFile? addImage;
      if (messageType == "2") {
        addImage = await http.MultipartFile.fromPath('image', sendData.path);
      } else if (messageType == "3") {
        addImage = await http.MultipartFile.fromPath('video', sendData.path);
      } else if (messageType == "4") {
        addImage = await http.MultipartFile.fromPath('audio', sendData.path);
      }
      if (addImage == null) {
        log("Unsupported messageType for file upload: $messageType");
        return null;
      }
      request.files.add(addImage);
      request.headers.addAll(AuthHeaders.headers(json: true));
      Map<String, String> requestBody = <String, String>{
        "topicId": topicId,
        "messageType": messageType,
        "senderId": senderId,
      };

      request.fields.addAll(requestBody);
      var res1 = await request.send();
      var res = await http.Response.fromStream(res1);

      if (res.statusCode == 200) {
        return SendChatFileModel.fromJson(jsonDecode(res.body));
      } else {
        log("*******${res.statusCode}");
      }
    } catch (e) {
      log("*******");
      throw Exception(e);
    }
    return null;
  }
}
