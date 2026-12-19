import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class MessageRequestService {
  static Future<Map<String, dynamic>> sendRequest(
      String receiverId, {String message = ''}) async {
    try {
      final response = await http.post(
        Uri.parse('${Constant.BASE_URL}messageRequest/send'),
        headers: {
          'Content-Type': 'application/json',
          'token': getstorage.read('token') ?? '',
        },
        body: jsonEncode({'receiverId': receiverId, 'message': message}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getIncoming() async {
    try {
      final response = await http.get(
        Uri.parse('${Constant.BASE_URL}messageRequest/incoming'),
        headers: {'token': getstorage.read('token') ?? ''},
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> respondToRequest(
      String requestId, String action) async {
    try {
      final response = await http.put(
        Uri.parse('${Constant.BASE_URL}messageRequest/respond/$requestId'),
        headers: {
          'Content-Type': 'application/json',
          'token': getstorage.read('token') ?? '',
        },
        body: jsonEncode({'action': action}),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> checkStatus(String receiverId) async {
    try {
      final response = await http.get(
        Uri.parse('${Constant.BASE_URL}messageRequest/status/$receiverId'),
        headers: {'token': getstorage.read('token') ?? ''},
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }
}
