import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class PrivacyPolicyWeb extends StatefulWidget {
  const PrivacyPolicyWeb({Key? key}) : super(key: key);

  @override
  State<PrivacyPolicyWeb> createState() => _PrivacyPolicyWebState();
}

class _PrivacyPolicyWebState extends State<PrivacyPolicyWeb> {
  @override
  Widget build(BuildContext context) {
    return SafeWebViewPage(
      title: "Privacy Policy",
      url: privacyPolicyLink,
    );
  }
}
