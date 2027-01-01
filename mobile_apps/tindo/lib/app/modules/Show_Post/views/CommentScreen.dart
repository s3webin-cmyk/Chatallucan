import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/modules/Show_Post/controllers/CommentScreenController.dart';
import 'package:chat_all_u_can/app/modules/home/views/VerificationTick.dart';

import '../../../data/Model/RelateScreen_Model/RelateScreeen_Comment.dart';
import 'package:flutter_parsed_text/flutter_parsed_text.dart';
import 'dart:developer';
import 'package:chat_all_u_can/app/modules/home/views/Live Streaming/LuxuryEmojiSheet.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class CommentScreen extends StatefulWidget {
  final String postID;
  final int index;
  final int postScreenType;
  final ScrollController? scrollController;
  const CommentScreen({Key? key, required this.postID, required this.index, required this.postScreenType, this.scrollController})
      : super(key: key);

  @override
  State<CommentScreen> createState() => _CommentScreenState();
}

class _CommentScreenState extends State<CommentScreen> {
  CommentScreenController commentScreenController = Get.put(CommentScreenController());

  static String _resolveImageStatic(String? url) {
    if (url == null || url.isEmpty) return "";
    if (url.startsWith('http')) return url;
    final base = Constant.BASE_URL;
    if (base.endsWith('/') && url.startsWith('/')) {
      return base.substring(0, base.length - 1) + url;
    } else if (!base.endsWith('/') && !url.startsWith('/')) {
      return '$base/$url';
    } else {
      return base + url;
    }
  }

  final FocusNode _focusNode = FocusNode();
  @override
  void initState() {
    commentScreenController.getUserlist(widget.postID);
    super.initState();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212), // Deep dark background
      body: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            height: 4,
            width: 40,
            decoration: BoxDecoration(
              color: ThemeColor.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          
          // Header
          SizedBox(
            height: 50,
            child: Row(
              children: [
                const SizedBox(width: 15),
                Text(
                  "Comments",
                  style: TextStyle(fontFamily: 'abold', fontSize: 18.5, color: Colors.white),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 15),
                    child: Icon(
                      Icons.close,
                      size: 24,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: ThemeColor.white10),
          
          // Comment List
          Obx(
            () => (commentScreenController.isLoding.value)
                ? const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(color: ThemeColor.pink),
                    ),
                  )
                : (relatesCommentData.isEmpty)
                    ? Expanded(
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppMediaImage(AppImages.nodataImage,
                                height: 120,
                                width: 120,
                                color: ThemeColor.white24,),
                              const SizedBox(height: 10),
                              const Text("No comments yet", style: TextStyle(color: ThemeColor.white38)),
                            ],
                          ),
                        ),
                      )
                    : Expanded(
                        child: GetBuilder<CommentScreenController>(
                          builder: (controller) => ListView.separated(
                            controller: widget.scrollController ?? commentScreenController.scrollController,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            itemCount: relatesCommentData.length,
                            itemBuilder: (context, index) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 18,
                                      backgroundColor: ThemeColor.textGray,
                                      backgroundImage: CachedNetworkImageProvider(_resolveImageStatic(relatesCommentData[index].userProfile)),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                relatesCommentData[index].userName,
                                                style: const TextStyle(
                                                  fontFamily: 'abold',
                                                  fontSize: 14,
                                                  color: Colors.white,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              VerificationTick(
                                                totalViews: relatesCommentData[index].totalViews,
                                                size: 14,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                relatesCommentData[index].date,
                                                style: const TextStyle(
                                                  fontFamily: 'amidum',
                                                  fontSize: 11,
                                                  color: ThemeColor.white38,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          ParsedText(
                                            text: relatesCommentData[index].userDiscription,
                                            parse: <MatchText>[
                                              MatchText(
                                                type: ParsedType.CUSTOM, 
                                                pattern: r"\B#+([\w]+)\b",
                                                style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                                              ),
                                              MatchText(
                                                type: ParsedType.CUSTOM, 
                                                pattern: r"\B@+([\w]+)\b",
                                                style: const TextStyle(color: Colors.blueAccent, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                            style: const TextStyle(
                                              color: ThemeColor.offwhite,
                                              fontSize: 14,
                                              fontFamily: 'amidum',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                            separatorBuilder: (context, index) => const SizedBox(height: 5),
                          ),
                        ),
                      ),
          ),
          
          // Input Area
          Container(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 10,
              top: 10,
              left: 15,
              right: 15,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1A1A),
              border: Border(top: BorderSide(color: ThemeColor.white10, width: 0.5)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextFormField(
                    maxLines: 4,
                    minLines: 1,
                    keyboardType: TextInputType.multiline,
                    controller: commentScreenController.commentfield,
                    cursorColor: ThemeColor.pink,
                    focusNode: _focusNode,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      hintText: "Add a comment...",
                      hintStyle: const TextStyle(color: ThemeColor.white24, fontSize: 14),
                      filled: true,
                      fillColor: ThemeColor.white10,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.emoji_emotions_outlined, color: Colors.amberAccent, size: 26),
                  onPressed: () {
                    LuxuryEmojiSheet.show(context, onSelectEmoji: (emoji) {
                      commentScreenController.commentfield.text += emoji;
                    });
                  },
                ),
                const SizedBox(width: 4),
                GestureDetector(
                  onTap: () async {
                    if (commentScreenController.commentfield.text.trim().isNotEmpty) {
                      await commentScreenController.sendComment(
                        postId: widget.postID,
                        index: widget.index,
                        postScreenType: widget.postScreenType,
                      );
                      _focusNode.unfocus();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: ThemeColor.pink,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
