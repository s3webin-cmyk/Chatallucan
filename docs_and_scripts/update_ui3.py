import os

filepath = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart'

with open(filepath, 'r') as f:
    content = f.read()

# Add imports if missing
if "import 'dart:convert';" not in content:
    content = content.replace("import 'package:flutter/material.dart';", "import 'package:flutter/material.dart';\nimport 'dart:convert';\nimport 'package:http/http.dart' as http;\nimport 'package:alive_dream/app/API_Services/app_url.dart';")

# Add state variables and fetch function
state_vars = """
  List<dynamic> _admins = [];
  bool _isLoadingAdmins = true;

  @override
  void initState() {
    super.initState();
    _fetchAdmins();
  }

  Future<void> _fetchAdmins() async {
    try {
      final response = await http.get(Uri.parse("${Constant.BASE_URL}appAdmin/listAdmins"), headers: {"key": Constant.SECRET_KEY});
      final data = json.decode(response.body);
      if (data['status'] == true) {
        setState(() {
          _admins = data['admins'];
          _isLoadingAdmins = false;
        });
      }
    } catch (e) {
      setState(() { _isLoadingAdmins = false; });
    }
  }
"""

if "_fetchAdmins" not in content:
    content = content.replace("  bool _isLoading = false;", "  bool _isLoading = false;" + state_vars)

# Add the UI for Admins list below the Submit button
admins_ui = """
                    SizedBox(height: 40),
                    Divider(color: Colors.white24),
                    SizedBox(height: 20),
                    Text("Available Admins", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 10),
                    _isLoadingAdmins 
                      ? CircularProgressIndicator() 
                      : _admins.isEmpty 
                        ? Text("No admins available at the moment.", style: TextStyle(color: Colors.white54))
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: NeverScrollableScrollPhysics(),
                            itemCount: _admins.length,
                            itemBuilder: (context, index) {
                              final admin = _admins[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundImage: NetworkImage(admin["profileImage"] ?? "https://via.placeholder.com/150"),
                                ),
                                title: Text(admin["name"] ?? "Admin", style: TextStyle(color: Colors.white)),
                                subtitle: Text(admin["email"] ?? "", style: TextStyle(color: Colors.white54)),
                                trailing: Icon(Icons.verified, color: Colors.blue),
                              );
                            }
                          ),
"""

if "Available Admins" not in content:
    content = content.replace(
        """child: _isLoading 
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("Submit Request", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),""",
        """child: _isLoading 
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("Submit Request", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),""" + admins_ui
    )

with open(filepath, 'w') as f:
    f.write(content)

print("Updated Refill_coin.dart")
