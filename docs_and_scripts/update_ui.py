import os

star_plans_grid_content = """import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:alive_dream/app/API_Services/diamond_request_service.dart';
import 'package:alive_dream/app/data/Colors.dart';

class StarPlansGrid extends StatefulWidget {
  @override
  _StarPlansGridState createState() => _StarPlansGridState();
}

class _StarPlansGridState extends State<StarPlansGrid> {
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;

  void _submitRequest() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter an amount");
      return;
    }
    final amount = int.tryParse(amountText);
    if (amount == null || amount <= 0) {
      Fluttertoast.showToast(msg: "Please enter a valid amount");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      bool success = await DiamondRequestService().createRequest(amount);
      if (success) {
        Fluttertoast.showToast(msg: "Diamond request submitted successfully!");
        _amountController.clear();
      } else {
        Fluttertoast.showToast(msg: "Failed to submit request.");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error submitting request.");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(height: 40),
          Icon(Icons.diamond_outlined, color: Colors.blue, size: 80),
          SizedBox(height: 20),
          Text(
            "Request Diamonds",
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10),
          Text(
            "Enter the amount of diamonds you want to request from the admins.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 14),
          ),
          SizedBox(height: 40),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              style: TextStyle(color: Colors.white, fontSize: 18),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: "Enter amount (e.g. 1000)",
                hintStyle: TextStyle(color: Colors.white24),
                icon: Icon(Icons.diamond, color: Colors.blue, size: 20),
              ),
            ),
          ),
          SizedBox(height: 30),
          GestureDetector(
            onTap: _isLoading ? null : _submitRequest,
            child: Container(
              height: 55,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Colors.pink, Colors.deepPurple]),
                borderRadius: BorderRadius.circular(15),
              ),
              alignment: Alignment.center,
              child: _isLoading 
                ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text("Submit Request", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
"""

refill_coin_content = """import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:alive_dream/app/API_Services/diamond_request_service.dart';
import 'package:alive_dream/app/data/Colors.dart';
import 'package:alive_dream/app/data/APP_variables/AppVariable.dart';

class RefillCoin extends StatefulWidget {
  const RefillCoin({Key? key}) : super(key: key);

  @override
  State<RefillCoin> createState() => _RefillCoinState();
}

class _RefillCoinState extends State<RefillCoin> {
  final TextEditingController _amountController = TextEditingController();
  bool _isLoading = false;

  void _submitRequest() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter an amount");
      return;
    }
    final amount = int.tryParse(amountText);
    if (amount == null || amount <= 0) {
      Fluttertoast.showToast(msg: "Please enter a valid amount");
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      bool success = await DiamondRequestService().createRequest(amount);
      if (success) {
        Fluttertoast.showToast(msg: "Diamond request submitted successfully!");
        _amountController.clear();
      } else {
        Fluttertoast.showToast(msg: "Failed to submit request.");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error submitting request.");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              height: 50,
              color: ThemeColor.blackback,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  const SizedBox(width: 15),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: ImageIcon(
                      const AssetImage("Images/new_dis/back.png"),
                      size: 25,
                      color: Colors.white,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Icon(Icons.diamond, color: Colors.blue, size: 16),
                      const SizedBox(width: 2.5),
                      Obx(() => Text(
                        "${userCoins.value}",
                        style: TextStyle(fontSize: 16, color: ThemeColor.white, fontFamily: 'abold'),
                      )),
                    ],
                  ),
                  const SizedBox(width: 15),
                ],
              ),
            ),
            Divider(color: ThemeColor.graylight.withOpacity(0.3), height: 0.8, thickness: 0.6),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 20),
                    Icon(Icons.diamond_outlined, color: Colors.blue, size: 80),
                    SizedBox(height: 20),
                    Text(
                      "Request Diamonds",
                      style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 10),
                    Text(
                      "Enter the amount of diamonds you want to request from the admins.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54, fontSize: 14),
                    ),
                    SizedBox(height: 40),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        style: TextStyle(color: Colors.white, fontSize: 18),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: "Enter amount (e.g. 1000)",
                          hintStyle: TextStyle(color: Colors.white24),
                          icon: Icon(Icons.diamond, color: Colors.blue, size: 20),
                        ),
                      ),
                    ),
                    SizedBox(height: 30),
                    GestureDetector(
                      onTap: _isLoading ? null : _submitRequest,
                      child: Container(
                        height: 55,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [Colors.pink, Colors.deepPurple]),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        alignment: Alignment.center,
                        child: _isLoading 
                          ? SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                          : Text("Submit Request", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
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
"""

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/Coins/views/StarPlansGrid.dart', 'w') as f:
    f.write(star_plans_grid_content)

with open('/home/webintez-api-kklive/htdocs/api.kklive.webintez.com/tindo/lib/app/modules/User_Profile/views/Refill_coin.dart', 'w') as f:
    f.write(refill_coin_content)

print("Updated both UI files!")
