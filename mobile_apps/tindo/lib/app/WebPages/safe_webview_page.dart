import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Shared WebView page with AppBar back navigation and HTTP(S) URL validation.
class SafeWebViewPage extends StatelessWidget {
  final String title;
  final String url;

  const SafeWebViewPage({
    Key? key,
    required this.title,
    required this.url,
  }) : super(key: key);

  static bool isValidWebUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return false;
    final scheme = uri.scheme.toLowerCase();
    return (scheme == 'http' || scheme == 'https') && uri.host.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = url.trim();
    final hasValidUrl = isValidWebUrl(trimmed);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: hasValidUrl
          ? InAppWebView(
              initialUrlRequest: URLRequest(
                url: WebUri(trimmed),
              ),
            )
          : Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.link_off_rounded, size: 48, color: Colors.grey),
                    const SizedBox(height: 12),
                    Text(
                      "$title link is currently unavailable.",
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, color: Colors.black54),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text("Go Back"),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
