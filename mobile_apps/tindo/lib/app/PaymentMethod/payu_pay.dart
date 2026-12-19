import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../API_Services/app_url.dart';
import '../data/APP_variables/AppVariable.dart';

/// Result of a PayU payment attempt.
class PayuResult {
  final String status; // success | failed | pending | cancelled | error
  final num? currentCoin;
  final String message;
  PayuResult(this.status, {this.currentCoin, this.message = ''});
  bool get isSuccess => status == 'success';
}

/// PayU payment flow.
/// 1. Server signs the order (the PayU salt never leaves the server).
/// 2. PayU checkout opens in a WebView.
/// 3. Server verifies the payment with PayU and credits the coins.
/// 4. App asks the server for the final state and the new balance.
class PayuService {
  static Map<String, String> get _headers => {
        'key': Constant.SECRET_KEY,
        'Content-Type': 'application/json; charset=UTF-8',
      };

  static Future<PayuResult> pay({String? coinPlanId, double? amount}) async {
    try {
      final body = <String, dynamic>{'userId': userID};
      if (coinPlanId != null && coinPlanId.isNotEmpty) {
        body['coinPlanId'] = coinPlanId;
      } else if (amount != null) {
        body['amount'] = amount;
      }
      final res = await http
          .post(Uri.parse('${Constant.BASE_URL}payu/initiate'), headers: _headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 25));
      final data = jsonDecode(res.body);
      if (data['status'] != true) {
        return PayuResult('error', message: (data['message'] ?? 'Could not start payment').toString());
      }

      final String txnid = data['txnid'];
      final outcome = await Get.to<String>(
        () => PayuCheckoutPage(action: data['action'], params: Map<String, dynamic>.from(data['params'])),
        fullscreenDialog: true,
      );
      if (outcome == 'cancelled' || outcome == null) {
        final r = await _statusOnce(txnid);
        return r.isSuccess ? r : PayuResult('cancelled');
      }
      if (outcome == 'failure' || outcome == 'failed') {
        final r = await _statusOnce(txnid);
        return r.isSuccess ? r : PayuResult('failed', message: r.message.isNotEmpty ? r.message : 'Payment failed');
      }
      return await _status(txnid);
    } catch (e) {
      return PayuResult('error', message: e.toString());
    }
  }

  static Future<PayuResult> _statusOnce(String txnid) async {
    try {
      final res = await http
          .get(Uri.parse('${Constant.BASE_URL}payu/status?txnid=$txnid'), headers: _headers)
          .timeout(const Duration(seconds: 10));
      final d = jsonDecode(res.body);
      if (d['status'] == true) {
        final s = d['paymentStatus']?.toString() ?? 'pending';
        if (s == 'success') return PayuResult('success', currentCoin: d['currentCoin']);
        if (s == 'failed') return PayuResult('failed', message: (d['message'] ?? '').toString());
      }
    } catch (_) {}
    return PayuResult('pending');
  }

  static Future<PayuResult> _status(String txnid) async {
    // Poll briefly: the webhook or callback may still be settling.
    for (var i = 0; i < 6; i++) {
      try {
        final res = await http
            .get(Uri.parse('${Constant.BASE_URL}payu/status?txnid=$txnid'), headers: _headers)
            .timeout(const Duration(seconds: 20));
        final d = jsonDecode(res.body);
        if (d['status'] == true) {
          final s = d['paymentStatus']?.toString() ?? 'pending';
          if (s == 'success') return PayuResult('success', currentCoin: d['currentCoin']);
          if (s == 'failed') return PayuResult('failed', message: (d['message'] ?? '').toString());
        }
      } catch (_) {}
      await Future.delayed(const Duration(seconds: 2));
    }
    return PayuResult('pending', message: 'Payment is being confirmed. Coins will be added shortly.');
  }

  /// Convenience wrapper that shows toasts and returns the new balance on success.
  static Future<num?> payAndToast({String? coinPlanId, double? amount}) async {
    final r = await pay(coinPlanId: coinPlanId, amount: amount);
    switch (r.status) {
      case 'success':
        Fluttertoast.showToast(msg: 'Payment Successful!');
        return r.currentCoin;
      case 'cancelled':
        Fluttertoast.showToast(msg: 'Payment cancelled');
        break;
      case 'pending':
        Fluttertoast.showToast(msg: r.message);
        break;
      default:
        Fluttertoast.showToast(msg: r.message.isEmpty ? 'Payment failed' : r.message);
    }
    return null;
  }
}

/// Opens PayU checkout by POSTing the signed form fields.
class PayuCheckoutPage extends StatefulWidget {
  final String action;
  final Map<String, dynamic> params;
  const PayuCheckoutPage({super.key, required this.action, required this.params});

  @override
  State<PayuCheckoutPage> createState() => _PayuCheckoutPageState();
}

class _PayuCheckoutPageState extends State<PayuCheckoutPage> {
  bool _done = false;
  int _progress = 0;
  InAppWebViewController? _webViewController;

  void _finish(String outcome) {
    if (_done) return;
    _done = true;
    if (!mounted) return;
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(outcome);
    } else {
      Get.back(result: outcome);
    }
  }

  bool _checkCallbackUrl(WebUri? url) {
    if (url == null) return false;
    final s = url.toString();
    if (s.contains('/payu/result')) {
      _finish(url.queryParameters['status'] ?? 'pending');
      return true;
    }
    if (url.scheme == 'chatallucan' && s.contains('payu')) {
      _finish(url.queryParameters['status'] ?? 'cancelled');
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final form = widget.params.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent('${e.value}')}')
        .join('&');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _finish('cancelled');
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B1026),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B1026),
          title: const Text('Secure Payment', style: TextStyle(color: Colors.white, fontSize: 16)),
          iconTheme: const IconThemeData(color: Colors.white),
          leading: IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Return to App',
            onPressed: () => _finish('cancelled'),
          ),
          actions: [
            TextButton(
              onPressed: () => _finish('cancelled'),
              child: const Text(
                'Back to App',
                style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ),
          ],
          bottom: _progress < 100
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(2),
                  child: LinearProgressIndicator(value: _progress / 100, minHeight: 2),
                )
              : null,
        ),
        body: SafeArea(
          child: InAppWebView(
            onWebViewCreated: (controller) => _webViewController = controller,
            initialUrlRequest: URLRequest(
              url: WebUri(widget.action),
              method: 'POST',
              body: Uint8List.fromList(utf8.encode(form)),
              headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            ),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              useShouldOverrideUrlLoading: true,
              javaScriptCanOpenWindowsAutomatically: true,
              supportMultipleWindows: false,
              thirdPartyCookiesEnabled: true,
            ),
            onProgressChanged: (c, p) {
              if (mounted) setState(() => _progress = p);
            },
            shouldOverrideUrlLoading: (controller, action) async {
              final url = action.request.url;
              if (url == null) return NavigationActionPolicy.ALLOW;
              if (_checkCallbackUrl(url)) {
                return NavigationActionPolicy.CANCEL;
              }
              final s = url.toString();
              // UPI apps (PhonePe, GPay, Paytm...) use custom schemes / intents.
              if (url.scheme != 'http' && url.scheme != 'https' && url.scheme != 'about' && url.scheme != 'data') {
                try {
                  await launchUrl(Uri.parse(s), mode: LaunchMode.externalApplication);
                } catch (_) {
                  Fluttertoast.showToast(msg: 'No app found to handle this payment option');
                }
                return NavigationActionPolicy.CANCEL;
              }
              return NavigationActionPolicy.ALLOW;
            },
            onLoadStart: (controller, url) => _checkCallbackUrl(url),
            onLoadStop: (controller, url) async {
              if (_checkCallbackUrl(url)) return;
              // Detect PayU's native failure/cancelled screen if auto-redirect hangs.
              try {
                final text = await _webViewController?.evaluateJavascript(
                    source: "document.body ? document.body.innerText : ''");
                final lower = (text ?? '').toString().toLowerCase();
                if (lower.contains('transaction failed') && lower.contains('redirected')) {
                  Future.delayed(const Duration(seconds: 3), () {
                    if (mounted && !_done) {
                      _finish('failure');
                    }
                  });
                }
              } catch (_) {}
            },
            onUpdateVisitedHistory: (controller, url, _) => _checkCallbackUrl(url),
            onCloseWindow: (controller) => _finish('cancelled'),
          ),
        ),
      ),
    );
  }
}
