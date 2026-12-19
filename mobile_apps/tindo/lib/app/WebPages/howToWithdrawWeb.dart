import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class HowToWithdrawWeb extends StatefulWidget {
  const HowToWithdrawWeb({Key? key}) : super(key: key);

  @override
  State<HowToWithdrawWeb> createState() => _HowToWithdrawWebState();
}

class _HowToWithdrawWebState extends State<HowToWithdrawWeb> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: InAppWebView(
          initialUrlRequest: URLRequest(
            url: WebUri(privacyPolicyLink),
          ),
        ),
      ),
    );
  }
}
