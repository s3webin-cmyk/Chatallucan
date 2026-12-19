import 'dart:convert';

GetAllPostModel getAllPostModelFromJson(String str) =>
    GetAllPostModel.fromJson(json.decode(str));
String getAllPostModelToJson(GetAllPostModel data) =>
    json.encode(data.toJson());

class GetAllPostModel {
  GetAllPostModel({
    bool? status,
    String? message,
    List<UserPost>? userPost,
  }) {
    _status = status;
    _message = message;
    _userPost = userPost;
  }

  GetAllPostModel.fromJson(dynamic json) {
    _status = json['status'];
    _message = json['message'];
    if (json['userPost'] != null) {
      _userPost = [];
      json['userPost'].forEach((v) {
        _userPost?.add(UserPost.fromJson(v));
      });
    }
  }
  bool? _status;
  String? _message;
  List<UserPost>? _userPost;
  GetAllPostModel copyWith({
    bool? status,
    String? message,
    List<UserPost>? userPost,
  }) =>
      GetAllPostModel(
        status: status ?? _status,
        message: message ?? _message,
        userPost: userPost ?? _userPost,
      );
  bool? get status => _status;
  String? get message => _message;
  List<UserPost>? get userPost => _userPost;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['status'] = _status;
    map['message'] = _message;
    if (_userPost != null) {
      map['userPost'] = _userPost?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

UserPost userPostFromJson(String str) => UserPost.fromJson(json.decode(str));
String userPostToJson(UserPost data) => json.encode(data.toJson());

class UserPost {
  UserPost({
    String? id,
    String? description,
    String? postImage,
    String? video,
    String? date,
    String? createdAt,
    List<UserLike>? userLike,
    bool? isLike,
    num? like,
    num? comment,
    num? gift,
    List<UserGift>? userGift,
    String? userId,
    String? name,
    String? email,
    String? profileImage,
    bool? isFake,
  }) {
    _id = id;
    _description = description;
    _postImage = postImage;
    _video = video;
    _date = date;
    _createdAt = createdAt;
    _userLike = userLike;
    _isLike = isLike;
    _like = like;
    _comment = comment;
    _gift = gift;
    _userGift = userGift;
    _userId = userId;
    _name = name;
    _email = email;
    _profileImage = profileImage;
    _isFake = isFake;
  }

  UserPost.fromJson(dynamic json) {
    _id = json['_id']?.toString();
    _description = json['description']?.toString();
    _postImage = json['postImage']?.toString();
    _video = json['video']?.toString();
    _date = json['date']?.toString();
    _createdAt = json['createdAt']?.toString();
    if (json['userLike'] != null) {
      _userLike = [];
      json['userLike'].forEach((v) {
        _userLike?.add(UserLike.fromJson(v));
      });
    }
    _isLike = json['isLike'] == true;
    _like = json['like'] is num ? json['like'] : (num.tryParse(json['like']?.toString() ?? '0') ?? 0);
    _comment = json['comment'] is num ? json['comment'] : (num.tryParse(json['comment']?.toString() ?? '0') ?? 0);
    _gift = json['gift'] is num ? json['gift'] : (num.tryParse(json['gift']?.toString() ?? '0') ?? 0);
    if (json['userGift'] != null) {
      _userGift = [];
      json['userGift'].forEach((v) {
        _userGift?.add(UserGift.fromJson(v));
      });
    }
    _userId = json['userId']?.toString();
    _name = json['name']?.toString();
    _email = json['email']?.toString();
    _profileImage = json['profileImage']?.toString();
    _isFake = json['isFake'] == true;
  }
  String? _id;
  String? _description;
  String? _postImage;
  String? _video;
  String? _date;
  String? _createdAt;
  List<UserLike>? _userLike;
  bool? _isLike;
  num? _like;
  num? _comment;
  num? _gift;
  List<UserGift>? _userGift;
  String? _userId;
  String? _name;
  String? _email;
  String? _profileImage;
  bool? _isFake;
  UserPost copyWith({
    String? id,
    String? description,
    String? postImage,
    String? video,
    String? date,
    String? createdAt,
    List<UserLike>? userLike,
    bool? isLike,
    num? like,
    num? comment,
    num? gift,
    List<UserGift>? userGift,
    String? userId,
    String? name,
    String? email,
    String? profileImage,
    bool? isFake,
  }) =>
      UserPost(
        id: id ?? _id,
        description: description ?? _description,
        postImage: postImage ?? _postImage,
        video: video ?? _video,
        date: date ?? _date,
        createdAt: createdAt ?? _createdAt,
        userLike: userLike ?? _userLike,
        isLike: isLike ?? _isLike,
        like: like ?? _like,
        comment: comment ?? _comment,
        gift: gift ?? _gift,
        userGift: userGift ?? _userGift,
        userId: userId ?? _userId,
        name: name ?? _name,
        email: email ?? _email,
        profileImage: profileImage ?? _profileImage,
        isFake: isFake ?? _isFake,
      );
  String? get id => _id;
  String? get description => _description;
  String? get postImage => _postImage;
  String? get video => _video;
  String? get date => _date;
  String? get createdAt => _createdAt;
  List<UserLike>? get userLike => _userLike;
  bool? get isLike => _isLike;
  num? get like => _like;
  num? get comment => _comment;
  num? get gift => _gift;
  List<UserGift>? get userGift => _userGift;
  String? get userId => _userId;
  String? get name => _name;
  String? get email => _email;
  String? get profileImage => _profileImage;
  bool? get isFake => _isFake;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['description'] = _description;
    map['postImage'] = _postImage;
    map['video'] = _video;
    map['date'] = _date;
    map['createdAt'] = _createdAt;
    if (_userLike != null) {
      map['userLike'] = _userLike?.map((v) => v.toJson()).toList();
    }
    map['isLike'] = _isLike;
    map['like'] = _like;
    map['comment'] = _comment;
    map['gift'] = _gift;
    if (_userGift != null) {
      map['userGift'] = _userGift?.map((v) => v.toJson()).toList();
    }
    map['userId'] = _userId;
    map['name'] = _name;
    map['email'] = _email;
    map['profileImage'] = _profileImage;
    map['isFake'] = _isFake;
    return map;
  }
}

UserGift userGiftFromJson(String str) => UserGift.fromJson(json.decode(str));
String userGiftToJson(UserGift data) => json.encode(data.toJson());

class UserGift {
  UserGift({
    String? id,
    String? postId,
    String? userId,
    String? name,
    String? profileImage,
    String? gift,
  }) {
    _id = id;
    _postId = postId;
    _userId = userId;
    _name = name;
    _profileImage = profileImage;
    _gift = gift;
  }

  UserGift.fromJson(dynamic json) {
    _id = json['_id'];
    _postId = json['postId'];
    _userId = json['userId'];
    _name = json['name'];
    _profileImage = json['profileImage'];
    _gift = json['gift'];
  }
  String? _id;
  String? _postId;
  String? _userId;
  String? _name;
  String? _profileImage;
  String? _gift;
  UserGift copyWith({
    String? id,
    String? postId,
    String? userId,
    String? name,
    String? profileImage,
    String? gift,
  }) =>
      UserGift(
        id: id ?? _id,
        postId: postId ?? _postId,
        userId: userId ?? _userId,
        name: name ?? _name,
        profileImage: profileImage ?? _profileImage,
        gift: gift ?? _gift,
      );
  String? get id => _id;
  String? get postId => _postId;
  String? get userId => _userId;
  String? get name => _name;
  String? get profileImage => _profileImage;
  String? get gift => _gift;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['postId'] = _postId;
    map['userId'] = _userId;
    map['name'] = _name;
    map['profileImage'] = _profileImage;
    map['gift'] = _gift;
    return map;
  }
}

UserLike userLikeFromJson(String str) => UserLike.fromJson(json.decode(str));
String userLikeToJson(UserLike data) => json.encode(data.toJson());

class UserLike {
  UserLike({
    String? id,
    String? postId,
    String? userId,
    String? name,
    String? profileImage,
  }) {
    _id = id;
    _postId = postId;
    _userId = userId;
    _name = name;
    _profileImage = profileImage;
  }

  UserLike.fromJson(dynamic json) {
    _id = json['_id'];
    _postId = json['postId'];
    _userId = json['userId'];
    _name = json['name'];
    _profileImage = json['profileImage'];
  }
  String? _id;
  String? _postId;
  String? _userId;
  String? _name;
  String? _profileImage;
  UserLike copyWith({
    String? id,
    String? postId,
    String? userId,
    String? name,
    String? profileImage,
  }) =>
      UserLike(
        id: id ?? _id,
        postId: postId ?? _postId,
        userId: userId ?? _userId,
        name: name ?? _name,
        profileImage: profileImage ?? _profileImage,
      );
  String? get id => _id;
  String? get postId => _postId;
  String? get userId => _userId;
  String? get name => _name;
  String? get profileImage => _profileImage;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['postId'] = _postId;
    map['userId'] = _userId;
    map['name'] = _name;
    map['profileImage'] = _profileImage;
    return map;
  }
}
