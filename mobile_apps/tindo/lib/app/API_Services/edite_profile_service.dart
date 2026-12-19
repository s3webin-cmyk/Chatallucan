import 'dart:convert';
import 'dart:developer';

import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

import '../data/APP_variables/AppVariable.dart';

class UpdateUserService {
  static var client = http.Client();

  static updateUser({
    required String name,
    required String bio,
    required String gender,
    required String dob,
  }) async {
    try {
      log("NAME = $name");
      log("bio = $bio");
      log("gende = $gender");
      log("dob = $dob");
      log("user = $userID");
      String currentUserId = (userID.isNotEmpty ? userID : getstorage.read("UserID") ?? "").toString();
      log("Current userId for update: $currentUserId");
      String url = Constant.BASE_URL;
      if (url.endsWith("/")) url = url.substring(0, url.length - 1);
      final path = Constant.editProfile.startsWith("/") ? Constant.editProfile : "/${Constant.editProfile}";
      
      String fullUrl = "$url$path?userId=$currentUserId";
      final uri = Uri.parse(fullUrl);
      log("Update User URI: $uri");

      var request = http.MultipartRequest("PATCH", uri);

      if (userUpdateImage != null) {
        log("Attaching profile image: ${userUpdateImage!.path}");
        var addImage = await http.MultipartFile.fromPath(
            'profileImage', userUpdateImage!.path);
        request.files.add(addImage);
      } else {
        log("No profile image selected for update");
      }

      request.headers.addAll({"key": Constant.SECRET_KEY});

      Map<String, String> requestBody = <String, String>{
        "userId": currentUserId,
        "name": name,
        "gender": gender,
        "bio": bio,
        "dob": dob,
      };

      request.fields.addAll(requestBody);
      var res1 = await request.send();
      var res = await http.Response.fromStream(res1);
      log("Update Profile Response (${res.statusCode}): ${res.body}");
      if (res.statusCode == 200) {
        var data = jsonDecode(res.body);
        if (data != null && data['status'] == true && data['user'] != null) {
          await getstorage.write("UserName", data["user"]["name"] ?? name);
          await getstorage.write("UserBio", data["user"]["bio"] ?? bio);
          await getstorage.write('Gender', data["user"]["gender"] ?? gender);
          await getstorage.write("UserDOB", data["user"]["dob"] ?? dob);
          if (data["user"]["profileImage"] != null) {
            await getstorage.write("UserProfile", data["user"]["profileImage"]);
            userProfile.value = "${data["user"]["profileImage"]}?t=${DateTime.now().millisecondsSinceEpoch}";
          }
          userName = getstorage.read("UserName") ?? name;
          userBio = getstorage.read("UserBio") ?? bio;
          userGender = getstorage.read("Gender") ?? gender;
          userDOB = getstorage.read("UserDOB") ?? dob;

          return data;
        } else {
          return null;
        }
      } else {
        log("STATUSCODE:-${res.statusCode.toString()}");
        log(res.reasonPhrase.toString());
        return null;
      }
    } catch (e) {
      log("Exception in updateUser: $e");
      return null;
    }
  }
}
