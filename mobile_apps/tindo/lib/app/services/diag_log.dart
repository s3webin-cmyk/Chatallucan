import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';

class DiagLog {
  static void send(String tag, String msg) {
    try {
      http
          .post(
            Uri.parse('${Constant.BASE_URL}_diag/log'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'src': 'dart',
              'platform': Platform.operatingSystem,
              'tag': tag,
              'msg': msg,
            }),
          )
          .timeout(const Duration(seconds: 3))
          .catchError((_) => http.Response('', 200));
    } catch (_) {}
  }
}
