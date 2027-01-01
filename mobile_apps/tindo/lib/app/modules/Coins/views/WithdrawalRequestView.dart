import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../controllers/coins_controller.dart';

class WithdrawalRequestView extends StatefulWidget {
  const WithdrawalRequestView({super.key});

  @override
  State<WithdrawalRequestView> createState() => _WithdrawalRequestViewState();
}

class _WithdrawalRequestViewState extends State<WithdrawalRequestView> {
  CoinsController get controller =>
      Get.isRegistered<CoinsController>() ? Get.find<CoinsController>() : Get.put(CoinsController());

  final TextEditingController amountController = TextEditingController();
  final TextEditingController bankNameController = TextEditingController();
  final TextEditingController accountNumberController = TextEditingController();
  final TextEditingController ifscController = TextEditingController();

  @override
  void dispose() {
    amountController.dispose();
    bankNameController.dispose();
    accountNumberController.dispose();
    ifscController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF02021A),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back_ios, color: Colors.white, size: 20),
        ),
        title: Text("Withdraw Diamonds", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildBalanceHeader(),
            SizedBox(height: 30),
            _buildTextField(
              label: "Withdrawal Amount",
              hint: "Enter AD Diamonds",
              controller: amountController,
              icon: Icons.diamond,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 20),
            _buildTextField(
              label: "Bank Name / Beneficiary",
              hint: "Enter Account Holder Name",
              controller: bankNameController,
              icon: Icons.person_outline,
            ),
            SizedBox(height: 20),
            _buildTextField(
              label: "Account Number",
              hint: "Enter Bank Account Number",
              controller: accountNumberController,
              icon: Icons.account_balance_outlined,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 20),
            _buildTextField(
              label: "IFSC Code",
              hint: "Enter Bank IFSC Code",
              controller: ifscController,
              icon: Icons.code,
              textCapitalization: TextCapitalization.characters,
            ),
            SizedBox(height: 40),
            Obx(() => InkWell(
              onTap: controller.isLoading.value ? null : _submitRequest,
              child: Container(
                height: 55,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.green.shade600, Colors.green.shade900]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: Offset(0, 5))
                  ],
                ),
                child: Center(
                  child: controller.isLoading.value 
                    ? CircularProgressIndicator(color: Colors.white)
                    : Text("Submit Request", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
            )),
            SizedBox(height: 20),
            Center(
              child: Text(
                "Processing time: 24-48 Business Hours",
                style: TextStyle(color: Colors.white24, fontSize: 11, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceHeader() {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(Icons.diamond, color: Colors.blueAccent, size: 28),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Available Diamonds", style: TextStyle(color: Colors.white38, fontSize: 12, fontWeight: FontWeight.bold)),
                  Obx(() => Text("${controller.diamonds.value}", style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900))),
                ],
              ),
            ],
          ),
          Icon(Icons.check_circle_outline, color: Colors.greenAccent.withOpacity(0.5), size: 24),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 4, bottom: 8),
          child: Text(label, style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.bold)),
        ),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          style: TextStyle(color: Colors.white, fontSize: 16),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white.withOpacity(0.05),
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white24, fontSize: 14),
            prefixIcon: Icon(icon, color: Colors.white38, size: 20),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.white.withOpacity(0.1))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide(color: Colors.greenAccent)),
          ),
        ),
      ],
    );
  }

  void _submitRequest() {
    if (amountController.text.isEmpty || bankNameController.text.isEmpty || accountNumberController.text.isEmpty || ifscController.text.isEmpty) {
      Fluttertoast.showToast(msg: "Please fill all fields");
      return;
    }

    int amount = int.tryParse(amountController.text) ?? 0;
    if (amount <= 0) {
      Fluttertoast.showToast(msg: "Enter valid amount");
      return;
    }

    if (amount > controller.diamonds.value) {
      Fluttertoast.showToast(msg: "Insufficient diamonds");
      return;
    }

    String details = "Bank Name: ${bankNameController.text}\nAccount: ${accountNumberController.text}\nIFSC: ${ifscController.text}";
    controller.submitWithdrawalRequest(amount, details);
  }
}
