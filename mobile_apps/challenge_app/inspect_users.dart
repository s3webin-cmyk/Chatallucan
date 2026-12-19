import 'package:parse_server_sdk_flutter/parse_server_sdk.dart';
import 'package:belkash/models/UserModel.dart';
import 'package:belkash/configurations/global_config.dart';
import 'dart:io';

void main() async {
  print("Initializing Parse...");
  await Parse().initialize(
    Config.appId,
    Config.serverUrl,
    clientKey: Config.clientKey,
    autoSendSessionId: true,
    debug: false,
    parseUserConstructor: (username, password, email,
            {client, debug, sessionToken}) =>
        UserModel(username, password, email),
  );

  print("Querying all users...");
  QueryBuilder<UserModel> query = QueryBuilder<UserModel>(UserModel.clone());
  query.limit(1000);
  ParseResponse response = await query.query();

  if (response.success && response.results != null) {
    List<dynamic> users = response.results!;
    print("Found ${users.length} users in the database.\n");

    for (var u in users) {
      UserModel user = u as UserModel;
      print("User ID: ${user.objectId}");
      print("  Username: ${user.username}");
      print("  Email: ${user.email}");
      print("  FirstName: ${user.getFirstName}");
      print("  FullName: ${user.getFullName}");
      print("  Role: ${user.getUserRole}");
      print("  Avatar: ${user.getAvatarUrl}");
      print("-----------------------------------");
    }
  } else {
    print("Failed to query users: Code ${response.error?.code}, Message: ${response.error?.message}");
  }
  exit(0);
}
