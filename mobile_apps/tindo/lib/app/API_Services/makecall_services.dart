import 'dart:async';
import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'dart:developer';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Models/makecall_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/Messages/views/RandomMwtching.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import 'app_url.dart';

class MakeCallServices extends GetxService {
  Future<MakeCallModel?> mekeCallServices({
    required String callerUserID,
    required String receiverUserID,
    required String callerImage,
    required String callerName,
    required String receiverImage,
    required String receiverName,
  }) async {
    final body = jsonEncode({
      "callerUserId": callerUserID,
      "receiverUserId": receiverUserID,
      "callerImage": callerImage,
      "callerName": callerName,
    });
    log(body);
    final response = await http.post(
      Uri.parse(Constant.BASE_URL + Constant.makeCallUri),
      headers: AuthHeaders.headers(json: true),
      body: body,
    );

    if (response.statusCode == 200) {
      var data = await jsonDecode(response.body);
      log("========>>>>${response.body}");
      if (data["status"] == true) {
        log("======================>>>> Make call Api DONE");
        final token = (getstorage.read("authToken") ?? "").toString().trim();
        final builder = io.OptionBuilder()
            .setTransports(['websocket'])
            .enableForceNew()
            .setQuery({"callRoom": data["callId"]["callerId"]});
        if (token.isNotEmpty) {
          builder
              .setAuth({'token': token})
              .setExtraHeaders({'Authorization': 'Bearer $token'});
        }
        final callSocket = io.io(Constant.BASE_URL, builder.build());
        final connectedCompleter = Completer<bool>();
        callSocket.onConnect((_) {
          if (!connectedCompleter.isCompleted) {
            connectedCompleter.complete(true);
          }
        });
        callSocket.onConnectError((_) {
          if (!connectedCompleter.isCompleted) {
            connectedCompleter.complete(false);
          }
        });
        callSocket.connect();
        final connected = await connectedCompleter.future.timeout(
          const Duration(seconds: 2),
          onTimeout: () => callSocket.connected,
        );
        log("+++++++++++${data["callId"]}");
        if (connected || callSocket.connected) {
          callSocket.emit("callRequest", data["callId"]);
          log("======================>>>> Call Request Socket Emit");
          await Future<void>.delayed(const Duration(milliseconds: 150));
        }
        try {
          callSocket.disconnect();
          callSocket.dispose();
        } catch (_) {}
        log("!!!!!!!!${data["callId"]["channel"]}!!!!!!!${data["callId"]["token"]}!!!!!${data["callId"]["receiverId"]}!!!!!${data["callId"]["callId"]}");
        Get.to(()=>RandomMatching(
          matchImage: receiverImage,
          matchName: receiverName,
          channel: '${data["callId"]["channel"]}',
          token: '${data["callId"]["token"]}',
          receiverId: '${data["callId"]["receiverId"]}',
          callId: '${data["callId"]["callId"]}',
          callerId: '${data["callId"]["callerId"]}',
        ));
      }
      return MakeCallModel.fromJson(jsonDecode(response.body));
    } else {
      log("StattusCode:-${response.statusCode}");
    }
    return null;
  }
}
