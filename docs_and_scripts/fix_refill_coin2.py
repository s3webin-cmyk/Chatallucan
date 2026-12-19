import re

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart"
with open(path, "r", encoding="utf-8") as f:
    content = f.read()

# Replace everything from `Container purchaseSheet` to the end
new_purchase_sheet = """  Container purchaseSheet(String planid, String amount, int coins) {
    return Container(
      height: 250,
      width: Get.width,
      decoration: BoxDecoration(
        color: ThemeColor.blackback,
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
}
"""

content = re.sub(r"  Container purchaseSheet\(String planid, String amount, int coins\) \{.*", new_purchase_sheet, content, flags=re.DOTALL)

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Fixed Refill_coin.dart perfectly this time.")
