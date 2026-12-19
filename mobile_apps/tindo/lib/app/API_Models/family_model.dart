import 'dart:convert';

FamilyModel familyModelFromJson(String str) => FamilyModel.fromJson(json.decode(str));
String familyModelToJson(FamilyModel data) => json.encode(data.toJson());

class FamilyModel {
  FamilyModel({
    bool? status,
    String? message,
    Family? family,
  }) {
    _status = status;
    _message = message;
    _family = family;
  }

  FamilyModel.fromJson(dynamic json) {
    _status = json['status'];
    _message = json['message'];
    _family = json['family'] != null ? Family.fromJson(json['family']) : null;
  }
  bool? _status;
  String? _message;
  Family? _family;

  bool? get status => _status;
  String? get message => _message;
  Family? get family => _family;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['status'] = _status;
    map['message'] = _message;
    if (_family != null) {
      map['family'] = _family?.toJson();
    }
    return map;
  }
}

class FamilyListModel {
  FamilyListModel({
    bool? status,
    String? message,
    List<Family>? families,
  }) {
    _status = status;
    _message = message;
    _families = families;
  }

  FamilyListModel.fromJson(dynamic json) {
    _status = json['status'];
    _message = json['message'];
    if (json['families'] != null) {
      _families = [];
      json['families'].forEach((v) {
        _families?.add(Family.fromJson(v));
      });
    }
  }
  bool? _status;
  String? _message;
  List<Family>? _families;

  bool? get status => _status;
  String? get message => _message;
  List<Family>? get families => _families;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['status'] = _status;
    map['message'] = _message;
    if (_families != null) {
      map['families'] = _families?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

class Family {
  Family({
    String? id,
    String? name,
    String? image,
    String? bio,
    String? ownerId,
    List<Member>? members,
    num? totalStars,
    num? level,
  }) {
    _id = id;
    _name = name;
    _image = image;
    _bio = bio;
    _ownerId = ownerId;
    _members = members;
    _totalStars = totalStars;
    _level = level;
  }

  Family.fromJson(dynamic json) {
    _id = json['_id'];
    _name = json['name'];
    _image = json['image'];
    _bio = json['bio'];
    _ownerId = json['ownerId'] is Map ? json['ownerId']['_id'] : json['ownerId'];
    if (json['members'] != null) {
      _members = [];
      json['members'].forEach((v) {
        _members?.add(Member.fromJson(v));
      });
    }
    _totalStars = json['totalStars'];
    _level = json['level'];
  }

  String? _id;
  String? _name;
  String? _image;
  String? _bio;
  String? _ownerId;
  List<Member>? _members;
  num? _totalStars;
  num? _level;

  String? get id => _id;
  String? get name => _name;
  String? get image => _image;
  String? get bio => _bio;
  String? get ownerId => _ownerId;
  List<Member>? get members => _members;
  num? get totalStars => _totalStars;
  num? get level => _level;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['name'] = _name;
    map['image'] = _image;
    map['bio'] = _bio;
    map['ownerId'] = _ownerId;
    if (_members != null) {
      map['members'] = _members?.map((v) => v.toJson()).toList();
    }
    map['totalStars'] = _totalStars;
    map['level'] = _level;
    return map;
  }
}

class Member {
  Member({
    String? userId,
    String? name,
    String? profileImage,
    String? role,
    String? joinedAt,
  }) {
    _userId = userId;
    _name = name;
    _profileImage = profileImage;
    _role = role;
    _joinedAt = joinedAt;
  }

  Member.fromJson(dynamic json) {
    if (json['userId'] is Map) {
      _userId = json['userId']['_id'];
      _name = json['userId']['name'];
      _profileImage = json['userId']['profileImage'];
    } else {
      _userId = json['userId'];
    }
    _role = json['role'];
    _joinedAt = json['joinedAt'];
  }

  String? _userId;
  String? _name;
  String? _profileImage;
  String? _role;
  String? _joinedAt;

  String? get userId => _userId;
  String? get name => _name;
  String? get profileImage => _profileImage;
  String? get role => _role;
  String? get joinedAt => _joinedAt;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['userId'] = _userId;
    map['role'] = _role;
    map['joinedAt'] = _joinedAt;
    return map;
  }
}
