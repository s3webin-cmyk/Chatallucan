import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/messageRequest/controllers/message_request_controller.dart';

class MessageRequestView extends GetView<MessageRequestController> {
  const MessageRequestView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Message Requests'),
        centerTitle: true,
        backgroundColor: Colors.pinkAccent,
      ),
      body: Obx(() {
        if (!isMessageRequestActive) {
          return const Center(
            child: Text(
              'Message Requests are currently disabled.',
              style: TextStyle(color: Colors.white70),
            ),
          );
        }
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.incomingRequests.isEmpty) {
          return const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.chat_bubble_outline, size: 64, color: ThemeColor.white54),
                SizedBox(height: 16),
                Text('No pending message requests', style: TextStyle(color: ThemeColor.white54)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: controller.incomingRequests.length,
          itemBuilder: (context, index) {
            final req = controller.incomingRequests[index];
            final sender = req['sender'] ?? {};
            final profileImage = sender['profileImage'] ?? '';
            final imageUrl = profileImage.startsWith('http')
                ? profileImage
                : Constant.BASE_URL + profileImage;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundImage: profileImage.isNotEmpty
                          ? CachedNetworkImageProvider(imageUrl)
                          : null,
                      child: profileImage.isEmpty
                          ? const Icon(Icons.person, size: 28)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sender['name'] ?? 'Unknown',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          if ((req['message'] ?? '').isNotEmpty)
                            Text(
                              req['message'],
                              style: const TextStyle(color: Colors.black54),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Column(
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.pinkAccent,
                            minimumSize: const Size(70, 34),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () => controller.accept(req['_id']),
                          child: const Text('Accept', style: TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(height: 4),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(70, 34),
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          onPressed: () => controller.decline(req['_id']),
                          child: const Text('Decline', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}
