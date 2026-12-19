class StoryModel {
  bool? status;
  String? message;
  List<UserStory>? stories;

  StoryModel({this.status, this.message, this.stories});

  StoryModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['stories'] != null) {
      stories = <UserStory>[];
      json['stories'].forEach((v) {
        stories!.add(UserStory.fromJson(v));
      });
    }
  }
}

class UserStory {
  String? sId;
  String? name;
  String? profileImage;
  List<StoryItem>? stories;

  UserStory({this.sId, this.name, this.profileImage, this.stories});

  UserStory.fromJson(Map<String, dynamic> json) {
    sId = json['_id'];
    name = json['name'];
    profileImage = json['profileImage'];
    if (json['stories'] != null) {
      stories = <StoryItem>[];
      json['stories'].forEach((v) {
        stories!.add(StoryItem.fromJson(v));
      });
    }
  }
}

class StoryItem {
  String? sId;
  String? image;
  String? video;
  String? musicTitle;
  String? musicUrl;
  List<String>? viewers;
  String? createdAt;

  StoryItem({this.sId, this.image, this.video, this.musicTitle, this.musicUrl, this.viewers, this.createdAt});

  StoryItem.fromJson(Map<String, dynamic> json) {
    sId = json['_id'];
    image = json['image'];
    video = json['video'];
    musicTitle = json['musicTitle'];
    musicUrl = json['musicUrl'];
    viewers = json['viewers'] != null ? List<String>.from(json['viewers']) : [];
    createdAt = json['createdAt'];
  }
}
