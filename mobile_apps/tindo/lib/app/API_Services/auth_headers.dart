import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class AuthHeaders {
  static const String tokenStorageKey = "authToken";

  static String get token {
    try {
      final raw = getstorage.read(tokenStorageKey);
      if (raw == null) return "";
      return raw.toString().trim();
    } catch (_) {
      return "";
    }
  }

  static bool get hasToken => token.isNotEmpty;

  static void saveToken(dynamic rawToken) {
    final normalized = (rawToken ?? "").toString().trim();
    if (normalized.isNotEmpty) {
      getstorage.write(tokenStorageKey, normalized);
    }
  }

  static void clearToken() {
    getstorage.remove(tokenStorageKey);
  }

  static Map<String, String> headers({
    Map<String, String>? extra,
    bool json = false,
  }) {
    final map = <String, String>{
      "key": Constant.SECRET_KEY,
    };
    if (json) {
      map["Content-Type"] = "application/json; charset=UTF-8";
    }
    final t = token;
    if (t.isNotEmpty) {
      map["Authorization"] = "Bearer $t";
    }
    if (extra != null && extra.isNotEmpty) {
      map.addAll(extra);
    }
    return map;
  }
}
