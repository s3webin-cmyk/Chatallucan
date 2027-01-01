import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class PublishPostService {
  static Future publishPost(String postId) async {
    try {
      String url = "${Constant.BASE_URL}${Constant.getPostUrl}/publish";
      log("Publishing Post: $url with postId: $postId");
      
      final response = await http.post(
        Uri.parse(url),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({"postId": postId}),
      );

      if (response.statusCode == 200) {
        log("Publish Response: ${response.body}");
        return jsonDecode(response.body);
      } else {
        log("Publish failed: ${response.statusCode}");
      }
    } catch (e) {
      log("Error in publishPost: $e");
    }
    return {"status": false, "message": "Failed to publish post"};
  }
}
