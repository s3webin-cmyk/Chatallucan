import re

# Fix AdminDashboardController
path1 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/AdminDashboard/controllers/admin_dashboard_controller.dart"
with open(path1, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("AppUrl.baseUrl", "Constant.BASE_URL")
content = content.replace("AppUrl.key", "Constant.SECRET_KEY")

with open(path1, "w", encoding="utf-8") as f:
    f.write(content)

# Fix DiamondRequestService
path2 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/API_Services/diamond_request_service.dart"
with open(path2, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("AppUrl.baseUrl", "Constant.BASE_URL")
content = content.replace("AppUrl.key", "Constant.SECRET_KEY")

with open(path2, "w", encoding="utf-8") as f:
    f.write(content)

# Fix Refill_coin.dart
path3 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart"
with open(path3, "r", encoding="utf-8") as f:
    content = f.read()

content = re.sub(r"Stripe\.publishableKey.*?stripePayController\.makePayment.*?\}", "", content, flags=re.DOTALL)
content = re.sub(r"StripeService\(\).*?\}\);", "", content, flags=re.DOTALL)
content = re.sub(r"Stripe\.publishableKey = stripPublishableKey;\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n.*?\n", "", content)

# I will just remove the whole onTap body and make it do nothing since `purchaseSheet` handles the request.
on_tap_body = """
              Fluttertoast.showToast(
                msg: "Select a plan above to request diamonds",
                toastLength: Toast.LENGTH_LONG,
                gravity: ToastGravity.SNACKBAR,
                timeInSecForIosWeb: 1,
                backgroundColor: ThemeColor.white,
                textColor: ThemeColor.pink,
                fontSize: 16.0,
              );
"""
content = re.sub(r"Fluttertoast\.showToast\(\n                msg: \"Redirecting\.\.\.\",.*?stripePayController\.makePayment.*?\}", on_tap_body, content, flags=re.DOTALL)
content = re.sub(r"if \(coinsController\.paymentChoice1\.value\).*?StripeService\(\).*?\}\);", "", content, flags=re.DOTALL)

with open(path3, "w", encoding="utf-8") as f:
    f.write(content)

print("Files fixed")
