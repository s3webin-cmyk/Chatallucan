import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/API_Services/app_url.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class GiftPkOverlay extends StatefulWidget {
  final String liveStreamingId;
  final bool isHost;
  final Map<String, dynamic>? initialPkState;
  final VoidCallback? onSupportClicked;

  const GiftPkOverlay({
    Key? key,
    required this.liveStreamingId,
    this.isHost = false,
    this.initialPkState,
    this.onSupportClicked,
  }) : super(key: key);

  @override
  State<GiftPkOverlay> createState() => _GiftPkOverlayState();
}

class _GiftPkOverlayState extends State<GiftPkOverlay> with SingleTickerProviderStateMixin {
  bool _isMinimized = false;
  bool _isActive = true;
  int _score1 = 0;
  int _score2 = 0;
  int _remainingSeconds = 60;
  Timer? _countdownTimer;
  final List<Map<String, int>> _pendingSupportQueue = [];

  Map<String, dynamic> _user1 = {
    "name": "Player 1",
    "profileImage": "",
    "userId": "",
  };
  Map<String, dynamic> _user2 = {
    "name": "Player 2",
    "profileImage": "",
    "userId": "",
  };

  Widget _buildSafeAvatar(String? rawUrl, double radius) {
    final url = (rawUrl ?? "").trim();
    if (url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFF2A2648),
        child: Icon(Icons.person, color: Colors.white70, size: radius),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFF2A2648),
      backgroundImage: NetworkImage(Constant.resolveImage(url)),
      onBackgroundImageError: (_, __) {},
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialPkState != null) {
      _applyPkState(widget.initialPkState!);
    }
    _startTimer();
    _listenSocket();
  }

  void _applyPkState(Map<String, dynamic> state) {
    if (mounted) {
      setState(() {
        _isActive = state["isActive"] ?? true;
        if (state["user1"] != null) _user1 = Map<String, dynamic>.from(state["user1"]);
        if (state["user2"] != null) _user2 = Map<String, dynamic>.from(state["user2"]);
        _score1 = state["score1"] ?? 0;
        _score2 = state["score2"] ?? 0;
        _remainingSeconds = state["remainingTime"] ?? (state["duration"] ?? 60);
      });
    }
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _countdownTimer?.cancel();
          _isActive = false;
        }
      });
    });
  }

  dynamic _onPkScoreUpdated;
  dynamic _onPkStarted;
  dynamic _onPkEnded;
  dynamic _onActionDenied;

  void _listenSocket() {
    _onPkScoreUpdated = (data) {
      if (data is Map && mounted) {
        _pendingSupportQueue.clear();
        _applyPkState(Map<String, dynamic>.from(data));
      }
    };
    _onPkStarted = (data) {
      if (data is Map && mounted) {
        _pendingSupportQueue.clear();
        _applyPkState(Map<String, dynamic>.from(data));
        _startTimer();
      }
    };
    _onPkEnded = (data) {
      if (mounted) {
        setState(() {
          _isActive = false;
        });
        String winnerText = "PK Battle Ended in a Tie!";
        if (data is Map && data["winner"] != null) {
          if (data["winner"] == "user1") {
            winnerText = "🎉 ${_user1["name"]} Won the PK Battle!";
          } else if (data["winner"] == "user2") {
            winnerText = "🎉 ${_user2["name"]} Won the PK Battle!";
          }
        }
        Fluttertoast.showToast(
          msg: winnerText,
          backgroundColor: const Color(0xFFFFB300),
          textColor: Colors.black,
        );
      }
    };

    _onActionDenied = (data) {
      if (!mounted) return;
      if (data is Map && data["action"] == "supportPK") {
        setState(() {
          if (_pendingSupportQueue.isNotEmpty) {
            final last = _pendingSupportQueue.removeLast();
            final amount = last["amount"] ?? 10;
            if (last["contender"] == 1) {
              _score1 = (_score1 - amount).clamp(0, 1 << 30);
            } else {
              _score2 = (_score2 - amount).clamp(0, 1 << 30);
            }
          }
        });
        Fluttertoast.showToast(
          msg: data["message"]?.toString() ?? "Support action denied.",
          backgroundColor: Colors.redAccent,
          textColor: Colors.white,
        );
      }
    };

    liveSocket.off("pkScoreUpdated", _onPkScoreUpdated);
    liveSocket.on("pkScoreUpdated", _onPkScoreUpdated);

    liveSocket.off("pkStarted", _onPkStarted);
    liveSocket.on("pkStarted", _onPkStarted);

    liveSocket.off("pkEnded", _onPkEnded);
    liveSocket.on("pkEnded", _onPkEnded);

    liveSocket.off("actionDenied", _onActionDenied);
    liveSocket.on("actionDenied", _onActionDenied);
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    try {
      liveSocket.off("pkScoreUpdated", _onPkScoreUpdated);
      liveSocket.off("pkStarted", _onPkStarted);
      liveSocket.off("pkEnded", _onPkEnded);
      liveSocket.off("actionDenied", _onActionDenied);
    } catch (_) {}
    super.dispose();
  }

  void _sendSupport(int contender) {
    const int amount = 10;
    _pendingSupportQueue.add({"contender": contender, "amount": amount});
    liveSocket.emit("supportPK", {
      "liveStreamingId": widget.liveStreamingId,
      "contender": contender,
      "amount": amount,
    });
    setState(() {
      if (contender == 1) _score1 += amount;
      else _score2 += amount;
    });
    if (widget.onSupportClicked != null) {
      widget.onSupportClicked!();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isActive && _remainingSeconds == 0) {
      return const SizedBox.shrink();
    }

    if (_isMinimized) {
      return _buildMinimizedWidget();
    }

    return _buildFullViewDialog();
  }

  // MINIMIZED FLOATING WIDGET (Image 3)
  Widget _buildMinimizedWidget() {
    int total = _score1 + _score2;
    double progress = total == 0 ? 0.5 : (_score1 / total).clamp(0.05, 0.95);

    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, bottom: 170),
        child: GestureDetector(
        onTap: () {
          setState(() => _isMinimized = false);
        },
        child: Container(
          width: 135,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF151228).withOpacity(0.92),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF393456), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.5),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Mini PK Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFFB300), Color(0xFF1E88E5)],
                  ),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "Gift PK",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // Mini Contender Avatars + VS
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSafeAvatar(_user1["profileImage"]?.toString(), 14),
                  const Text(
                    "VS",
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                  _buildSafeAvatar(_user2["profileImage"]?.toString(), 14),
                ],
              ),
              const SizedBox(height: 6),

              // Mini Score Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  height: 6,
                  width: double.infinity,
                  color: const Color(0xFF1E88E5),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 119 * progress,
                      color: const Color(0xFFFFB300),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),

              // Mini Scores & Timer
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("PK $_score1", style: const TextStyle(color: Color(0xFFFFB300), fontSize: 9, fontWeight: FontWeight.bold)),
                  Text("${_remainingSeconds}s", style: const TextStyle(color: Colors.white70, fontSize: 9)),
                  Text("$_score2 PK", style: const TextStyle(color: Color(0xFF64B5F6), fontSize: 9, fontWeight: FontWeight.bold)),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  // FULL VIEW MODAL / CARD (Image 2)
  Widget _buildFullViewDialog() {
    int total = _score1 + _score2;
    double progress = total == 0 ? 0.5 : (_score1 / total).clamp(0.05, 0.95);

    return Center(
      child: Container(
        width: Get.width * 0.92,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF16152B).withOpacity(0.96),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF4A4468), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.6),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Controls Bar (? and Minimize)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      Fluttertoast.showToast(
                        msg: "Send gifts to boost your favorite contender's PK score!",
                        backgroundColor: const Color(0xFF2C254D),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white24,
                      ),
                      child: const Icon(Icons.help_outline, color: Colors.white70, size: 16),
                    ),
                  ),
                  // Top Split Banner: Gift PK
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFB300), Color(0xFF0072FF)],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "Gift PK",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                  // Minimize button
                  GestureDetector(
                    onTap: () {
                      setState(() => _isMinimized = true);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white24,
                      ),
                      child: const Icon(Icons.fullscreen_exit, color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 6),
            const Text(
              "Calculated by the gifts received",
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 14),

            // Contenders Main Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFF1C1A36),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF332F52)),
              ),
              child: Column(
                children: [
                  // Dual Avatars with Center VS
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Contender 1 (Left)
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFB300), Color(0xFFFF6D00)],
                              ),
                            ),
                            child: _buildSafeAvatar(_user1["profileImage"]?.toString(), 36),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _user1["name"] ?? "Player 1",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),

                      // Center VS with sparks
                      Column(
                        children: const [
                          Text(
                            "VS",
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              color: Color(0xFFFFD54F),
                              shadows: [
                                Shadow(color: Color(0xFFFF6D00), blurRadius: 12),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // Contender 2 (Right)
                      Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFF00E5FF), Color(0xFF2979FF)],
                              ),
                            ),
                            child: _buildSafeAvatar(_user2["profileImage"]?.toString(), 36),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _user2["name"] ?? "Player 2",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Support Action Buttons for Contender 1 & 2
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      GestureDetector(
                        onTap: () => _sendSupport(1),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFB300), Color(0xFFFF6D00)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFFF6D00).withOpacity(0.5),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Text(
                            "Support",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _sendSupport(2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFFD54F), Color(0xFF2979FF)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF2979FF).withOpacity(0.5),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Text(
                            "Support",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Score Bar with Flame Divider
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          height: 14,
                          width: double.infinity,
                          color: const Color(0xFF1E88E5),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: progress,
                            child: Container(
                              color: const Color(0xFFFFB300),
                            ),
                          ),
                        ),
                      ),
                      // Flame icon at transition
                      Align(
                        alignment: Alignment((progress * 2) - 1, 0),
                        child: const Icon(
                          Icons.local_fire_department,
                          color: Color(0xFFFF3D00),
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // PK Scores
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFFFFB300),
                            ),
                            child: const Text("PK", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.black)),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            "$_score1",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            "$_score2",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xFF1E88E5),
                            ),
                            child: const Text("PK", style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: Colors.white)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Countdown Pill Badge at Bottom
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 6),
              decoration: const BoxDecoration(
                color: Color(0xFF2A2846),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                ),
              ),
              child: Text(
                "${_remainingSeconds}s",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
