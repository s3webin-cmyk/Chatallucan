import 'dart:convert';

GetGiftModel getGiftModelFromJson(String str) => GetGiftModel.fromJson(json.decode(str));
String getGiftModelToJson(GetGiftModel data) => json.encode(data.toJson());

class GetGiftModel {
  GetGiftModel({
    bool? status,
    String? message,
    List<Gift>? gift,
  }) {
    _status = status;
    _message = message;
    _gift = gift;
  }

  GetGiftModel.fromJson(dynamic json) {
    _status = json['status'];
    _message = json['message'];
    if (json['gift'] != null) {
      _gift = [];
      json['gift'].forEach((v) {
        _gift?.add(Gift.fromJson(v));
      });
    }
  }

  bool? _status;
  String? _message;
  List<Gift>? _gift;

  GetGiftModel copyWith({
    bool? status,
    String? message,
    List<Gift>? gift,
  }) =>
      GetGiftModel(
        status: status ?? _status,
        message: message ?? _message,
        gift: gift ?? _gift,
      );

  bool? get status => _status;
  String? get message => _message;
  List<Gift>? get gift => _gift;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['status'] = _status;
    map['message'] = _message;
    if (_gift != null) {
      map['gift'] = _gift?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

Gift giftFromJson(String str) => Gift.fromJson(json.decode(str));
String giftToJson(Gift data) => json.encode(data.toJson());

class Gift {
  Gift({
    String? id,
    String? key,
    String? name,
    String? badge,
    String? category,
    num? type,
    num? platFormType,
    String? image,
    String? animation,
    String? animationType,
    String? animationStyle,
    num? coin,
    bool? isFree,
    num? unlockLevel,
    num? sortOrder,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    _id = id;
    _key = key;
    _name = name;
    _badge = badge;
    _category = category;
    _type = type;
    _platFormType = platFormType;
    _image = image;
    _animation = animation;
    _animationType = animationType;
    _animationStyle = animationStyle;
    _coin = coin;
    _isFree = isFree;
    _unlockLevel = unlockLevel;
    _sortOrder = sortOrder;
    _isActive = isActive;
    _createdAt = createdAt;
    _updatedAt = updatedAt;
  }

  Gift.fromJson(dynamic json) {
    _id = json['_id']?.toString();
    _key = json['key']?.toString();
    _name = json['name']?.toString();
    _badge = json['badge']?.toString();
    _category = json['category']?.toString();
    _type = json['type'];
    _platFormType = json['platFormType'];
    _image = json['image']?.toString();
    _animation = json['animation']?.toString();
    _animationType = json['animationType']?.toString();
    _animationStyle = json['animationStyle']?.toString();
    _coin = json['coin'];
    _isFree = json['isFree'] is bool ? json['isFree'] : false;
    _unlockLevel = json['unlockLevel'] ?? 1;
    _sortOrder = json['sortOrder'];
    _isActive = json['isActive'] is bool ? json['isActive'] : true;
    _createdAt = json['createdAt']?.toString();
    _updatedAt = json['updatedAt']?.toString();
  }

  String? _id;
  String? _key;
  String? _name;
  String? _badge;
  String? _category;
  num? _type;
  num? _platFormType;
  String? _image;
  String? _animation;
  String? _animationType;
  String? _animationStyle;
  num? _coin;
  bool? _isFree;
  num? _unlockLevel;
  num? _sortOrder;
  bool? _isActive;
  String? _createdAt;
  String? _updatedAt;

  Gift copyWith({
    String? id,
    String? key,
    String? name,
    String? badge,
    String? category,
    num? type,
    num? platFormType,
    String? image,
    String? animation,
    String? animationType,
    String? animationStyle,
    num? coin,
    bool? isFree,
    num? unlockLevel,
    num? sortOrder,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
  }) =>
      Gift(
        id: id ?? _id,
        key: key ?? _key,
        name: name ?? _name,
        badge: badge ?? _badge,
        category: category ?? _category,
        type: type ?? _type,
        platFormType: platFormType ?? _platFormType,
        image: image ?? _image,
        animation: animation ?? _animation,
        animationType: animationType ?? _animationType,
        animationStyle: animationStyle ?? _animationStyle,
        coin: coin ?? _coin,
        isFree: isFree ?? _isFree,
        unlockLevel: unlockLevel ?? _unlockLevel,
        sortOrder: sortOrder ?? _sortOrder,
        isActive: isActive ?? _isActive,
        createdAt: createdAt ?? _createdAt,
        updatedAt: updatedAt ?? _updatedAt,
      );

  String? get id => _id;
  String? get key => _key;
  String? get name => _name;
  String? get badge => _badge;
  String? get category => _category;
  num? get type => _type;
  num? get platFormType => _platFormType;
  String? get image => _image;
  String? get animation => _animation;
  String? get animationType => _animationType;
  String? get animationStyle => _animationStyle;
  num? get coin => _coin;
  bool? get isFree => _isFree;
  num? get unlockLevel => _unlockLevel;
  num? get sortOrder => _sortOrder;
  bool? get isActive => _isActive;
  String? get createdAt => _createdAt;
  String? get updatedAt => _updatedAt;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['_id'] = _id;
    map['key'] = _key;
    map['name'] = _name;
    map['badge'] = _badge;
    map['category'] = _category;
    map['type'] = _type;
    map['platFormType'] = _platFormType;
    map['image'] = _image;
    map['animation'] = _animation;
    map['animationType'] = _animationType;
    map['animationStyle'] = _animationStyle;
    map['coin'] = _coin;
    map['isFree'] = _isFree;
    map['unlockLevel'] = _unlockLevel;
    map['sortOrder'] = _sortOrder;
    map['isActive'] = _isActive;
    map['createdAt'] = _createdAt;
    map['updatedAt'] = _updatedAt;
    return map;
  }
}
