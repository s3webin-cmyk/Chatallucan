import 'dart:convert';

RankingModel rankingModelFromJson(String str) => RankingModel.fromJson(json.decode(str));

class RankingModel {
  RankingModel({
    bool? status,
    String? message,
    List<RankingItem>? list,
  }) {
    _status = status;
    _message = message;
    _list = list;
  }

  RankingModel.fromJson(dynamic json) {
    _status = json['status'];
    _message = json['message'];
    if (json['list'] != null) {
      _list = [];
      json['list'].forEach((v) {
        _list?.add(RankingItem.fromJson(v));
      });
    }
  }
  bool? _status;
  String? _message;
  List<RankingItem>? _list;

  bool? get status => _status;
  String? get message => _message;
  List<RankingItem>? get list => _list;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['status'] = _status;
    map['message'] = _message;
    if (_list != null) {
      map['list'] = _list?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

class RankingItem {
  RankingItem({
    String? id,
    String? name,
    String? profileImage,
    num? spentCoin,
    num? diamond,
    num? totalStars,
    num? level,
    String? image,
    String? uniqueId,
    String? ownerId,
    String? ownerName,
    String? ownerUniqueId,
    String? ownerProfileImage,
    String? bio,
    bool? isVip,
  }) {
    _id = id;
    _name = name;
    _profileImage = profileImage;
    _spentCoin = spentCoin;
    _diamond = diamond;
    _totalStars = totalStars;
    _level = level;
    _image = image;
    _uniqueId = uniqueId;
    _ownerId = ownerId;
    _ownerName = ownerName;
    _ownerUniqueId = ownerUniqueId;
    _ownerProfileImage = ownerProfileImage;
    _bio = bio;
    _isVip = isVip;
  }

  RankingItem.fromJson(dynamic json) {
    _id = json['_id']?.toString();
    _name = json['name']?.toString();
    _profileImage = json['profileImage']?.toString();
    
    // Robust type casting for numerical values
    _spentCoin = json['spentCoin'] != null ? num.tryParse(json['spentCoin'].toString()) : 0;
    _diamond = json['diamond'] != null ? num.tryParse(json['diamond'].toString()) : 0;
    _totalStars = json['totalStars'] != null ? num.tryParse(json['totalStars'].toString()) : 0;
    _level = json['level'] != null ? num.tryParse(json['level'].toString()) : 1;
    
    _image = json['image']?.toString();
    _uniqueId = json['uniqueId']?.toString();
    _bio = json['bio']?.toString();
    _isVip = json['isVip'] == true || json['isVIP'] == true;

    final rawOwner = json['ownerId'];
    if (rawOwner is Map) {
      _ownerId = rawOwner['_id']?.toString();
      _ownerName = rawOwner['name']?.toString();
      _ownerUniqueId = rawOwner['uniqueId']?.toString();
      _ownerProfileImage = rawOwner['profileImage']?.toString();
    } else if (rawOwner != null) {
      _ownerId = rawOwner.toString();
    }
  }

  String? _id;
  String? _name;
  String? _profileImage;
  num? _spentCoin;
  num? _diamond;
  num? _totalStars;
  num? _level;
  String? _image;
  String? _uniqueId;
  String? _ownerId;
  String? _ownerName;
  String? _ownerUniqueId;
  String? _ownerProfileImage;
  String? _bio;
  bool? _isVip;

  String? get id => _id;
  String? get name => _name;
  String? get profileImage => _profileImage;
  num? get spentCoin => _spentCoin;
  num? get diamond => _diamond;
  num? get totalStars => _totalStars;
  num? get level => _level;
  String? get image => _image;
  String? get uniqueId => _uniqueId;
  String? get ownerId => _ownerId;
  String? get ownerName => _ownerName;
  String? get ownerUniqueId => _ownerUniqueId;
  String? get ownerProfileImage => _ownerProfileImage;
  String? get bio => _bio;
  bool? get isVip => _isVip;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['name'] = _name;
    map['profileImage'] = _profileImage;
    map['spentCoin'] = _spentCoin;
    map['diamond'] = _diamond;
    map['totalStars'] = _totalStars;
    map['level'] = _level;
    map['image'] = _image;
    map['uniqueId'] = _uniqueId;
    map['ownerId'] = _ownerId;
    map['ownerName'] = _ownerName;
    map['ownerUniqueId'] = _ownerUniqueId;
    map['ownerProfileImage'] = _ownerProfileImage;
    map['bio'] = _bio;
    map['isVip'] = _isVip;
    map['isVIP'] = _isVip;
    return map;
  }
}
