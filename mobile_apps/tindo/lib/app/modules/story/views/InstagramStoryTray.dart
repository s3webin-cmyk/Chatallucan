import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Models/story_model.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/AppImages.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import '../controllers/story_controller.dart';
import 'create_story_view.dart';
import 'story_view.dart';
import 'package:chat_all_u_can/app/custom/app_media_widgets.dart';

class InstagramStoryTray extends StatelessWidget {
  const InstagramStoryTray({Key? key}) : super(key: key);

  String _resolveImage(String? url) {
    if (url == null || url.isEmpty || url == "null") return "";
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

  @override
  Widget build(BuildContext context) {
    final StoryController controller = Get.isRegistered<StoryController>()
        ? Get.find<StoryController>()
        : Get.put(StoryController());

    return Container(
      height: 104,
      width: double.infinity,
      color: Colors.white,
      child: Obx(() {
        final allStories = controller.userStories;
        final myStory = controller.myStory;
        final otherStories = controller.otherStories;
        final bool hasMyStory = myStory != null &&
            myStory.stories != null &&
            myStory.stories!.isNotEmpty;

        return ListView.builder(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          itemCount: 1 + otherStories.length,
          itemBuilder: (context, index) {
            if (index == 0) {
              // 1. "Your Story" item
              return _buildMyStoryItem(context, hasMyStory, myStory, allStories);
            }

            // Other users' stories
            final uStory = otherStories[index - 1];
            final bool isViewed = controller.isStoryViewed(uStory);
            final int fullIndex = allStories.indexOf(uStory);

            return _buildOtherStoryItem(
              context,
              uStory,
              isViewed,
              allStories,
              fullIndex >= 0 ? fullIndex : index - 1,
            );
          },
        );
      }),
    );
  }

  Widget _buildMyStoryItem(
    BuildContext context,
    bool hasMyStory,
    UserStory? myStory,
    List<UserStory> allStories,
  ) {
    return GestureDetector(
      onTap: () {
        if (hasMyStory) {
          Get.to(() => StoryView(
                userStory: myStory!,
                allUserStories: allStories,
                initialUserIndex: allStories.indexOf(myStory),
              ));
        } else {
          Get.to(() => const CreateStoryView());
        }
      },
      child: Container(
        width: 72,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 62,
                  height: 62,
                  padding: EdgeInsets.all(hasMyStory ? 2.2 : 0),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: hasMyStory
                        ? const LinearGradient(
                            colors: [
                              Color(0xFF833AB4),
                              Color(0xFFFD1D1D),
                              Color(0xFFFCAF45),
                            ],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          )
                        : null,
                    border: hasMyStory
                        ? null
                        : Border.all(color: Colors.grey.shade300, width: 1.5),
                  ),
                  child: Container(
                    padding: EdgeInsets.all(hasMyStory ? 1.5 : 0),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: ClipOval(
                      child: SizedBox(
                        width: 58,
                        height: 58,
                        child: Obx(
                          () => (userProfile.value.isEmpty ||
                                  userProfile.value == "null")
                              ? Image.asset(
                                  (getstorage.read('Gender') == "male")
                                      ? AppImages.maleUser
                                      : AppImages.femaleUser,
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                )
                              : AppAnimatedAwareNetworkImage(
                                  imageUrl: _resolveImage(userProfile.value),
                                  width: 58,
                                  height: 58,
                                  fit: BoxFit.cover,
                                  placeholder: AppMediaImage(
                                    AppImages.maleUser,
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.cover,
                                  ),
                                  errorWidget: Image.asset(
                                    AppImages.maleUser,
                                    width: 58,
                                    height: 58,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Plus button badge
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () => Get.to(() => const CreateStoryView()),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0095F6),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 3,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.add, color: Colors.white, size: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              "Your story",
              style: TextStyle(
                color: Colors.black87,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtherStoryItem(
    BuildContext context,
    UserStory uStory,
    bool isViewed,
    List<UserStory> allStories,
    int initialIndex,
  ) {
    return GestureDetector(
      onTap: () {
        Get.to(() => StoryView(
              userStory: uStory,
              allUserStories: allStories,
              initialUserIndex: initialIndex,
            ));
      },
      child: Container(
        width: 72,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 62,
              height: 62,
              padding: const EdgeInsets.all(2.2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isViewed
                    ? LinearGradient(
                        colors: [Colors.grey.shade400, Colors.grey.shade300],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      )
                    : const LinearGradient(
                        colors: [
                          Color(0xFF833AB4),
                          Color(0xFFC13584),
                          Color(0xFFE1306C),
                          Color(0xFFFD1D1D),
                          Color(0xFFFCAF45),
                        ],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
              ),
              child: Container(
                padding: const EdgeInsets.all(1.5),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: 55,
                    height: 55,
                    child: (uStory.profileImage == null ||
                            uStory.profileImage!.isEmpty ||
                            uStory.profileImage == "null")
                        ? Image.asset(
                            AppImages.maleUser,
                            width: 55,
                            height: 55,
                            fit: BoxFit.cover,
                          )
                        : AppAnimatedAwareNetworkImage(
                            imageUrl: _resolveImage(uStory.profileImage),
                            width: 55,
                            height: 55,
                            fit: BoxFit.cover,
                            placeholder: AppMediaImage(
                              AppImages.maleUser,
                              width: 55,
                              height: 55,
                              fit: BoxFit.cover,
                            ),
                            errorWidget: Image.asset(
                              AppImages.maleUser,
                              width: 55,
                              height: 55,
                              fit: BoxFit.cover,
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              uStory.name ?? "User",
              style: TextStyle(
                color: isViewed ? Colors.black54 : Colors.black87,
                fontSize: 11,
                fontWeight: isViewed ? FontWeight.normal : FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
