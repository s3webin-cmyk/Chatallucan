import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:chat_all_u_can/app/API_Models/chat_thumblist_model.dart';
import 'package:chat_all_u_can/app/API_Services/chat_thumblist_services.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class MessagesController extends GetxController {
  ChatThumbListModel? chatListModel;
  var chatList = <ChatList>[].obs;
  var unreadTotal = 0.obs;
  var isLoading = true.obs;
  io.Socket? _boundSocket;

  @override
  void onInit() {
    chatThumbList();
    bindLiveChatSocket();
    super.onInit();
  }

  @override
  void onClose() {
    _boundSocket?.off("chat", _onLiveChatMessage);
    _boundSocket = null;
    super.onClose();
  }

  void bindLiveChatSocket() {
    final io.Socket? s = socketOrNull ?? (userID.isNotEmpty ? socket : null);
    if (s == null || identical(_boundSocket, s)) return;
    _boundSocket?.off("chat", _onLiveChatMessage);
    _boundSocket = s;
    s.on("chat", _onLiveChatMessage);
  }

  void _onLiveChatMessage(dynamic msg) {
    if (msg is! Map) return;
    final String topicId = (msg["topicId"] ?? "").toString().trim();
    if (topicId.isEmpty) return;

    final int idx = chatList.indexWhere((c) => (c.topic ?? "").trim() == topicId);
    if (idx < 0) {
      chatThumbList(silent: true);
      return;
    }

    final existing = chatList[idx].toJson();
    final int msgType = num.tryParse("${msg["messageType"] ?? 0}")?.toInt() ?? 0;
    String preview = (msg["message"] ?? "").toString();
    if (msgType == 2 && preview.isEmpty) preview = "📸 Image";
    if (msgType == 3 && preview.isEmpty) preview = "🎥 Video";
    if (msgType == 4 && preview.isEmpty) preview = "🎤 Audio";

    String formattedTime = DateFormat.jm().format(DateTime.now());
    final String dateStr = (msg["date"] ?? "").toString();
    if (dateStr.contains(", ")) {
      final parts = dateStr.split(", ");
      final timeParts = parts[1].split(":");
      if (timeParts.length >= 2) {
        final pmParts = timeParts.length > 2 ? timeParts[2].split(" ") : ["", "AM"];
        final ampm = pmParts.length > 1 ? pmParts[1] : "AM";
        formattedTime = "${timeParts[0]}:${timeParts[1]} $ampm";
      }
    }

    existing["message"] = preview;
    existing["messageType"] = msgType;
    existing["date"] = dateStr.isNotEmpty ? dateStr : existing["date"];
    existing["time"] = formattedTime;
    if (msg["coin"] != null) {
      existing["coin"] = num.tryParse("${msg["coin"]}") ?? existing["coin"];
    }

    chatList.removeAt(idx);
    chatList.insert(0, ChatList.fromJson(existing));
    chatList.refresh();
  }

  static int computeUnreadTotal(Iterable<dynamic> chats) {
    int count = 0;
    for (final c in chats) {
      if (c is Map) {
        if (c['isFake'] == true) continue;
        final rawUnread = c['unreadCount'] ?? c['unread'] ?? 0;
        final parsed = num.tryParse(rawUnread.toString())?.toInt() ?? 0;
        if (parsed > 0) count += parsed;
      } else if (c is ChatList) {
        if (c.isFake == true) continue;
        // ChatList model has no unreadCount field; never sum gift coins or fake previews.
        continue;
      }
    }
    return count;
  }

  Future chatThumbList({bool silent = false}) async {
    try {
      if (!silent) isLoading(true);
      var data = await ChatThumbListServices().chatThumbList();
      chatListModel = data;
      if (data != null && data.status == true) {
        chatList.value = data.chatList ?? [];
        unreadTotal.value = computeUnreadTotal(chatList);
      } else {
        chatList.clear();
        unreadTotal.value = 0;
      }
    } catch (e) {
      if (!silent) {
        chatList.clear();
        unreadTotal.value = 0;
      }
    } finally {
      if (!silent) isLoading(false);
    }
  }
}
