class WalletStatsModel {
  bool? status;
  String? message;
  Data? data;

  WalletStatsModel({this.status, this.message, this.data});

  WalletStatsModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    data = json['data'] != null ? Data.fromJson(json['data']) : null;
  }
}

class Data {
  int? stars;
  int? coins;
  int? purchasedCoin;
  int? level;
  List<WalletPlan>? directPlans;
  List<WalletPlan>? agentPackages;

  Data(
      {this.stars,
      this.coins,
      this.purchasedCoin,
      this.level,
      this.directPlans,
      this.agentPackages});

  Data.fromJson(Map<String, dynamic> json) {
    stars = json['stars'] != null ? num.tryParse(json['stars'].toString())?.toInt() : 0;
    coins = json['diamonds'] != null ? num.tryParse(json['diamonds'].toString())?.toInt() : 0;
    purchasedCoin = json['purchasedCoin'] != null ? num.tryParse(json['purchasedCoin'].toString())?.toInt() : 0;
    level = json['level'] != null ? num.tryParse(json['level'].toString())?.toInt() : 1;
    
    if (json['directPlans'] != null) {
      directPlans = <WalletPlan>[];
      json['directPlans'].forEach((v) {
        directPlans!.add(WalletPlan.fromJson(v));
      });
    }
    if (json['agentPackages'] != null) {
      agentPackages = <WalletPlan>[];
      json['agentPackages'].forEach((v) {
        agentPackages!.add(WalletPlan.fromJson(v));
      });
    }
  }
}

class WalletPlan {
  String? sId;
  int? coin;
  int? extraCoin;
  double? dollar;
  String? productKey;
  int? platFormType;
  int? planType;
  String? currencySymbol;
  String? tag;
  bool? isActive;

  WalletPlan(
      {this.sId,
      this.coin,
      this.extraCoin,
      this.dollar,
      this.productKey,
      this.platFormType,
      this.planType,
      this.currencySymbol,
      this.tag,
      this.isActive});

  WalletPlan.fromJson(Map<String, dynamic> json) {
    sId = json['_id'];
    coin = json['coin'] != null ? num.tryParse(json['coin'].toString())?.toInt() : 0;
    extraCoin = json['extraCoin'] != null ? num.tryParse(json['extraCoin'].toString())?.toInt() : 0;
    dollar = json['dollar'] != null ? num.tryParse(json['dollar'].toString())?.toDouble() : 0.0;
    productKey = json['productKey'];
    platFormType = json['platFormType'] != null ? num.tryParse(json['platFormType'].toString())?.toInt() : 0;
    planType = json['planType'] != null ? num.tryParse(json['planType'].toString())?.toInt() : 0;
    currencySymbol = json['currencySymbol'];
    tag = json['tag'];
    isActive = json['isActive'];
  }
}
