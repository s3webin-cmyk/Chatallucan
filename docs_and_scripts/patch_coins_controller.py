import re
import os

path = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/Coins/controllers/coins_controller.dart"

with open(path, "r", encoding="utf-8") as f:
    content = f.read()

# Remove stripe and razorpay imports
content = re.sub(r"import 'package:flutter_stripe/flutter_stripe\.dart';\n", "", content)
content = re.sub(r"import 'package:razorpay_flutter/razorpay_flutter\.dart';\n", "", content)
content = re.sub(r"import 'package:alive_dream/app/PaymentMethod/stripe_pay\.dart';\n", "", content)

# Remove the purchase modal from coins_controller entirely if it exists
# We will just replace the `purchaseSheet` or `showModalBottomSheet` for payment options.
# Let's just remove the flutter_stripe code inside it.
content = re.sub(r"// Stripe Option.*?\}\),", "", content, flags=re.DOTALL)
content = re.sub(r"// Razorpay Option.*?\}\),", "", content, flags=re.DOTALL)

with open(path, "w", encoding="utf-8") as f:
    f.write(content)

print("Patched coins_controller.dart")
