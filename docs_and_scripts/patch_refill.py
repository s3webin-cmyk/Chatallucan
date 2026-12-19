import re
import os

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart"

with open(path, "r", encoding="utf-8") as f:
    content = f.read()

# Remove razorpay and stripe imports
content = re.sub(r"import 'package:flutter_stripe/flutter_stripe\.dart';\n", "", content)
content = re.sub(r"import 'package:razorpay_flutter/razorpay_flutter\.dart';\n", "", content)
content = re.sub(r"import 'package:alive_dream/app/PaymentMethod/stripe_pay\.dart';\n", "", content)

# Remove Razorpay and Stripe variables and initState
content = re.sub(r"//// ==== RazorPay ==== \\\\\\.*?void openCheckout\(.*?\}\n", "", content, flags=re.DOTALL)

# Replace `purchaseSheet` completely
new_sheet_code = """
  Container purchaseSheet(String planid, String amount, int coins) {
    return Container(
      height: 250,
      width: Get.width,
      decoration: BoxDecoration(
        color: ThemeColor.black,
        borderRadius: const BorderRadius.only(topLeft: Radius.circular(20), topRight: Radius.circular(20)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Text(
              "Request $coins Diamonds for $$amount",
              style: TextStyle(fontSize: 20, color: ThemeColor.white, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              Get.back(); // close sheet
              Fluttertoast.showToast(msg: "Sending request...");
              import 'package:alive_dream/app/API_Services/diamond_request_service.dart';
              bool success = await DiamondRequestService().createRequest(coins);
              if (success) {
                Fluttertoast.showToast(msg: "Request submitted successfully!");
              } else {
                Fluttertoast.showToast(msg: "Failed to submit request.");
              }
            },
            child: Container(
              height: 50,
              width: Get.width * 0.8,
              decoration: BoxDecoration(
                color: ThemeColor.pink,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                "Submit Request",
                style: TextStyle(fontSize: 18, color: ThemeColor.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
"""

content = re.sub(r"  Container purchaseSheet\(String planid, String amount, int coins\) \{.*?(?=\s*@override\n\s*Widget build\(BuildContext context\))", new_sheet_code, content, flags=re.DOTALL)
content = re.sub(r"import 'package:alive_dream/app/API_Services/diamond_request_service\.dart';\n", "", content) # clean if already imported inline
content = "import 'package:alive_dream/app/API_Services/diamond_request_service.dart';\n" + content

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Patched Refill_coin.dart")
