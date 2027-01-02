import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/update_fcm_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/API_Services/update_fcm_services.dart';

import '../API_Models/login_model.dart';
import '../data/APP_variables/AppVariable.dart';

class LoginServices extends GetxService {
  static int parseSafeInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is double) return value.isNaN || value.isInfinite ? fallback : value.toInt();
    final parsed = num.tryParse(value.toString().trim());
    if (parsed == null || parsed.isNaN || parsed.isInfinite) return fallback;
    return parsed.toInt();
  }

  static void persistSessionFromResponse(Map<String, dynamic> userdata) {
    if (userdata["status"] != true || userdata["user"] is! Map) return;
    final user = Map<String, dynamic>.from(userdata["user"] as Map);

    AuthHeaders.saveToken(userdata["token"]);

    final coins = parseSafeInt(user["coin"]);
    final diamond = parseSafeInt(user["diamond"]);
    final vipLevel = parseSafeInt(user["vipLevel"]);
    final vipCoins = parseSafeInt(user["vipCoinBalance"]);
    final vipStars = parseSafeInt(user["starBalance"]);

    getstorage.write("UserID", (user["_id"] ?? "").toString());
    getstorage.write("UserUniqueId", (user["uniqueId"] ?? "").toString());
    getstorage.write("UserEmail", (user["email"] ?? "").toString());
    getstorage.write("UserProfile", (user["profileImage"] ?? "").toString());
    getstorage.write('UserName', (user["name"] ?? "").toString());
    getstorage.write('Gender', (user["gender"] ?? "").toString());
    getstorage.write("Country", (user["country"] ?? "").toString());
    getstorage.write("UserCoins", coins);
    getstorage.write("UserBio", (user["bio"] ?? "").toString());
    getstorage.write("UserDOB", (user["dob"] ?? "").toString());
    getstorage.write("userDiamond", diamond);
    getstorage.write("isAppAdmin", user["isAppAdmin"] ?? false);
    getstorage.write("isAppAgent", user["isAgent"] ?? false);
    getstorage.write("isVip", user["isVip"] ?? false);
    getstorage.write("userVipLevel", vipLevel);
    getstorage.write("currentPendant", (user["currentPendant"] ?? "").toString());
    getstorage.write('login', true);

    userID = (user["_id"] ?? "").toString();
    userUniqueId = (user["uniqueId"] ?? "").toString();
    userName = (user["name"] ?? "").toString();
    final rawProfile = (user["profileImage"] ?? "").toString();
    userProfile.value = rawProfile.isEmpty ? "" : "$rawProfile?t=${DateTime.now().millisecondsSinceEpoch}";
    userProfile.refresh();
    userCoins.value = coins;
    userGender = (user["gender"] ?? "").toString();
    userBio = (user["bio"] ?? "").toString();
    userDOB = (user["dob"] ?? "").toString();
    userDiamond.value = diamond;
    userVipCoins.value = vipCoins;
    userVipStars.value = vipStars;
    isAppAdmin.value = parseSafeBool(user["isAppAdmin"]);
    isAppAgent.value = parseSafeBool(user["isAgent"]);
    isVip.value = parseSafeBool(user["isVip"]);
    userVipLevel.value = vipLevel;
    currentPendant.value = (user["currentPendant"] ?? "").toString();
  }
  Future<LoginModel?> loginServices({
    required String identity,
    required int platformType,
    required String fcmToken,
    required String loginType,
    required String email,
    required String username,
    required String country,
    required String gender,
    File? profileImage,
    String? idToken,
    bool requireExisting = false,
  }) async {
    try {
      var uri = Uri.parse(Constant.BASE_URL + Constant.userLogin);
      log("Login URI :: $uri");

      var request = http.MultipartRequest("POST", uri);

      log("Login Profile Image :: $profileImage");

      http.MultipartFile addImage;
      if (profileImage != null) {
        addImage = await http.MultipartFile.fromPath('profileImage', profileImage.path);

        log("addImage :: ${addImage.filename}");
        request.files.add(addImage);
      }
      request.headers.addAll(AuthHeaders.headers());

      Map<String, String> requestBody = <String, String>{
        "identity": identity,
        "platformType": "$platformType",
        "fcm_token": fcmToken,
        "loginType": loginType,
        "email": email,
        "name": username,
        "country": country,
        "gender": gender,
        if (idToken != null && idToken.trim().isNotEmpty) "idToken": idToken.trim(),
        if (requireExisting) "requireExisting": "true",
      };
      log("Login Request Body :: $requestBody");

      request.fields.addAll(requestBody);
      var res1 = await request.send();
      var response = await http.Response.fromStream(res1);

      if (response.statusCode == 200) {
        log("Quick login Response body :: ${response.body}");
        var userdata = jsonDecode(response.body);
        if (userdata is Map<String, dynamic> && userdata["status"] == true && userdata["user"] != null) {
          persistSessionFromResponse(userdata);
          updateFCM();
        }
        return LoginModel.fromJson(userdata);
      } else {
        log("login response: ${response.statusCode.toString()} ${response.body}");
        try {
          var errData = jsonDecode(response.body);
          if (errData is Map<String, dynamic>) {
            return LoginModel.fromJson(errData);
          }
        } catch (_) {}
      }
    } catch (e) {
      throw Exception(e);
    }
    return null;
  }

  Future<LoginModel?> signupServices({
    required String identity,
    required int platformType,
    required String fcmToken,
    required String loginType,
    required String email,
    required String username,
    required String country,
    required String gender,
    required String agentCode,
    File? profileImage,
    String? idToken,
  }) async {
    try {
      var uri = Uri.parse(Constant.BASE_URL + Constant.userSignup);
      log("Signup URI :: $uri");

      var request = http.MultipartRequest("POST", uri);

      http.MultipartFile addImage;
      if (profileImage != null) {
        addImage = await http.MultipartFile.fromPath('profileImage', profileImage.path);
        request.files.add(addImage);
      }
      request.headers.addAll(AuthHeaders.headers());

      Map<String, String> requestBody = <String, String>{
        "identity": identity,
        "platformType": "$platformType",
        "fcm_token": fcmToken,
        "loginType": loginType,
        "email": email,
        "name": username,
        "country": country,
        "gender": gender,
        "agentCode": agentCode,
        if (idToken != null && idToken.trim().isNotEmpty) "idToken": idToken.trim(),
      };
      log("Signup Request Body :: $requestBody");

      request.fields.addAll(requestBody);
      var res1 = await request.send();
      var response = await http.Response.fromStream(res1);

      if (response.statusCode == 200) {
        log("Signup Response body :: ${response.body}");
        var userdata = jsonDecode(response.body);
        if (userdata is Map<String, dynamic> && userdata["status"] == true && userdata["user"] != null) {
          persistSessionFromResponse(userdata);
          updateFCM();
        }
        return LoginModel.fromJson(userdata);
      } else {
        log("signup response: ${response.statusCode.toString()} ${response.body}");
        try {
          var errData = jsonDecode(response.body);
          if (errData is Map<String, dynamic>) {
            return LoginModel.fromJson(errData);
          }
        } catch (_) {}
      }
    } catch (e) {
      throw Exception(e);
    }
    return null;
  }

  Future<Map<String, dynamic>> sendEmailOtp({required String email}) async {
    try {
      final uri = Uri.parse(Constant.BASE_URL + Constant.sendEmailOtp);
      final response = await http
          .post(
            uri,
            headers: AuthHeaders.headers(json: true),
            body: jsonEncode({"email": email.trim().toLowerCase()}),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        return data;
      }
      return {"status": false, "message": "Unexpected server response"};
    } catch (e) {
      log("sendEmailOtp error: $e");
      return {"status": false, "message": "Connection Error. Please try again."};
    }
  }

  Future<LoginModel?> verifyEmailOtp({
    required String email,
    required String otp,
    required String identity,
    required int platformType,
    required String fcmToken,
    bool requireExisting = true,
  }) async {
    try {
      final uri = Uri.parse(Constant.BASE_URL + Constant.verifyEmailOtp);
      final response = await http
          .post(
            uri,
            headers: AuthHeaders.headers(json: true),
            body: jsonEncode({
              "email": email.trim().toLowerCase(),
              "otp": otp.trim(),
              "identity": identity,
              "platformType": platformType,
              "fcm_token": fcmToken,
              "loginType": "1",
              "requireExisting": requireExisting,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body);
      if (response.statusCode == 200 && decoded is Map<String, dynamic>) {
        if (decoded["status"] == true && decoded["user"] != null) {
          persistSessionFromResponse(decoded);
          updateFCM();
        }
        return LoginModel.fromJson(decoded);
      } else if (decoded is Map<String, dynamic>) {
        return LoginModel.fromJson(decoded);
      }
    } catch (e) {
      log("verifyEmailOtp error: $e");
    }
    return null;
  }

  UpdateFcmModel? updateFcmModel;
  Future updateFCM() async {
    var data = await UpdateFCMServices().updateFCMServices();
    updateFcmModel = data;
  }
}
