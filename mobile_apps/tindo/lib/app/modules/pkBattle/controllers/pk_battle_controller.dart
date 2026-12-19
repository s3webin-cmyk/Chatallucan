import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class PKBattleController extends GetxController {
  var currentBattle = Rxn<Map<String, dynamic>>();
  var isLoading = false.obs;

  /// Send a PK challenge to another live host
  Future<Map<String, dynamic>> sendChallenge({
    required String hostBId,
    required String hostBChannel,
    int durationMinutes = 5,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/challenge'),
        headers: {
          'Content-Type': 'application/json',
          'token': getstorage.read('token') ?? '',
        },
        body: jsonEncode({
          'hostBId': hostBId,
          'hostBChannel': hostBChannel,
          'durationMinutes': durationMinutes,
        }),
      );
      final data = jsonDecode(resp.body);
      if (data['status'] == true) {
        currentBattle.value = data['battle'];
      }
      return data;
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  /// Accept a battle challenge as HostB
  Future<Map<String, dynamic>> acceptChallenge({
    required String battleId,
    required String liveUserId,
    required String channel,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/accept'),
        headers: {
          'Content-Type': 'application/json',
          'token': getstorage.read('token') ?? '',
        },
        body: jsonEncode({'battleId': battleId, 'liveUserId': liveUserId, 'channel': channel}),
      );
      final data = jsonDecode(resp.body);
      if (data['status'] == true) currentBattle.value = data['battle'];
      return data;
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  /// Refresh battle state
  Future<void> refreshBattle(String battleId) async {
    try {
      final resp = await http.get(
        Uri.parse('${Constant.BASE_URL}pkBattle/$battleId'),
        headers: {'token': getstorage.read('token') ?? ''},
      );
      final data = jsonDecode(resp.body);
      if (data['status'] == true) currentBattle.value = data['battle'];
    } catch (_) {}
  }

  /// End the current battle
  Future<void> endBattle(String battleId) async {
    try {
      await http.put(
        Uri.parse('${Constant.BASE_URL}pkBattle/end/$battleId'),
        headers: {'token': getstorage.read('token') ?? ''},
      );
      currentBattle.value = null;
    } catch (_) {}
  }

  /// Get all active battles
  Future<List<dynamic>> getActiveBattles() async {
    try {
      final resp = await http.get(
        Uri.parse('${Constant.BASE_URL}pkBattle/active'),
        headers: {'token': getstorage.read('token') ?? ''},
      );
      final data = jsonDecode(resp.body);
      if (data['status'] == true) {
        return data['battles'] ?? [];
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  void clearBattle() => currentBattle.value = null;
}
