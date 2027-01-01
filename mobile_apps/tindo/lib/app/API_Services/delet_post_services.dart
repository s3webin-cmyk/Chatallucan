import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:http/http.dart' as http;

import 'app_url.dart';

class DeletePostService {
  static var client = http.Client();

  static Future deletePost(String postId) async {
    String url = Constant.getDomainFromURL(Constant.BASE_URL);

    final queryParameters = {
      "postId": postId,
    };

    final uri =
        Uri.https(url, Constant.deletePost, queryParameters);
    http.Response res = await http.delete(
      uri,
      headers: AuthHeaders.headers(json: true),
    );
    if (res.statusCode == 200) {
      var data = jsonDecode(res.body);
      log("Story Delete Response:- ${res.statusCode}");
      log("Story Delete Data:- $data");
      return data;
    } else {
      log("Deler Post StatusCode :- ${res.statusCode}");
    }
  }
}
