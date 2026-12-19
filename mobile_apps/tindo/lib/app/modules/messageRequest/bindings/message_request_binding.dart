import 'package:get/get.dart';
import 'package:chat_all_u_can/app/modules/messageRequest/controllers/message_request_controller.dart';

class MessageRequestBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MessageRequestController>(() => MessageRequestController());
  }
}
