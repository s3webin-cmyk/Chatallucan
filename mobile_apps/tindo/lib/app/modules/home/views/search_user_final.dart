import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:fluttertoast/fluttertoast.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/modules/User_Profile/views/second_user_profile.dart';

class SearchUserFinal extends StatefulWidget {
  const SearchUserFinal({Key? key}) : super(key: key);

  @override
  State<SearchUserFinal> createState() => _SearchUserFinalState();
}

class _SearchUserFinalState extends State<SearchUserFinal> {
  final TextEditingController searchController = TextEditingController();
  Timer? _debounce;
  bool _isLoading = false;
  List<Map<String, dynamic>> searchResults = [];

  @override
  void initState() {
    super.initState();
    _performSearch("");
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _performSearch(query);
    });
  }

  Future<void> _performSearch(String rawQuery) async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final q = rawQuery.trim();
      final uri = Uri.parse(
        "${Constant.BASE_URL}user/globalSearch?query=${Uri.encodeQueryComponent(q)}",
      );
      final res = await http.get(uri, headers: {"key": Constant.SECRET_KEY});
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data["status"] == true && data["user"] is List) {
          final List<dynamic> list = data["user"];
          setState(() {
            searchResults = list
                .where((u) => u is Map && u["_id"] != null && u["_id"].toString() != userID)
                .map((u) => Map<String, dynamic>.from(u))
                .toList();
          });
        } else {
          setState(() => searchResults = []);
        }
      }
    } catch (e) {
      debugPrint("SearchUserFinal error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF151521),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          "Search Users",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 15),
                  const Icon(Icons.search, color: Colors.white54),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: searchController,
                      style: const TextStyle(color: Colors.white),
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: (val) {
                        _debounce?.cancel();
                        _performSearch(val);
                      },
                      decoration: const InputDecoration(
                        hintText: "Search by numeric ID or nickname",
                        hintStyle: TextStyle(color: Colors.white38),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (searchController.text.isNotEmpty)
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white54, size: 20),
                      onPressed: () {
                        searchController.clear();
                        _debounce?.cancel();
                        _performSearch("");
                      },
                    )
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF821CED)))
                : searchResults.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, color: Colors.white24, size: 60),
                            SizedBox(height: 10),
                            Text("No matching users found", style: TextStyle(color: Colors.white54)),
                            SizedBox(height: 4),
                            Text(
                              "Try searching by numeric User ID or name",
                              style: TextStyle(color: Colors.white30, fontSize: 12),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final user = searchResults[index];
                          final String uid = (user["_id"] ?? "").toString();
                          final String name = (user["name"] ?? user["username"] ?? "User").toString();
                          final String numericId = formatNumericId(
                            uid,
                            preferredNumeric: user["uniqueId"]?.toString(),
                          );
                          final String imgUrl = Constant.resolveImage(user["profileImage"]?.toString());
                          final int level = int.tryParse((user["level"] ?? 1).toString()) ?? 1;

                          return ListTile(
                            onTap: () {
                              if (uid.isNotEmpty) {
                                Get.to(() => SecondUserProfileView(userID: uid));
                              }
                            },
                            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                            leading: CircleAvatar(
                              radius: 25,
                              backgroundColor: Colors.grey.shade900,
                              child: imgUrl.isEmpty
                                  ? const Icon(Icons.person, color: Colors.white54)
                                  : ClipOval(
                                      child: CachedNetworkImage(
                                        imageUrl: imgUrl,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, __, ___) =>
                                            const Icon(Icons.person, color: Colors.white54),
                                      ),
                                    ),
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blueAccent.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    "Lv.$level",
                                    style: const TextStyle(
                                      color: Colors.blueAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: numericId));
                                Fluttertoast.showToast(msg: "ID $numericId copied!");
                              },
                              child: Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      "ID: $numericId",
                                      style: const TextStyle(color: Colors.amberAccent, fontSize: 12),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.copy, color: Colors.white38, size: 12),
                                  ],
                                ),
                              ),
                            ),
                            trailing: GestureDetector(
                              onTap: () {
                                if (uid.isNotEmpty) {
                                  Get.to(() => SecondUserProfileView(userID: uid));
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(colors: [Color(0xFF821CED), Color(0xFF5621AD)]),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  "Profile",
                                  style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
