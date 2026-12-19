import re

# 1. Fix AdminDashboardView
path1 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/AdminDashboard/views/admin_dashboard_view.dart"
with open(path1, "r", encoding="utf-8") as f:
    content = f.read()

content = content.replace("ThemeColor.black", "ThemeColor.blackpure")

with open(path1, "w", encoding="utf-8") as f:
    f.write(content)


# 2. Fix coins_controller.dart
path2 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/Coins/controllers/coins_controller.dart"
with open(path2, "r", encoding="utf-8") as f:
    content = f.read()

# Comment out RazorPay
content = re.sub(r"razorpay = Razorpay\(\);", "// razorpay = Razorpay();", content)
content = re.sub(r"razorpay\.on\(Razorpay\..*?\);", "// razorpay.on();", content)
content = re.sub(r"void _handleRazorSuccess\(PaymentSuccessResponse response\)", "void _handleRazorSuccess(dynamic response)", content)
content = re.sub(r"void _handleRazorError\(PaymentFailureResponse response\)", "void _handleRazorError(dynamic response)", content)
content = re.sub(r"await StripeService\(\)\.init\(\);", "// StripeService().init();", content)
content = re.sub(r"await StripeService\(\)\.stripePay\(.*?\);", "// StripeService().stripePay();", content, flags=re.DOTALL)

with open(path2, "w", encoding="utf-8") as f:
    f.write(content)


# 3. Fix Refill_coin.dart
path3 = "/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart"
with open(path3, "r", encoding="utf-8") as f:
    content = f.read()

# Restore coinsController if it got mangled. Let's just find `class _RefillCoinState extends State<RefillCoin> {` and replace everything until `@override\n  Widget build(BuildContext context)` with just the declaration.
clean_state = """class _RefillCoinState extends State<RefillCoin> {
  CoinsController coinsController = Get.put(CoinsController());
  int selectedCoins = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {"""

content = re.sub(r"class _RefillCoinState extends State<RefillCoin> \{.*?@override\s+Widget build\(BuildContext context\) \{", clean_state, content, flags=re.DOTALL)

with open(path3, "w", encoding="utf-8") as f:
    f.write(content)

print("All fixes applied!")
