import 'package:get/get.dart';
import 'package:chat_all_u_can/app/API_Services/story_services.dart';
import 'package:chat_all_u_can/app/API_Models/story_model.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class StoryController extends GetxController {
  var isLoading = false.obs;
  var isFetching = true.obs;
  var storyModel = StoryModel().obs;
  final StoryServices _storyServices = StoryServices();

  @override
  void onInit() {
    super.onInit();
    fetchStories();
  }

  void fetchStories() async {
    try {
      isFetching(true);
      var stories = await _storyServices.getStories(userID);
      if (stories != null) {
        storyModel.value = stories;
      }
    } finally {
      isFetching(false);
    }
  }

  List<UserStory> get userStories => storyModel.value.stories ?? [];

  UserStory? get myStory =>
      userStories.firstWhereOrNull((s) => s.sId == userID);

  List<UserStory> get otherStories =>
      userStories.where((s) => s.sId != userID).toList();

  bool isStoryViewed(UserStory uStory) {
    if (uStory.stories == null || uStory.stories!.isEmpty) return false;
    for (var s in uStory.stories!) {
      if (s.viewers == null || !s.viewers!.contains(userID)) {
        return false;
      }
    }
    return true;
  }

  void viewStory(String storyId) async {
    await _storyServices.viewStory(userID, storyId);
    // Mark as viewed locally
    for (var u in userStories) {
      for (var s in u.stories ?? <StoryItem>[]) {
        if (s.sId == storyId && s.viewers != null && !s.viewers!.contains(userID)) {
          s.viewers!.add(userID);
        }
      }
    }
    storyModel.refresh();
  }

  Future<bool> uploadStory(
    String filePath,
    bool isVideo, {
    String? musicTitle,
    String? musicUrl,
    String? audioPath,
  }) async {
    try {
      isLoading(true);
      var result = await _storyServices.uploadStory(
        userID,
        filePath,
        isVideo,
        musicTitle: musicTitle,
        musicUrl: musicUrl,
        audioPath: audioPath,
      );
      if (result != null) {
        fetchStories(); // Refresh stories
        return true;
      } else {
        return false;
      }
    } finally {
      isLoading(false);
    }
  }
}
