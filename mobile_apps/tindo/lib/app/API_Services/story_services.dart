import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Models/story_model.dart';

class StoryServices {
  Future<StoryModel?> getStories(String userId) async {
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}story?userId=$userId"),
        headers: AuthHeaders.headers(),
      );

      if (response.statusCode == 200) {
        return StoryModel.fromJson(jsonDecode(response.body));
      } else {
        log("Error fetching stories: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      log("Exception while fetching stories: $e");
      return null;
    }
  }

  Future<bool> viewStory(String userId, String storyId) async {
    try {
       final response = await http.post(
        Uri.parse(Constant.BASE_URL + "story/view"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"userId": userId, "storyId": storyId}),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body)['status'] ?? false;
      }
      return false;
    } catch (e) {
      log("Exception while viewing story: $e");
      return false;
    }
  }

  Future<StoryItem?> uploadStory(
    String userId,
    String filePath,
    bool isVideo, {
    String? musicTitle,
    String? musicUrl,
    String? audioPath,
  }) async {
    try {
      var request = http.MultipartRequest('POST', Uri.parse(Constant.BASE_URL + "story"));
      request.headers.addAll(AuthHeaders.headers());
      request.fields['userId'] = userId;
      if (musicTitle != null && musicTitle.isNotEmpty) {
        request.fields['musicTitle'] = musicTitle;
      }
      if (musicUrl != null && musicUrl.isNotEmpty) {
        request.fields['musicUrl'] = musicUrl;
      }
      
      request.files.add(await http.MultipartFile.fromPath(
        isVideo ? 'video' : 'image',
        filePath,
      ));

      if (audioPath != null && audioPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'audio',
          audioPath,
        ));
      }

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status']) {
          return StoryItem.fromJson(data['story']);
        }
      }
      return null;
    } catch (e) {
      log("Exception while uploading story: $e");
      return null;
    }
  }
}
