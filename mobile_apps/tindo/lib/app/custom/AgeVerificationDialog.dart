import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';
import 'package:chat_all_u_can/app/data/Colors.dart';

class AgeVerificationDialog {
  static bool _isDialogOpen = false;

  static bool get isVerified => parseSafeBool(getstorage.read("isAgeVerified18"));

  /// Shows a non-dismissible 18+ age verification pop-up before allowing access
  /// to social, chat, or live-streaming content. Returns true once confirmed.
  static Future<bool> ensureVerified({bool forceShow = false}) async {
    if (isVerified && !forceShow) return true;
    if (_isDialogOpen) return isVerified;

    _isDialogOpen = true;
    bool confirmedCheckbox = false;

    final bool? accepted = await Get.dialog<bool>(
      WillPopScope(
        onWillPop: () async => false,
        child: StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1E1A36), Color(0xFF121024)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: ThemeColor.pink.withOpacity(0.55),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.65),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF2D55), Color(0xFF821CED)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: ThemeColor.pink.withOpacity(0.45),
                            blurRadius: 14,
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text(
                          "18+",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "18+ Age Verification Required",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Chat All U Can contains live audio & video rooms, real-time social chat, user-generated streams, and virtual gifting intended strictly for users aged 18 years or older.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => confirmedCheckbox = !confirmedCheckbox),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: confirmedCheckbox
                                ? Colors.greenAccent.withOpacity(0.7)
                                : Colors.white24,
                          ),
                        ),
                        child: Row(
                          children: [
                            Checkbox(
                              value: confirmedCheckbox,
                              activeColor: ThemeColor.pink,
                              checkColor: Colors.white,
                              side: const BorderSide(color: Colors.white60, width: 1.5),
                              onChanged: (val) => setState(() => confirmedCheckbox = val ?? false),
                            ),
                            const Expanded(
                              child: Text(
                                "I confirm that I am at least 18 years old and agree to follow community safety guidelines.",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Fluttertoast.showToast(
                                msg: "Access restricted: You must be 18+ to use Chat All U Can.",
                                backgroundColor: Colors.redAccent,
                                textColor: Colors.white,
                                toastLength: Toast.LENGTH_LONG,
                              );
                              SystemNavigator.pop();
                            },
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white24),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              "Under 18 • Exit",
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: () {
                              if (!confirmedCheckbox) {
                                Fluttertoast.showToast(
                                  msg: "Please check the box confirming you are 18+.",
                                  backgroundColor: Colors.orange,
                                  textColor: Colors.white,
                                );
                                return;
                              }
                              getstorage.write("isAgeVerified18", true);
                              getstorage.write("ageVerifiedAt", DateTime.now().toIso8601String());
                              Get.back(result: true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: confirmedCheckbox
                                  ? ThemeColor.pink
                                  : ThemeColor.pink.withOpacity(0.45),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              "I am 18+ • Enter",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.82),
    );

    _isDialogOpen = false;
    return accepted == true || isVerified;
  }
}
