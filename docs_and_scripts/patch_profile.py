import re
import os

path_model = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/API_Models/getuser_profile_model.dart"

with open(path_model, "r", encoding="utf-8") as f:
    content = f.read()

# Add isAppAdmin to UserProfile
if "isAppAdmin" not in content:
    content = re.sub(r"bool\? isFake,", r"bool? isFake, bool? isAppAdmin,", content)
    content = re.sub(r"_isFake = isFake;", r"_isFake = isFake;\n    _isAppAdmin = isAppAdmin;", content)
    content = re.sub(r"_isFake = json\['isFake'\];", r"_isFake = json['isFake'];\n    _isAppAdmin = json['isAppAdmin'];", content)
    content = re.sub(r"bool\? _isFake;", r"bool? _isFake;\n  bool? _isAppAdmin;", content)
    content = re.sub(r"bool\? get isFake => _isFake;", r"bool? get isFake => _isFake;\n  bool? get isAppAdmin => _isAppAdmin;", content)
    content = re.sub(r"map\['isFake'\] = _isFake;", r"map['isFake'] = _isFake;\n    map['isAppAdmin'] = _isAppAdmin;", content)

with open(path_model, "w", encoding="utf-8") as f:
    f.write(content)


path_view = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/user_profile_view.dart"

with open(path_view, "r", encoding="utf-8") as f:
    view_content = f.read()

# Add import if missing
if "admin_dashboard_view.dart" not in view_content:
    view_content = "import 'package:alive_dream/app/modules/AdminDashboard/views/admin_dashboard_view.dart';\n" + view_content

# Add button if isAppAdmin == true
button_code = """
                                      _lightMenuItem(Icons.account_balance_wallet, "Wallet", false, () => Get.to(() => const MyWalletView())),
                                      if (userProfileController.userProfileData.value.userProfile?.isAppAdmin == true)
                                        _lightMenuItem(Icons.admin_panel_settings, "Admin Dashboard", false, () => Get.to(() => AdminDashboardView())),
"""
view_content = view_content.replace('_lightMenuItem(Icons.account_balance_wallet, "Wallet", false, () => Get.to(() => const MyWalletView())),', button_code)

with open(path_view, "w", encoding="utf-8") as f:
    f.write(view_content)

print("Patched model and profile view")
