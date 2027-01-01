import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class MusicServices {
  Future<List<dynamic>> getMyMusic() async {
    try {
      var response = await http.get(
        Uri.parse("${Constant.BASE_URL}${Constant.musicList}?userId=$userID"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data["status"] == true) {
          return data["musicList"];
        }
      }
      return [];
    } catch (e) {
      log("Error fetching music: $e");
      return [];
    }
  }

  Future<bool> uploadMusic(File audioFile, String title) async {
    try {
      var request = http.MultipartRequest("POST", Uri.parse("${Constant.BASE_URL}${Constant.musicUpload}"));
      request.headers.addAll(AuthHeaders.headers());
      request.fields["userId"] = userID;
      request.fields["title"] = title;
      request.files.add(await http.MultipartFile.fromPath("audioFile", audioFile.path));

      var response = await request.send();
      var respStr = await response.stream.bytesToString();
      var data = jsonDecode(respStr);
      return data["status"] == true;
    } catch (e) {
      log("Error uploading music: $e");
      return false;
    }
  }

  Future<bool> deleteMusic(String musicId) async {
    try {
      var response = await http.delete(
        Uri.parse("${Constant.BASE_URL}${Constant.musicDelete}?musicId=$musicId"),
        headers: AuthHeaders.headers(),
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data["status"] == true;
      }
      return false;
    } catch (e) {
      log("Error deleting music: $e");
      return false;
    }
  }
}
