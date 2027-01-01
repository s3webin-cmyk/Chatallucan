import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

class ContactSupportWeb extends StatefulWidget {
  const ContactSupportWeb({Key? key}) : super(key: key);

  @override
  State<ContactSupportWeb> createState() => _ContactSupportWebState();
}

class _ContactSupportWebState extends State<ContactSupportWeb> {
  @override
  Widget build(BuildContext context) {
    final target = SafeWebViewPage.isValidWebUrl(contactSupport)
        ? contactSupport
        : privacyPolicyLink;
    return SafeWebViewPage(
      title: "Contact Support",
      url: target,
    );
  }
}
