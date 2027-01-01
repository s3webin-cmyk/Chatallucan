import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

import '../API_Models/create_post_model.dart';

class CreatePostServices extends GetxService {
  Future<CreatePostModel?> createPostServices(
      String description, File? postImage, File? video, 
      {bool isCollection = false, double? trimStart, double? trimEnd, String? musicUrl, String? songTitle}) async {
    var request = http.MultipartRequest(
        "POST", Uri.parse(Constant.BASE_URL + Constant.createPostUrl));
    
    if (postImage != null) {
      var addImage =
          await http.MultipartFile.fromPath('postImage', postImage.path);
      request.files.add(addImage);
    }
    
    if (video != null) {
      var addVideo =
          await http.MultipartFile.fromPath('video', video.path);
      request.files.add(addVideo);
    }
    Map<String, String> requestBody = <String, String>{
      "userId": userID,
      "description": description,
      "isCollection": isCollection.toString(),
    };

    if (trimStart != null) requestBody["trimStart"] = trimStart.toString();
    if (trimEnd != null) requestBody["trimEnd"] = trimEnd.toString();
    if (musicUrl != null) {
      requestBody["musicUrl"] = musicUrl;
      requestBody["audio"] = musicUrl;
    }
    if (songTitle != null) requestBody["songTitle"] = songTitle;

    request.headers.addAll(AuthHeaders.headers());
    request.fields.addAll(requestBody);

    var res1 = await request.send();
    var res = await http.Response.fromStream(res1);

    if (res.statusCode == 200) {
      return CreatePostModel.fromJson(jsonDecode(res.body));
    } else {
      log(res.statusCode.toString());
      return CreatePostModel.fromJson(jsonDecode(res.body));
    }

    /// ==== OLD ======= \\\\\
    // var body = jsonEncode(<String, dynamic>{
    //   "userId": userID,
    //   "description": description,
    // });
    // final response = await http.post(
    //     Uri.parse(Constant.BASE_URL + Constant.createPostUrl),
    //     headers: {"key": Constant.SECRET_KEY},
    //     body: body);
    //
    // /// ==== OLD ======= \\\\\
    //
    // if (response.statusCode == 200) {
    //   log("==========>>>>${response.body}");
    //   return CreatePostModel.fromJson(jsonDecode(response.body));
    // } else {
    //   log("statusCode :- ${response.statusCode}");
    // }
    // return null;
  }

  Future<bool> deletePostServices(String postId) async {
    try {
      final response = await http.delete(
          Uri.parse(Constant.BASE_URL + "post?postId=" + postId),
          headers: AuthHeaders.headers());
      return response.statusCode == 200;
    } catch (e) {
      log("Delete error: $e");
      return false;
    }
  }
}
