import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class TermAndConditionweb extends StatefulWidget {
  const TermAndConditionweb({Key? key}) : super(key: key);

  @override
  State<TermAndConditionweb> createState() => _TermAndConditionwebState();
}

class _TermAndConditionwebState extends State<TermAndConditionweb> {
  @override
  Widget build(BuildContext context) {
    final target = SafeWebViewPage.isValidWebUrl(termAndCondition)
        ? termAndCondition
        : privacyPolicyLink;
    return SafeWebViewPage(
      title: "Terms & Conditions",
      url: target,
    );
  }
}
