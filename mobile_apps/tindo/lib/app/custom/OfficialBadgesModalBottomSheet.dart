import 'package:flutter/material.dart';
import 'OfficialBadgeWidget.dart';

class OfficialBadgesModalBottomSheet extends StatefulWidget {
  final Map<String, dynamic>? userProfile;
  final bool isOwner;
  final VoidCallback? onBadgeUpdated;

  const OfficialBadgesModalBottomSheet({
    Key? key,
    this.userProfile,
    this.isOwner = false,
    this.onBadgeUpdated,
  }) : super(key: key);

  static void show(BuildContext context, {Map<String, dynamic>? userProfile, bool isOwner = false, VoidCallback? onBadgeUpdated}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => OfficialBadgesModalBottomSheet(
        userProfile: userProfile,
        isOwner: isOwner,
        onBadgeUpdated: onBadgeUpdated,
      ),
    );
  }

  @override
  State<OfficialBadgesModalBottomSheet> createState() => _OfficialBadgesModalBottomSheetState();
}

class _OfficialBadgesModalBottomSheetState extends State<OfficialBadgesModalBottomSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedTabIndex = 0;

  final List<Map<String, dynamic>> _activityBadges = [
    {
      "id": "superstar_host",
      "title": "Superstar Host",
      "badgeWidget": const OfficialBadgePill(
        badgeType: "superstar_host",
        title: "Superstar Host",
      ),
    },
    {
      "id": "trainee_host",
      "title": "Trainee Host",
      "badgeWidget": const OfficialBadgePill(
        badgeType: "trainee_host",
        title: "Trainee Host",
      ),
    },
    {
      "id": "diamond_agency",
      "title": "Official Diamond Agency",
      "badgeWidget": const OfficialBadgePill(
        badgeType: "diamond_agency",
        title: "Official Diamond Agency",
      ),
    },
  ];

  final List<Map<String, dynamic>> _pioneerBadges = [
    {
      "id": "official",
      "title": "Official",
      "badgeWidget": const OfficialBadgePill(
        badgeType: "official",
        title: "Official",
      ),
    },
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        setState(() {
          _selectedTabIndex = _tabController.index;
        });
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.62,
      decoration: const BoxDecoration(
        color: Color(0xFFF4F3FB),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Top pill handle
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4.5,
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          const SizedBox(height: 14),

          // Tabs: Activity & Pioneer (Images 2, 3, 4)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _tabController.animateTo(0);
                      setState(() => _selectedTabIndex = 0);
                    },
                    child: Column(
                      children: [
                        Text(
                          "Activity",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _selectedTabIndex == 0 ? Colors.black87 : Colors.black45,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 3,
                          width: 32,
                          decoration: BoxDecoration(
                            color: _selectedTabIndex == 0 ? const Color(0xFF673AB7) : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      _tabController.animateTo(1);
                      setState(() => _selectedTabIndex = 1);
                    },
                    child: Column(
                      children: [
                        Text(
                          "Pioneer",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _selectedTabIndex == 1 ? Colors.black87 : Colors.black45,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: 3,
                          width: 32,
                          decoration: BoxDecoration(
                            color: _selectedTabIndex == 1 ? const Color(0xFF673AB7) : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Activity Tab View (Images 3 & 4)
                _buildBadgesList(_activityBadges),

                // 2. Pioneer Tab View (Image 2)
                _buildBadgesList(_pioneerBadges),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgesList(List<Map<String, dynamic>> badges) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: badges.length,
      itemBuilder: (context, index) {
        final b = badges[index];

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF9F9FB),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // Badge Pill Graphic (Left side)
              b["badgeWidget"] as Widget,

              const SizedBox(width: 20),

              // Title Text (Right side - Matching Image 4)
              Expanded(
                child: Text(
                  b["title"] as String,
                  style: const TextStyle(
                    color: Color(0xFF424242),
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
