import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import '../controllers/coins_controller.dart';

class AgentPurchaseFlow extends GetView<CoinsController> {
  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<CoinsController>()) {
      Get.put(CoinsController());
    }
    return Scaffold(
      backgroundColor: ThemeColor.grayinsta, // Premium Dark Indigo
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () {
            if (controller.currentStep.value > 0) {
              controller.currentStep.value--;
            } else {
              Get.back();
            }
          },
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
        ),
        title: Obx(() => Text(
          _getTitle(),
          style: const TextStyle(color: Colors.white, fontSize: 18, fontFamily: 'abold'),
        )),
        centerTitle: true,
      ),
      body: Obx(() => Column(
        children: [
          _buildPremiumStepper(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildCurrentStep(),
            ),
          ),
        ],
      )),
    );
  }

  String _getTitle() {
    switch (controller.currentStep.value) {
      case 0: return "Select Stars";
      case 1: return "Choose Verified Seller";
      case 2: return "Order Summary";
      default: return "Offline Purchase";
    }
  }

  Widget _buildPremiumStepper() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 30),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Line
          Container(
            height: 2,
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 20),
            color: Colors.white10,
          ),
          // Filled Line (Progress)
          Row(
            children: [
              const SizedBox(width: 20),
              Expanded(
                flex: controller.currentStep.value == 0 ? 0 : controller.currentStep.value == 1 ? 1 : 2,
                child: Container(height: 2, color: colorSecondary),
              ),
              Expanded(
                flex: controller.currentStep.value == 0 ? 2 : controller.currentStep.value == 1 ? 1 : 0,
                child: Container(),
              ),
              const SizedBox(width: 20),
            ],
          ),
          // Dots
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(3, (index) {
              bool isCompleted = controller.currentStep.value > index;
              bool isActive = controller.currentStep.value == index;
              return Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: isActive || isCompleted ? colorSecondary : const Color(0xFF1E293B),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isActive ? Colors.white : Colors.transparent,
                    width: 2,
                  ),
                  boxShadow: isActive ? [BoxShadow(color: colorSecondary.withOpacity(0.4), blurRadius: 10)] : [],
                ),
                child: Center(
                  child: isCompleted 
                    ? const Icon(Icons.check, color: Colors.white, size: 20)
                    : Text("${index + 1}", style: const TextStyle(color: Colors.white, fontFamily: 'abold')),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (controller.currentStep.value) {
      case 0: return _buildPackageSelection();
      case 1: return _buildAgentSelection();
      case 2: return _buildSummary();
      default: return Container();
    }
  }

  Widget _buildPackageSelection() {
    if (controller.agentPackages.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, color: Colors.white24, size: 60),
            SizedBox(height: 15),
            Text("No seller packages available", style: TextStyle(color: Colors.white38)),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(20),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.85,
        crossAxisSpacing: 18,
        mainAxisSpacing: 18,
      ),
      itemCount: controller.agentPackages.length,
      itemBuilder: (context, index) {
        final plan = controller.agentPackages[index];
        return InkWell(
          onTap: () {
            controller.selectedPackage.value = plan;
            controller.currentStep.value = 1;
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [const Color(0xFF1E293B), const Color(0xFF0F172A)],
              ),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
              boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 5))],
            ),
            child: Stack(
              children: [
                if (plan.tag != null && plan.tag!.isNotEmpty)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(8)),
                      child: Text(plan.tag!, style: const TextStyle(color: Colors.black, fontSize: 10, fontFamily: 'abold')),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.amber.withOpacity(0.1), shape: BoxShape.circle),
                        child: const Icon(Icons.stars_rounded, color: Colors.amber, size: 36),
                      ),
                      const SizedBox(height: 15),
                      Text("${plan.coin}", style: const TextStyle(color: Colors.white, fontSize: 22, fontFamily: 'abold')),
                      const Text("STARS", style: TextStyle(color: Colors.white38, fontSize: 10, letterSpacing: 1.2)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                        decoration: BoxDecoration(color: colorSecondary.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
                        child: Text(
                          "${plan.currencySymbol ?? "₹"}${plan.dollar}",
                          style: TextStyle(color: colorSecondary, fontSize: 16, fontFamily: 'abold'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAgentSelection() {
    if (controller.agents.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_search_outlined, color: Colors.white24, size: 60),
            const SizedBox(height: 15),
            const Text("No verified sellers found", style: TextStyle(color: Colors.white38)),
            const SizedBox(height: 20),
            TextButton(onPressed: () => controller.fetchVerifiedAgents(), child: const Text("Refresh List"))
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: controller.agents.length,
      itemBuilder: (context, index) {
        final agent = controller.agents[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: colorSecondary, width: 2),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: const Color(0xFF0F172A),
                  backgroundImage: agent.image != null ? NetworkImage(agent.image!) : null,
                  child: agent.image == null ? const Icon(Icons.person, color: Colors.white) : null,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            agent.name ?? "Verified Seller", 
                            style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold'),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified_rounded, color: Colors.blueAccent, size: 16),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text("ID: #${agent.uniqueId ?? "---"}", style: const TextStyle(color: Colors.white38, fontSize: 12)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.green.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        "${agent.availableStock ?? 0} Stars in Stock", 
                        style: const TextStyle(color: Colors.greenAccent, fontSize: 10, fontFamily: 'abold'),
                      ),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  controller.selectedAgent.value = agent;
                  controller.currentStep.value = 2;
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorSecondary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                ),
                child: const Text("SELECT", style: TextStyle(fontSize: 10, fontFamily: 'abold')),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummary() {
    final plan = controller.selectedPackage.value;
    final agent = controller.selectedAgent.value;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(25),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(35),
              border: Border.all(color: Colors.white.withOpacity(0.05)),
              boxShadow: [BoxShadow(color: Colors.black38, blurRadius: 20, offset: const Offset(0, 10))],
            ),
            child: Column(
              children: [
                const Icon(Icons.receipt_long_rounded, color: Colors.white24, size: 50),
                const SizedBox(height: 20),
                const Text("ORDER SUMMARY", style: TextStyle(color: Colors.white38, fontSize: 12, letterSpacing: 2)),
                const SizedBox(height: 25),
                _buildSummaryRow("Purchase stars", "${plan?.coin ?? 0} Stars"),
                _buildSummaryRow("Total Price", "${plan?.currencySymbol ?? "₹"}${plan?.dollar ?? 0}"),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Divider(color: Colors.white10),
                ),
                _buildSummaryRow("Agent Name", agent?.name ?? "Selected Agent"),
                _buildSummaryRow("Agent ID", "#${agent?.uniqueId ?? "---"}"),
              ],
            ),
          ),
          const SizedBox(height: 40),
          InkWell(
            onTap: () => _contactAgent(agent?.whatsappLink ?? ""),
            child: Container(
              height: 65,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF25D366), Color(0xFF128C7E)]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 15),
                  const Text("Contact Official Seller", style: TextStyle(color: Colors.white, fontSize: 17, fontFamily: 'abold')),
                ],
              ),
            ),
          ),
          const SizedBox(height: 25),
          const Text(
            "Finalize the payment directly with the official seller on WhatsApp. Your stars will be credited to your wallet instantly upon confirmation of payment.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white24, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 14)),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 16, fontFamily: 'abold')),
        ],
      ),
    );
  }

  void _contactAgent(String link) async {
    if (link.isEmpty) {
      Get.snackbar("Notice", "WhatsApp contact is not set for this seller yet.", 
          backgroundColor: Colors.amber, colorText: Colors.black, snackPosition: SnackPosition.BOTTOM);
      return;
    }
    final Uri url = Uri.parse(link);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        Get.snackbar("Error", "Could not launch WhatsApp. Please check if it is installed.", 
            backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      Get.snackbar("Error", "Invalid link format: $link", backgroundColor: Colors.red, colorText: Colors.white);
    }
  }
}
