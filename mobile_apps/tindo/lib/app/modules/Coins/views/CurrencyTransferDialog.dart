import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/API_Services/auth_headers.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class CurrencyTransferDialog extends StatefulWidget {
  final String targetUserId;
  final String targetUserName;
  final String initialCurrency; // 'coin' or 'diamond'

  const CurrencyTransferDialog({
    Key? key,
    required this.targetUserId,
    required this.targetUserName,
    this.initialCurrency = 'coin',
  }) : super(key: key);

  static Future<void> show({
    required BuildContext context,
    required String targetUserId,
    required String targetUserName,
    String initialCurrency = 'coin',
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CurrencyTransferDialog(
        targetUserId: targetUserId,
        targetUserName: targetUserName,
        initialCurrency: initialCurrency,
      ),
    );
  }

  @override
  State<CurrencyTransferDialog> createState() => _CurrencyTransferDialogState();
}

class _CurrencyTransferDialogState extends State<CurrencyTransferDialog> {
  late String _currencyType; // 'coin' or 'diamond'
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;
  int _amount = 0;

  final List<int> _quickAmounts = [50, 100, 500, 1000, 5000, 10000];

  @override
  void initState() {
    super.initState();
    _currencyType = widget.initialCurrency;
    _amountController.addListener(() {
      int parsed = int.tryParse(_amountController.text.trim()) ?? 0;
      if (parsed != _amount) {
        setState(() {
          _amount = parsed;
        });
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  int get _availableBalance =>
      _currencyType == 'coin' ? userCoins.value : userDiamond.value;

  int get _fee => (_amount * 0.05).ceil();

  int get _netReceive => (_amount - _fee) > 0 ? (_amount - _fee) : 0;

  Future<void> _executeTransfer() async {
    if (_amount <= 0) {
      Fluttertoast.showToast(msg: "Please enter a valid amount");
      return;
    }

    if (_amount > _availableBalance) {
      Fluttertoast.showToast(
          msg: "Insufficient ${_currencyType == 'coin' ? 'Coin' : 'Diamond'} balance");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}user/transferCurrency"),
        headers: AuthHeaders.headers(json: true),
        body: jsonEncode({
          "senderId": userID,
          "receiverId": widget.targetUserId,
          "currency": _currencyType,
          "currencyType": _currencyType,
          "amount": _amount,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["status"] == true) {
        // Update local reactive balance
        if (_currencyType == 'coin') {
          userCoins.value = (data["senderBalance"]?["coin"] ?? data["senderCoin"] ?? (userCoins.value - _amount)).toInt();
          getstorage.write("UserCoin", userCoins.value);
          getstorage.write("UserCoins", userCoins.value);
        } else {
          userDiamond.value = (data["senderBalance"]?["diamond"] ?? data["senderDiamond"] ?? (userDiamond.value - _amount)).toInt();
          getstorage.write("UserDiamond", userDiamond.value);
        }

        Get.back();

        Fluttertoast.showToast(
          msg: "Sent $_amount ${_currencyType == 'coin' ? 'Coins' : 'Diamonds'} to ${widget.targetUserName}! (${data['fee'] ?? data['deduction'] ?? _fee} fee deducted)",
          backgroundColor: Colors.green,
          toastLength: Toast.LENGTH_LONG,
        );
      } else {
        Fluttertoast.showToast(
          msg: data["message"] ?? "Transfer failed",
          backgroundColor: Colors.redAccent,
        );
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Transfer error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isCoin = _currencyType == 'coin';
    Color primaryColor = isCoin ? const Color(0xFFFFB300) : const Color(0xFF00E5FF);

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 15),

            // Title & Close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Send ${_currencyType == 'coin' ? 'Coins' : 'Diamonds'}",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "To: ${widget.targetUserName}",
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white60),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Currency Selector Tabs
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A3E),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _currencyType = 'coin';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isCoin ? const Color(0xFFFFB300).withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isCoin
                              ? Border.all(color: const Color(0xFFFFB300), width: 1.5)
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.monetization_on, color: Color(0xFFFFB300), size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Send Coins",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _currencyType = 'diamond';
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: !isCoin ? const Color(0xFF00E5FF).withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: !isCoin
                              ? Border.all(color: const Color(0xFF00E5FF), width: 1.5)
                              : null,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.diamond, color: Color(0xFF00E5FF), size: 20),
                            SizedBox(width: 8),
                            Text(
                              "Send Diamonds",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Available Balance Display
            Obx(() => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: primaryColor.withOpacity(0.3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(isCoin ? Icons.account_balance_wallet : Icons.diamond_outlined,
                              color: primaryColor, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            "Your Available ${isCoin ? 'Coins' : 'Diamonds'}:",
                            style: const TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                      Text(
                        "${isCoin ? userCoins.value : userDiamond.value}",
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 18),

            // Amount Input Field
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF2A2A3E),
                prefixIcon: Icon(
                  isCoin ? Icons.monetization_on : Icons.diamond,
                  color: primaryColor,
                ),
                suffixIcon: TextButton(
                  onPressed: () {
                    _amountController.text = _availableBalance.toString();
                  },
                  child: Text(
                    "MAX",
                    style: TextStyle(
                      color: primaryColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                hintText: "Enter amount",
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Quick Amount Selector Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickAmounts.map((val) {
                bool isSelected = _amount == val;
                return GestureDetector(
                  onTap: () {
                    _amountController.text = val.toString();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? primaryColor.withOpacity(0.25)
                          : const Color(0xFF2A2A3E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? primaryColor : Colors.white12,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      "+$val",
                      style: TextStyle(
                        color: isSelected ? primaryColor : Colors.white70,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // 5% Fee & Net Received Breakdown Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A3E),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Transfer Amount", style: TextStyle(color: Colors.white60, fontSize: 13)),
                      Text("$_amount ${isCoin ? 'Coins' : 'Diamonds'}",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: const [
                          Text("Platform Fee (5%)", style: TextStyle(color: Colors.orangeAccent, fontSize: 13)),
                          SizedBox(width: 4),
                          Icon(Icons.info_outline, color: Colors.orangeAccent, size: 14),
                        ],
                      ),
                      Text("-$_fee", style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold)),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: Colors.white12, height: 1),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Recipient Receives (95%)",
                          style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 14)),
                      Text("$_netReceive ${isCoin ? 'Coins' : 'Diamonds'}",
                          style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 15)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Send Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _executeTransfer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.black,
                  disabledBackgroundColor: Colors.grey.shade700,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  elevation: 5,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(isCoin ? Icons.monetization_on : Icons.diamond, color: Colors.black, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            "Send $_amount ${isCoin ? 'Coins' : 'Diamonds'}",
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
