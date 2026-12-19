class AgentModel {
  bool? status;
  String? message;
  List<Agent>? agents;

  AgentModel({this.status, this.message, this.agents});

  AgentModel.fromJson(Map<String, dynamic> json) {
    status = json['status'];
    message = json['message'];
    if (json['agents'] != null) {
      agents = <Agent>[];
      json['agents'].forEach((v) {
        agents!.add(Agent.fromJson(v));
      });
    }
  }
}

class Agent {
  String? sId;
  String? name;
  String? image;
  String? uniqueId;
  int? availableStock;
  String? mobileNumber;
  String? whatsappLink;

  Agent(
      {this.sId,
      this.name,
      this.image,
      this.uniqueId,
      this.availableStock,
      this.mobileNumber,
      this.whatsappLink});

  Agent.fromJson(Map<String, dynamic> json) {
    sId = json['_id'];
    name = json['name'];
    image = json['image'];
    uniqueId = json['uniqueId']?.toString();
    availableStock = json['availableStock'] != null ? num.tryParse(json['availableStock'].toString())?.toInt() : 0;
    mobileNumber = json['mobileNumber']?.toString();
    whatsappLink = json['whatsappLink']?.toString();
  }
}
