import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/message_request_service.dart';

class MessageRequestController extends GetxController {
  var isLoading = false.obs;
  var incomingRequests = [].obs;

  @override
  void onInit() {
    super.onInit();
    loadIncoming();
  }

  Future<void> loadIncoming() async {
    isLoading.value = true;
    final result = await MessageRequestService.getIncoming();
    if (result['status'] == true) {
      incomingRequests.value = result['requests'] ?? [];
    }
    isLoading.value = false;
  }

  Future<void> accept(String requestId) async {
    final result = await MessageRequestService.respondToRequest(requestId, 'accepted');
    if (result['status'] == true) {
      Get.snackbar('Success', 'Request accepted');
      loadIncoming();
    } else {
      Get.snackbar('Error', result['message'] ?? 'Failed');
    }
  }

  Future<void> decline(String requestId) async {
    final result = await MessageRequestService.respondToRequest(requestId, 'declined');
    if (result['status'] == true) {
      Get.snackbar('Declined', 'Request declined');
      loadIncoming();
    } else {
      Get.snackbar('Error', result['message'] ?? 'Failed');
    }
  }

  Future<Map<String, dynamic>> sendRequest(String receiverId) async {
    return await MessageRequestService.sendRequest(receiverId);
  }
}
