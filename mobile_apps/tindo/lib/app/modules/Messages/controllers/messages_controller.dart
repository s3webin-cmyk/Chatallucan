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

  Future chatThumbList() async {
    try {
      isLoading(true);
      var data = await ChatThumbListServices().chatThumbList();
      chatListModel = data;
      if (data != null && data.status == true) {
        chatList.value = data.chatList ?? [];
        int count = 0;
        for (var c in chatList) {
          if (c.coin != null && c.coin! > 0) {
            count += c.coin!.toInt();
          } else if (c.message != null && c.message!.isNotEmpty) {
            count += 1;
          }
        }
        unreadTotal.value = count;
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
