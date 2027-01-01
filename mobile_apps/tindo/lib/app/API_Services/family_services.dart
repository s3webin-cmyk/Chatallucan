import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class FamilyServices {
  static var client = http.Client();

  static Future<Map<String, dynamic>?> createFamily(String userId, String name, String bio, String? imagePath) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse("${Constant.BASE_URL}${Constant.familyCreate}"));
      
      request.headers.addAll(AuthHeaders.headers());
      
      request.fields['userId'] = userId;
      request.fields['name'] = name;
      request.fields['bio'] = bio;

      if (imagePath != null && imagePath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath('image', imagePath));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        log("Create Family Response: ${response.body}");
        return jsonDecode(response.body);
      } else {
        log("Create Family API Error: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      log("Create Family Exception: $e");
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getMyFamily(String userId) async {
    try {
      var response = await client.get(
        Uri.parse("${Constant.BASE_URL}${Constant.familyMy}?userId=$userId"),
        headers: AuthHeaders.headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> getAllFamilies() async {
    try {
      var response = await client.get(
        Uri.parse(Constant.BASE_URL + Constant.familyAll),
        headers: AuthHeaders.headers(),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> joinFamily(String userId, String familyId) async {
    try {
      var response = await client.post(
        Uri.parse(Constant.BASE_URL + Constant.familyJoin),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "userId": userId,
          "familyId": familyId,
        }),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        return null;
      }
    } catch (e) {
      return null;
    }
  }
}
