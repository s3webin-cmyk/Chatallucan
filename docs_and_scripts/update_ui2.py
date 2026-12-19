import os

filepath = '/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/AdminDashboard/views/admin_dashboard_view.dart'

with open(filepath, 'r') as f:
    content = f.read()

# Add edit option to popup menu
content = content.replace(
    "} else if (value == 'frame') {",
    "} else if (value == 'edit') {\n                          _showEditDialog(context, user);\n                        } else if (value == 'frame') {"
)

content = content.replace(
    "const PopupMenuItem(value: 'frame', child: Text('Assign Frame')),",
    "const PopupMenuItem(value: 'edit', child: Text('Edit Details')),\n                        const PopupMenuItem(value: 'frame', child: Text('Assign Frame')),"
)

# Add _showEditDialog function
edit_dialog_code = """

  void _showEditDialog(BuildContext context, dynamic user) {
    TextEditingController nameCtrl = TextEditingController(text: user["name"] ?? "");
    TextEditingController bioCtrl = TextEditingController(text: user["bio"] ?? "");
    TextEditingController coinsCtrl = TextEditingController(text: (user["coin"] ?? 0).toString());
    TextEditingController diamondsCtrl = TextEditingController(text: (user["diamond"] ?? 0).toString());

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Edit User Details"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: "Name")),
                TextField(controller: bioCtrl, decoration: const InputDecoration(labelText: "Bio")),
                TextField(controller: coinsCtrl, decoration: const InputDecoration(labelText: "Coins"), keyboardType: TextInputType.number),
                TextField(controller: diamondsCtrl, decoration: const InputDecoration(labelText: "Diamonds"), keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text("Cancel")),
            TextButton(
              onPressed: () {
                Get.back();
                controller.manageUser(user["_id"], "update", extraData: {
                  "name": nameCtrl.text,
                  "bio": bioCtrl.text,
                  "coin": coinsCtrl.text,
                  "diamond": diamondsCtrl.text,
                });
              },
              child: const Text("Save"),
            ),
          ],
        );
      }
    );
  }
"""

if "_showEditDialog" not in content:
    content = content.replace("void _showFrameSelectionDialog", edit_dialog_code + "\n  void _showFrameSelectionDialog")

with open(filepath, 'w') as f:
    f.write(content)

print("Updated UI with Edit Details dialog!")
