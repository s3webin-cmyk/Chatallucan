import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class AdminRoomControlsBottomSheet extends StatefulWidget {
  final String liveStreamingId;
  final String mongoID;
  final String currentRoomTitle;
  final String currentSkin;
  final List<dynamic> seats;
  final List<dynamic> viewers;
  final io.Socket? socket;
  final VoidCallback? onRoomClosed;
  final Function(String newTitle)? onTitleUpdated;
  final Function(String newSkin)? onSkinUpdated;

  const AdminRoomControlsBottomSheet({
    Key? key,
    required this.liveStreamingId,
    required this.mongoID,
    required this.currentRoomTitle,
    required this.currentSkin,
    required this.seats,
    required this.viewers,
    this.socket,
    this.onRoomClosed,
    this.onTitleUpdated,
    this.onSkinUpdated,
  }) : super(key: key);

  @override
  State<AdminRoomControlsBottomSheet> createState() => _AdminRoomControlsBottomSheetState();
}

class _AdminRoomControlsBottomSheetState extends State<AdminRoomControlsBottomSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _titleController;
  bool _isUpdatingTitle = false;
  bool _isClosingRoom = false;
  String _selectedSkin = "Nature";

  final List<Map<String, String>> _availableSkins = [
    {"name": "Nature", "image": "Images/skin_nature.jpg"},
    {"name": "Party", "image": "Images/skin_party.jpg"},
    {"name": "Beach", "image": "Images/skin_beach.jpg"},
    {"name": "Jungle", "image": "Images/skin_jungle.jpg"},
    {"name": "DJ", "image": "Images/skin_dj.jpg"},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _titleController = TextEditingController(text: widget.currentRoomTitle);
    _selectedSkin = widget.currentSkin.isNotEmpty ? widget.currentSkin : "Nature";
  }

  @override
  void dispose() {
    _tabController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _updateRoomTitle() async {
    final newTitle = _titleController.text.trim();
    if (newTitle.isEmpty) {
      Fluttertoast.showToast(msg: "Please enter a valid room title");
      return;
    }
    setState(() => _isUpdatingTitle = true);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/adminUpdateRoom"),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "liveStreamingId": widget.liveStreamingId,
          "liveUserMongoId": widget.mongoID,
          "roomTitle": newTitle,
        }),
      );
      if (response.statusCode == 200) {
        getstorage.write("RoomName", newTitle);
        Fluttertoast.showToast(msg: "Room title updated successfully!");
        widget.socket?.emit("adminUpdateRoom", {
          "liveRoom": widget.liveStreamingId,
          "liveStreamingId": widget.liveStreamingId,
          "roomTitle": newTitle,
        });
        widget.onTitleUpdated?.call(newTitle);
      } else {
        Fluttertoast.showToast(msg: "Failed to update title");
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating title: $e");
    } finally {
      if (mounted) setState(() => _isUpdatingTitle = false);
    }
  }

  Future<void> _updateRoomSkin(String skinName) async {
    setState(() => _selectedSkin = skinName);
    try {
      final response = await http.post(
        Uri.parse("${Constant.BASE_URL}liveUser/adminUpdateRoom"),
        headers: {
          "key": Constant.SECRET_KEY,
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "liveStreamingId": widget.liveStreamingId,
          "liveUserMongoId": widget.mongoID,
          "roomSkin": skinName,
        }),
      );
      if (response.statusCode == 200) {
        Fluttertoast.showToast(msg: "Room skin updated to $skinName!");
        widget.socket?.emit("adminUpdateRoom", {
          "liveRoom": widget.liveStreamingId,
          "liveStreamingId": widget.liveStreamingId,
          "roomSkin": skinName,
        });
        widget.onSkinUpdated?.call(skinName);
      }
    } catch (e) {
      Fluttertoast.showToast(msg: "Error updating skin: $e");
    }
  }

  void _modifySeat({required int seatIndex, required String action, dynamic value}) {
    if (action == "mute") {
      widget.socket?.emit("muteSeat", {
        "mongoId": widget.mongoID,
        "liveRoom": widget.liveStreamingId,
        "seatIndex": seatIndex,
        "mute": value as bool,
      });
      Fluttertoast.showToast(msg: (value as bool) ? "Seat $seatIndex muted" : "Seat $seatIndex unmuted");
    } else if (action == "lock") {
      widget.socket?.emit("lockSeat", {
        "liveStreamingId": widget.mongoID,
        "liveRoom": widget.liveStreamingId,
        "seatIndex": seatIndex,
        "lock": value as bool,
      });
      Fluttertoast.showToast(msg: (value as bool) ? "Seat $seatIndex locked" : "Seat $seatIndex unlocked");
    } else if (action == "kick") {
      widget.socket?.emit("removeSeat", {
        "mongoId": widget.mongoID,
        "liveRoom": widget.liveStreamingId,
        "seatIndex": seatIndex,
      });
      Fluttertoast.showToast(msg: "Occupant removed from seat $seatIndex");
    }
    setState(() {});
  }

  void _kickUserFromRoom(String targetUserId, String targetUserName) {
    Get.defaultDialog(
      title: "Kick User",
      middleText: "Are you sure you want to kick $targetUserName from this room?",
      textConfirm: "Kick User",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        Get.back();
        widget.socket?.emit("adminKickUser", {
          "targetRoom": widget.liveStreamingId,
          "kickedUserId": targetUserId,
          "kickedUserName": targetUserName,
        });
        Fluttertoast.showToast(msg: "$targetUserName has been kicked from the room.");
      },
    );
  }

  void _confirmCloseRoom() {
    Get.defaultDialog(
      title: "Close Live Room",
      titleStyle: const TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent),
      middleText: "As an Admin, closing this room will permanently terminate the stream for all listeners and broadcasters.",
      textConfirm: "Yes, Close Room",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () async {
        Get.back();
        setState(() => _isClosingRoom = true);
        try {
          await http.post(
            Uri.parse("${Constant.BASE_URL}liveUser/closeLive"),
            headers: {
              "key": Constant.SECRET_KEY,
              "Content-Type": "application/json",
            },
            body: jsonEncode({
              "liveStreamingId": widget.liveStreamingId,
              "liveUserMongoId": widget.mongoID,
              "isAdminClose": true,
              "callerId": userID,
            }),
          );

          widget.socket?.emit("adminCloseRoom", {
            "liveRoom": widget.liveStreamingId,
            "liveStreamingId": widget.liveStreamingId,
            "isAdminClose": true,
          });

          Fluttertoast.showToast(msg: "Room closed successfully by Admin.");
          Navigator.of(context).pop(); // Close sheet
          widget.onRoomClosed?.call();
        } catch (e) {
          Fluttertoast.showToast(msg: "Failed to close room: $e");
        } finally {
          if (mounted) setState(() => _isClosingRoom = false);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Color(0xFF1E1E2C),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.amber.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.admin_panel_settings, color: Colors.amber, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Admin Room Controls",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      Text(
                        "Governed Session: ${widget.liveStreamingId.substring(0, math.min(10, widget.liveStreamingId.length))}...",
                        style: const TextStyle(fontSize: 12, color: Colors.white54),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          // Tab Bar
          TabBar(
            controller: _tabController,
            indicatorColor: Colors.amber,
            labelColor: Colors.amber,
            unselectedLabelColor: Colors.white54,
            tabs: const [
              Tab(icon: Icon(Icons.edit, size: 18), text: "Details"),
              Tab(icon: Icon(Icons.palette, size: 18), text: "Skins"),
              Tab(icon: Icon(Icons.event_seat, size: 18), text: "Seats"),
              Tab(icon: Icon(Icons.group, size: 18), text: "Users"),
            ],
          ),
          // Tab View
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDetailsTab(),
                _buildSkinsTab(),
                _buildSeatsTab(),
                _buildUsersTab(),
              ],
            ),
          ),
          // Bottom Close Room Button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF161622),
              borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _isClosingRoom ? null : _confirmCloseRoom,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade700,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: _isClosingRoom
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Icon(Icons.power_settings_new, color: Colors.white),
                  label: Text(
                    _isClosingRoom ? "Closing Room..." : "End & Close Live Room",
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailsTab() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView(
        children: [
          const Text("Room Title", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _titleController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                hintText: "Enter room title...",
                hintStyle: TextStyle(color: Colors.white38),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 44,
            child: ElevatedButton.icon(
              onPressed: _isUpdatingTitle ? null : _updateRoomTitle,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber.shade700,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: _isUpdatingTitle
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.check, color: Colors.white),
              label: const Text("Update Title", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              children: const [
                Icon(Icons.info_outline, color: Colors.lightBlueAccent, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "As an Admin, if the host leaves or disconnects, the room stays active until you explicitly tap 'End & Close Live Room'.",
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkinsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _availableSkins.length,
      itemBuilder: (context, index) {
        final skin = _availableSkins[index];
        final isSelected = _selectedSkin.toLowerCase() == skin["name"]!.toLowerCase();
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isSelected ? Colors.amber.withOpacity(0.15) : Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? Colors.amber : Colors.white12, width: isSelected ? 2 : 1),
          ),
          child: ListTile(
            leading: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(skin["image"]!, width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.image, color: Colors.white54)),
            ),
            title: Text(skin["name"]!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Text(isSelected ? "Active Room Theme" : "Tap to switch skin", style: TextStyle(color: isSelected ? Colors.amber : Colors.white54, fontSize: 12)),
            trailing: isSelected
                ? const Icon(Icons.check_circle, color: Colors.amber)
                : TextButton(
                    onPressed: () => _updateRoomSkin(skin["name"]!),
                    child: const Text("Apply", style: TextStyle(color: Colors.amber)),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildSeatsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 10,
      itemBuilder: (context, index) {
        dynamic seatData;
        if (index < widget.seats.length) {
          seatData = widget.seats[index];
        }
        final bool isOccupied = seatData != null && seatData["userId"] != null;
        final String occupantName = isOccupied ? (seatData["name"] ?? "Occupant") : "Empty Seat";
        final bool isMuted = seatData != null && seatData["isMuted"] == true;
        final bool isLocked = seatData != null && seatData["isLocked"] == true;

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: isOccupied ? Colors.purple : Colors.white12,
                child: Text(
                  "$index",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      index == 0 ? "Seat 0 (Host Slot)" : "Seat $index: $occupantName",
                      style: TextStyle(
                        color: isOccupied ? Colors.white : Colors.white54,
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      isLocked ? "Locked" : (isMuted ? "Muted" : (isOccupied ? "Speaking" : "Open")),
                      style: TextStyle(
                        color: isLocked ? Colors.redAccent : (isMuted ? Colors.orangeAccent : Colors.white38),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              // Controls
              IconButton(
                icon: Icon(isMuted ? Icons.mic_off : Icons.mic, color: isMuted ? Colors.redAccent : Colors.greenAccent, size: 20),
                tooltip: isMuted ? "Unmute" : "Mute",
                onPressed: () => _modifySeat(seatIndex: index, action: "mute", value: !isMuted),
              ),
              IconButton(
                icon: Icon(isLocked ? Icons.lock : Icons.lock_open, color: isLocked ? Colors.amber : Colors.white38, size: 20),
                tooltip: isLocked ? "Unlock" : "Lock",
                onPressed: () => _modifySeat(seatIndex: index, action: "lock", value: !isLocked),
              ),
              if (isOccupied && index != 0)
                IconButton(
                  icon: const Icon(Icons.person_remove, color: Colors.redAccent, size: 20),
                  tooltip: "Kick from seat",
                  onPressed: () => _modifySeat(seatIndex: index, action: "kick"),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUsersTab() {
    if (widget.viewers.isEmpty) {
      return const Center(
        child: Text("No viewers in room currently", style: TextStyle(color: Colors.white54)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: widget.viewers.length,
      itemBuilder: (context, index) {
        final viewer = widget.viewers[index];
        final String vUserId = (viewer["userId"] ?? viewer["_id"] ?? "").toString();
        final String vName = (viewer["name"] ?? "User").toString();
        final String vImage = (viewer["image"] ?? viewer["profileImage"] ?? "").toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundImage: vImage.isNotEmpty ? CachedNetworkImageProvider(Constant.resolveImage(vImage)) : null,
                child: vImage.isEmpty ? const Icon(Icons.person, color: Colors.white) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  vName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.gavel, color: Colors.redAccent, size: 20),
                tooltip: "Kick User",
                onPressed: () => _kickUserFromRoom(vUserId, vName),
              ),
            ],
          ),
        );
      },
    );
  }
}
