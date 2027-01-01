import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class PKBattleController extends GetxController {
  var currentBattle = Rxn<Map<String, dynamic>>();
  var isLoading = false.obs;

  static Map<String, String> buildHeaders({bool json = false}) {
    final token = (getstorage.read('authToken') ?? '').toString().trim();
    return {
      'key': Constant.SECRET_KEY,
      if (json) 'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Send a PK challenge to another live host
  Future<Map<String, dynamic>> sendChallenge({
    required String hostBId,
    required String hostBChannel,
    String? hostAId,
    String? hostAName,
    String? hostAImage,
    String? hostALiveRoomId,
    String? hostBName,
    String? hostBImage,
    String? hostBLiveRoomId,
    int durationSeconds = 180,
    int? durationMinutes,
  }) async {
    try {
      final int resolvedDuration = durationMinutes != null
          ? durationMinutes * 60
          : durationSeconds;
      final resp = await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/challenge'),
        headers: buildHeaders(json: true),
        body: jsonEncode({
          'hostAId': (hostAId != null && hostAId.isNotEmpty) ? hostAId : userID,
          'hostAName': hostAName ?? userName,
          'hostAImage': hostAImage ?? userProfile.value,
          'hostALiveRoomId': hostALiveRoomId ?? '',
          'hostBId': hostBId,
          'hostBName': hostBName ?? 'Host B',
          'hostBImage': hostBImage ?? '',
          'hostBLiveRoomId': hostBLiveRoomId ?? hostBChannel,
          'durationSeconds': resolvedDuration,
          'requesterId': (hostAId != null && hostAId.isNotEmpty) ? hostAId : userID,
        }),
      );
      final data = jsonDecode(resp.body);
      if (data is Map && data['status'] == true && data['battle'] is Map) {
        currentBattle.value = Map<String, dynamic>.from(data['battle']);
      }
      return data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data is Map ? data : {'status': false});
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  /// Accept a battle challenge as HostB
  Future<Map<String, dynamic>> acceptChallenge({
    required String battleId,
    String? hostBId,
    String? liveUserId,
    String? channel,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/accept'),
        headers: buildHeaders(json: true),
        body: jsonEncode({
          'battleId': battleId,
          'hostBId': (hostBId != null && hostBId.isNotEmpty) ? hostBId : (liveUserId ?? userID),
        }),
      );
      final data = jsonDecode(resp.body);
      if (data is Map && data['status'] == true && data['battle'] is Map) {
        currentBattle.value = Map<String, dynamic>.from(data['battle']);
      }
      return data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data is Map ? data : {'status': false});
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  /// Refresh battle state
  Future<void> refreshBattle(String battleId) async {
    try {
      final resp = await http.get(
        Uri.parse('${Constant.BASE_URL}pkBattle/$battleId'),
        headers: buildHeaders(),
      );
      final data = jsonDecode(resp.body);
      if (data is Map && data['status'] == true && data['battle'] is Map) {
        currentBattle.value = Map<String, dynamic>.from(data['battle']);
      }
    } catch (_) {}
  }

  /// Complete/end the current battle using backend completeBattle route
  Future<void> endBattle(String battleId) async {
    try {
      await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/completeBattle'),
        headers: buildHeaders(json: true),
        body: jsonEncode({'battleId': battleId}),
      );
      currentBattle.value = null;
    } catch (_) {}
  }

  /// Claim PK challenge reward using backend claimChallengeReward route
  Future<Map<String, dynamic>> claimChallengeReward({
    required String challengeId,
    String? targetUserId,
  }) async {
    try {
      final resp = await http.post(
        Uri.parse('${Constant.BASE_URL}pkBattle/claimChallengeReward'),
        headers: buildHeaders(json: true),
        body: jsonEncode({
          'userId': (targetUserId != null && targetUserId.isNotEmpty) ? targetUserId : userID,
          'challengeId': challengeId,
        }),
      );
      final data = jsonDecode(resp.body);
      return data is Map<String, dynamic>
          ? data
          : Map<String, dynamic>.from(data is Map ? data : {'status': false});
    } catch (e) {
      return {'status': false, 'message': e.toString()};
    }
  }

  /// Get all active hosts available for PK battles (matches pkBattle/activeHosts)
  Future<List<dynamic>> getActiveBattles() async {
    try {
      final uri = Uri.parse('${Constant.BASE_URL}pkBattle/activeHosts')
          .replace(queryParameters: userID.isNotEmpty ? {'userId': userID} : null);
      final resp = await http.get(
        uri,
        headers: buildHeaders(),
      );
      final data = jsonDecode(resp.body);
      if (data is Map && data['status'] == true) {
        return (data['hosts'] ?? data['battles'] ?? []) as List<dynamic>;
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  void clearBattle() => currentBattle.value = null;
}
