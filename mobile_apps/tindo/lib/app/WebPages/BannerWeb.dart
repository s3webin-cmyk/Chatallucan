import 'package:flutter/material.dart';
import 'package:chat_all_u_can/app/WebPages/safe_webview_page.dart';

class BannerWeb extends StatefulWidget {
  final String uri;
  const BannerWeb({Key? key, required this.uri}) : super(key: key);

  @override
  State<BannerWeb> createState() => _BannerWebState();
}

class _BannerWebState extends State<BannerWeb> {
  @override
  Widget build(BuildContext context) {
    return SafeWebViewPage(
      title: "Details",
      url: widget.uri,
    );
  }
}
