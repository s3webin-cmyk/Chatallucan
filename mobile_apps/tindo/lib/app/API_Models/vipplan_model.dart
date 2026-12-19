class VipPlanModel {
  bool? status;
  String? message;
  List<VipPlan>? plans;

  VipPlanModel({this.status, this.message, this.plans});

  VipPlanModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['plans'] != null) {
      plans = <VipPlan>[];
      json['plans'].forEach((v) {
        plans!.add(VipPlan.fromJson(v));
      });
    }
  }
}

class VipPlan {
  String? id;
  String? name;
  int? coin;
  int? validity;
  String? description;

  VipPlan({this.id, this.name, this.coin, this.validity, this.description});

  VipPlan.fromJson(Map<String, dynamic> json) {
    id = json['_id'];
    name = json['name'];
    coin = json['coin'];
    validity = json['validity'];
    description = json['description'];
  }
}
