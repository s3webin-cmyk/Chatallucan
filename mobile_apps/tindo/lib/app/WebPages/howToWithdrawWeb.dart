import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class HowToWithdrawWeb extends StatefulWidget {
  const HowToWithdrawWeb({Key? key}) : super(key: key);

  @override
  State<HowToWithdrawWeb> createState() => _HowToWithdrawWebState();
}

class _HowToWithdrawWebState extends State<HowToWithdrawWeb> {
  @override
  Widget build(BuildContext context) {
    final target = SafeWebViewPage.isValidWebUrl(howToWithdraw)
        ? howToWithdraw
        : privacyPolicyLink;
    return SafeWebViewPage(
      title: "How To Withdraw",
      url: target,
    );
  }
}
