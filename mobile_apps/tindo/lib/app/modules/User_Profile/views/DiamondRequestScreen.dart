import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'AdminDashboardScreen.dart';

class DiamondRequestScreen extends StatefulWidget {
  final String initialType;
  const DiamondRequestScreen({Key? key, this.initialType = "diamond"}) : super(key: key);

  @override
  State<DiamondRequestScreen> createState() => _DiamondRequestScreenState();
}

class _DiamondRequestScreenState extends State<DiamondRequestScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _customAmountController = TextEditingController();
  final TextEditingController _reasonController = TextEditingController();

  String _currencyType = "diamond"; // "diamond" or "coin"
  int _selectedAmount = 1000;
  bool _isSubmitting = false;
  bool _isLoadingHistory = false;
  List<dynamic> _myRequests = [];

  final List<int> _diamondPresets = [500, 1000, 2500, 5000, 10000, 25000];
  final List<int> _coinPresets = [1000, 5000, 10000, 25000, 50000, 100000];

  @override
  void initState() {
    super.initState();
    _currencyType = widget.initialType.toLowerCase().contains("coin") ? "coin" : "diamond";
    _selectedAmount = _currencyType == "coin" ? _coinPresets[0] : _diamondPresets[1];
    _tabController = TabController(length: 2, vsync: this);
    _fetchMyRequests();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _customAmountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _fetchMyRequests() async {
    setState(() => _isLoadingHistory = true);
    try {
      final response = await http.get(
        Uri.parse("${Constant.BASE_URL}diamondRequest/userRequests?userId=$userID"),
        headers: {"key": Constant.SECRET_KEY},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          setState(() {
            _myRequests = data["requests"] ?? [];
          });
        }
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _isLoadingHistory = false);
    }
  }

  Future<void> _submitRequest() async {
    int amount = _selectedAmount;
    if (_customAmountController.text.trim().isNotEmpty) {
      final parsed = int.tryParse(_customAmountController.text.trim());
      if (parsed != null && parsed > 0) {
        amount = parsed;
      }
    }

    if (amount <= 0) {
      Fluttertoast.showToast(msg: "Please select or enter a valid amount");
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}${Constant.createDiamondRequest}"),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "userId": userID,
          "userName": userName,
          "type": _currencyType,
          "currency": _currencyType,
          "amount": amount,
          "diamond": _currencyType == "diamond" ? amount : 0,
          "coin": _currencyType == "coin" ? amount : 0,
          "requestedAmount": amount,
          "reason": _reasonController.text.trim().isNotEmpty
              ? _reasonController.text.trim()
              : "${_currencyType == "coin" ? "Coins" : "Diamonds"} balance request",
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["status"] == true) {
          Fluttertoast.showToast(
            msg: "${_currencyType == "coin" ? "Coin" : "Diamond"} request submitted! Waiting for Admin approval.",
            timeInSecForIosWeb: 4,
            backgroundColor: Colors.green,
          );
          _reasonController.clear();
          _customAmountController.clear();
          _fetchMyRequests();
          _tabController.animateTo(1); // Switch to history tab
        } else {
          Fluttertoast.showToast(msg: data["message"] ?? "Failed to submit request");
        }
      } else {
        Fluttertoast.showToast(msg: "Server error. Please try again.");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Network error submitting request");
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF100B1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B142B),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Text(
          _currencyType == "coin" ? "Request Coins" : "Request Diamonds",
          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (isAppAdmin.value)
            IconButton(
              tooltip: "Admin Approvals",
              icon: const Icon(Icons.admin_panel_settings_outlined, color: Colors.amberAccent, size: 22),
              onPressed: () => Get.to(() => const AdminDashboardScreen()),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amberAccent,
          indicatorWeight: 3,
          labelColor: Colors.amberAccent,
          unselectedLabelColor: Colors.white54,
          tabs: const [
            Tab(text: "New Request"),
            Tab(text: "Request History"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildRequestForm(),
          _buildHistoryList(),
        ],
      ),
    );
  }

  Widget _buildRequestForm() {
    final bool isDiamond = _currencyType == "diamond";
    final presets = isDiamond ? _diamondPresets : _coinPresets;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Currency selector toggle
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _currencyType = "diamond";
                      _selectedAmount = _diamondPresets[1];
                      _customAmountController.clear();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: isDiamond
                          ? const LinearGradient(colors: [Color(0xFF00C6FF), Color(0xFF0072FF)])
                          : null,
                      color: !isDiamond ? const Color(0xFF1E1630) : null,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDiamond ? Colors.cyanAccent : Colors.white24,
                        width: isDiamond ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.diamond, color: Colors.cyanAccent, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          "Diamonds",
                          style: TextStyle(
                            color: isDiamond ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _currencyType = "coin";
                      _selectedAmount = _coinPresets[0];
                      _customAmountController.clear();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: !isDiamond
                          ? const LinearGradient(colors: [Color(0xFFFF8008), Color(0xFFFFC837)])
                          : null,
                      color: isDiamond ? const Color(0xFF1E1630) : null,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: !isDiamond ? Colors.amberAccent : Colors.white24,
                        width: !isDiamond ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.monetization_on, color: Colors.amberAccent, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          "Coins",
                          style: TextStyle(
                            color: !isDiamond ? Colors.white : Colors.white70,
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
          const SizedBox(height: 16),

          // Balance Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDiamond
                    ? [const Color(0xFF7B1FA2), const Color(0xFF311B92)]
                    : [const Color(0xFFE65100), const Color(0xFFBF360C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDiamond ? Colors.cyanAccent.withOpacity(0.6) : Colors.amber.withOpacity(0.6),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: isDiamond
                      ? const Color(0xFF7B1FA2).withOpacity(0.3)
                      : const Color(0xFFE65100).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.15),
                    border: Border.all(
                      color: isDiamond ? Colors.cyanAccent : Colors.amberAccent,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    isDiamond ? Icons.diamond_rounded : Icons.monetization_on_rounded,
                    color: isDiamond ? Colors.cyanAccent : Colors.amberAccent,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDiamond ? "Current Diamond Balance" : "Current Coin Balance",
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Obx(
                      () => Text(
                        isDiamond ? "${userDiamond.value} 💎" : "${userCoins.value} 🪙",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            "Select ${isDiamond ? "Diamond" : "Coin"} Amount",
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            "Admins will review and credit the exact approved amount to your account.",
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 14),

          // Preset amount grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 1.8,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: presets.length,
            itemBuilder: (context, index) {
              final amount = presets[index];
              final isSelected = _selectedAmount == amount && _customAmountController.text.isEmpty;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedAmount = amount;
                    _customAmountController.clear();
                  });
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (isDiamond ? const Color(0xFF7B1FA2) : const Color(0xFFD84315))
                        : const Color(0xFF1E1630),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected
                          ? (isDiamond ? Colors.cyanAccent : Colors.amberAccent)
                          : Colors.white24,
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: (isDiamond ? Colors.cyanAccent : Colors.amberAccent).withOpacity(0.3),
                              blurRadius: 8,
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDiamond ? Icons.diamond : Icons.monetization_on,
                          color: isDiamond ? Colors.cyanAccent : Colors.amberAccent,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "$amount",
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.white70,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Custom amount field
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1B142B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: TextField(
              controller: _customAmountController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: "Or enter custom ${isDiamond ? "diamond" : "coin"} amount...",
                hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
                prefixIcon: Icon(
                  isDiamond ? Icons.diamond_outlined : Icons.monetization_on_outlined,
                  color: isDiamond ? Colors.cyanAccent : Colors.amberAccent,
                  size: 20,
                ),
              ),
              onChanged: (val) {
                if (val.isNotEmpty) {
                  setState(() {});
                }
              },
            ),
          ),
          const SizedBox(height: 16),

          // Reason field
          const Text(
            "Purpose / Note for Admin (Optional)",
            style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1B142B),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white24),
            ),
            child: TextField(
              controller: _reasonController,
              maxLines: 2,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                border: InputBorder.none,
                hintText: "E.g. Room hosting, PK battle support, Party gifts...",
                hintStyle: TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Submit Button
          GestureDetector(
            onTap: _isSubmitting ? null : _submitRequest,
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isDiamond
                      ? [const Color(0xFF00C6FF), const Color(0xFF0072FF)]
                      : [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
                ),
                borderRadius: BorderRadius.circular(26),
                boxShadow: [
                  BoxShadow(
                    color: (isDiamond ? Colors.cyan : Colors.amber).withOpacity(0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Center(
                child: _isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            "Submit ${_currencyType == "coin" ? "Coin" : "Diamond"} Request",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryList() {
    if (_isLoadingHistory) {
      return const Center(child: CircularProgressIndicator(color: Colors.amberAccent));
    }

    if (_myRequests.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history_toggle_off, color: Colors.white30, size: 54),
            SizedBox(height: 12),
            Text(
              "No requests yet",
              style: TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMyRequests,
      color: Colors.amberAccent,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _myRequests.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final req = _myRequests[index];
          final int status = req["status"] ?? 0;
          final String reqType = (req["type"] ?? (req["coin"] != null && req["coin"] > 0 ? "coin" : "diamond")).toString().toLowerCase();
          final bool isCoinReq = reqType == "coin";
          final int amount = req["amount"] ?? (isCoinReq ? req["coin"] : req["diamond"]) ?? req["diamond"] ?? req["coin"] ?? 0;
          final String reason = req["reason"] ?? "Balance request";
          final String date = req["date"] ?? "";
          final String adminNote = req["adminNote"] ?? "";

          Color statusColor = Colors.amberAccent;
          String statusText = "Pending Approval";
          IconData statusIcon = Icons.hourglass_top_rounded;

          if (status == 1) {
            statusColor = const Color(0xFF00E676);
            statusText = "Approved & Added";
            statusIcon = Icons.check_circle_rounded;
          } else if (status == 2) {
            statusColor = Colors.redAccent;
            statusText = "Declined";
            statusIcon = Icons.cancel_rounded;
          }

          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1B142B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: statusColor.withOpacity(0.3), width: 1.2),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(statusIcon, color: statusColor, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isCoinReq ? Icons.monetization_on : Icons.diamond,
                                color: isCoinReq ? Colors.amberAccent : Colors.cyanAccent,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "$amount ${isCoinReq ? "Coins" : "Diamonds"}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: statusColor.withOpacity(0.4)),
                            ),
                            child: Text(
                              statusText,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        reason,
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      if (adminNote.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          "Admin: $adminNote",
                          style: TextStyle(color: statusColor.withOpacity(0.8), fontSize: 11, fontStyle: FontStyle.italic),
                        ),
                      ],
                      if (date.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          date,
                          style: const TextStyle(color: Colors.white38, fontSize: 10),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
