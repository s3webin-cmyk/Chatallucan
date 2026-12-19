import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'Request_Verification.dart';

class CreatorsHubView extends StatelessWidget {
  const CreatorsHubView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeColor.blackback,
      appBar: AppBar(
        backgroundColor: ThemeColor.blackback,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Creator's Hub",
          style: TextStyle(color: Colors.white, fontFamily: 'abold', fontSize: 20),
        ),
      ),
      body: Obx(() {
        final views = userTotalViews.value;
        final verified = isVerified.value;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Grow your influence and unlock exclusive creator perks.",
                style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
              ),
              const SizedBox(height: 30),
              _buildTierList(views, verified),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildTierList(int views, bool verified) {
    return Column(
      children: [
        _tierItem(
          title: "Verified",
          subtitle: verified ? "Identity Verification Complete" : "Superadmin approval required",
          benefits: "3",
          icon: Icons.verified_rounded,
          iconColor: const Color(0xFF3B82F6),
          isOccupied: verified,
          isFirst: true,
          onTap: () => Get.to(() => const RequestVerification()),
        ),
        _tierItem(
          title: "White V",
          subtitle: "Level 2 traffic perks, 3 benefits",
          benefits: "3",
          icon: Icons.stars_rounded,
          iconColor: Colors.white,
          isOccupied: views >= 1000,
          milestone: "1,000 Views",
        ),
        _tierItem(
          title: "Grey V",
          subtitle: "Level 3 traffic perks, 5 benefits",
          benefits: "5",
          icon: Icons.stars_rounded,
          iconColor: Colors.grey,
          isOccupied: views >= 10000,
          milestone: "10,000 Views",
        ),
        _tierItem(
          title: "Blue V",
          subtitle: "Level 4 traffic perks, 9 benefits",
          benefits: "9",
          icon: Icons.stars_rounded,
          iconColor: Colors.blue,
          isOccupied: views >= 50000,
          milestone: "50,000 Views",
        ),
        _tierItem(
          title: "Gold V",
          subtitle: "Level 5 traffic perks, 13 benefits",
          benefits: "13",
          icon: Icons.stars_rounded,
          iconColor: Colors.amber,
          isOccupied: views >= 100000,
          milestone: "100,000 Views",
          isLast: true,
        ),
      ],
    );
  }

  Widget _tierItem({
    required String title,
    required String subtitle,
    required String benefits,
    required IconData icon,
    required Color iconColor,
    required bool isOccupied,
    String? milestone,
    bool isFirst = false,
    bool isLast = false,
    VoidCallback? onTap,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline indicator
          Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOccupied ? iconColor.withOpacity(0.2) : Colors.white.withOpacity(0.05),
                  border: Border.all(
                    color: isOccupied ? iconColor : Colors.white.withOpacity(0.1),
                  ),
                ),
                child: Icon(
                  isOccupied ? icon : Icons.lock_outline_rounded,
                  size: 20,
                  color: isOccupied ? iconColor : Colors.white.withOpacity(0.3),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: isOccupied ? iconColor.withOpacity(0.5) : Colors.white.withOpacity(0.1),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 20),
          // Content Card
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.only(bottom: 25),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1A1A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isOccupied ? iconColor.withOpacity(0.3) : Colors.white.withOpacity(0.05),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                title,
                                style: TextStyle(
                                  color: isOccupied ? Colors.white : Colors.white.withOpacity(0.4),
                                  fontFamily: 'abold',
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (!isOccupied)
                                Icon(Icons.lock_rounded, size: 14, color: Colors.white.withOpacity(0.2)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 11,
                            ),
                          ),
                          if (milestone != null && !isOccupied) ...[
                            const SizedBox(height: 8),
                            Text(
                              "Requires $milestone",
                              style: const TextStyle(color: ThemeColor.pink, fontSize: 10, fontFamily: 'abold'),
                            ),
                          ]
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        Text(
                          benefits,
                          style: TextStyle(
                            color: isOccupied ? iconColor : Colors.white.withOpacity(0.2),
                            fontSize: 18,
                            fontFamily: 'abold',
                          ),
                        ),
                        Text(
                          "Benefits",
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.3),
                            fontSize: 10,
                          ),
                        ),
                      ],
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
}
