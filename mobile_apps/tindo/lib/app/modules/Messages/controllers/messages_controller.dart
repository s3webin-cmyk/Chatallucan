import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/chat_thumblist_model.dart';
import 'package:chat_all_u_can/app/API_Services/chat_thumblist_services.dart';

class MessagesController extends GetxController {
  ChatThumbListModel? chatListModel;
  var chatList = <ChatList>[].obs;
  var unreadTotal = 0.obs;
  var isLoading = true.obs;

  @override
  void onInit() {
    chatThumbList();
    super.onInit();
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

  Future chatThumbList() async {
    try {
      isLoading(true);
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
      chatList.clear();
      unreadTotal.value = 0;
    } finally {
      isLoading.value = false;
    }
  }
}
