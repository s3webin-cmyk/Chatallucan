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
    debug: true,
    parseUserConstructor: (username, password, email,
            {client, debug, sessionToken}) =>
        UserModel(username, password, email),
  );

  print("Querying all users...");
  QueryBuilder<UserModel> query = QueryBuilder<UserModel>(UserModel.clone());
  // Limit to a large number to get all users
  query.limit(1000);
  ParseResponse response = await query.query();

  if (response.success && response.results != null) {
    List<dynamic> users = response.results!;
    print("Found ${users.length} users in the database.");

    for (var u in users) {
      UserModel user = u as UserModel;
      String? role = user.getUserRole;
      String? email = user.getEmail;
      String? username = user.getUsername;
      
      if (role == UserModel.roleAdmin) {
        print("Skipping admin user: $username ($email)");
      } else {
        print("Deleting user: $username ($email)...");
        ParseResponse deleteResponse = await user.delete();
        if (deleteResponse.success) {
          print("Successfully deleted user: $username");
        } else {
          print("Failed to delete user $username: Code ${deleteResponse.error?.code}, Message: ${deleteResponse.error?.message}");
        }
      }
    }
  } else {
    print("Failed to query users: Code ${response.error?.code}, Message: ${response.error?.message}");
  }
  
  print("Finished.");
  exit(0);
}
