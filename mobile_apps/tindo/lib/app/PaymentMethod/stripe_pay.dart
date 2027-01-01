import 'package:chat_all_u_can/app/data/Colors.dart';
import 'dart:convert';
import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:http/http.dart' as http;
import '../API_Models/stripe_pay_model.dart';
import '../API_Models/success_purchase_model.dart';
import '../API_Services/app_url.dart';
import '../API_Services/auth_headers.dart';
import '../API_Services/success_purchas_service.dart';
import '../data/APP_variables/AppVariable.dart';
import '../data/Colors.dart';

class StripeService {
  init() async {
    Stripe.merchantIdentifier = 'merchant.flutter.stripe.test';

    await Stripe.instance.applySettings().catchError((e) {
      Fluttertoast.showToast(
        msg: e.toString(),
        toastLength: Toast.LENGTH_LONG,
        gravity: ToastGravity.BOTTOM,
        timeInSecForIosWeb: 1,
        backgroundColor: Colors.black.withOpacity(0.35),
        textColor: Colors.white,
        fontSize: 16.0,
      );
      throw e.toString();
    });
  }

  static String calculateAmountInCents(String amount) {
    final parsed = double.tryParse(amount.trim());
    if (parsed == null || parsed.isNaN || parsed.isInfinite || parsed <= 0) {
      throw FormatException('Invalid Stripe amount: $amount');
    }
    return (parsed * 100).round().toString();
  }

  static Map<String, dynamic> buildIntentPayload({
    required String coinPlanId,
    required String userId,
    required String currency,
  }) {
    return {
      'coinPlanId': coinPlanId,
      'userId': userId,
      'currency': currency.trim().toUpperCase(),
    };
  }

  static String merchantCountryCodeForCurrency(String currency) {
    switch (currency.trim().toUpperCase()) {
      case 'INR':
        return 'IN';
      case 'EUR':
        return 'DE';
      case 'GBP':
        return 'GB';
      case 'USD':
      default:
        return 'US';
    }
  }

  //StripPayment
  Future<dynamic> stripePay(
      {required bool isCoinPlan,
      String? coin,
      required String amount,
      required String currency,
      required String coinPlanId,
      required bool isTest}) async {
    try {
      calculateAmountInCents(amount);
      final payload = buildIntentPayload(
        coinPlanId: coinPlanId,
        userId: userID,
        currency: currency,
      );

      debugPrint("Start Payment Intent http rwq post method");

      var response = await http.post(
        Uri.parse("${Constant.BASE_URL}coinPlan/createStripeIntent"),
        body: jsonEncode(payload),
        headers: AuthHeaders.headers(json: true),
      );
      debugPrint("End Payment Intent http rwq post method");
      debugPrint(response.body.toString());

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        StripePayModel res = StripePayModel.fromJson(decoded);
        final clientSecret = res.clientSecret ?? decoded['clientSecret']?.toString();
        final paymentIntentId = res.id ?? decoded['paymentIntentId']?.toString() ?? decoded['id']?.toString();
        final countryCode = merchantCountryCodeForCurrency(currency);

        SetupPaymentSheetParameters setupPaymentSheetParameters = SetupPaymentSheetParameters(
          paymentIntentClientSecret: clientSecret,
          appearance: const PaymentSheetAppearance(colors: PaymentSheetAppearanceColors(primary: Colors.pinkAccent)),
          merchantDisplayName: 'Chat All U Can',
          googlePay: PaymentSheetGooglePay(
            merchantCountryCode: countryCode,
            testEnv: isTest,
          ),
          applePay: PaymentSheetApplePay(
            buttonType: PlatformButtonType.buy,
            merchantCountryCode: countryCode,
          ),
          billingDetails: BillingDetails(name: userName),
          allowsDelayedPaymentMethods: true,
        );

        await Stripe.instance.initPaymentSheet(paymentSheetParameters: setupPaymentSheetParameters).then((value) async {
          await Stripe.instance.presentPaymentSheet().then((value) async {
            SuccessPurchaseModel? data = await SuccessPurchasService().successPurchas(
              coinPlanId: coinPlanId,
              paymentGateway: "Stripe Pay",
              paymentIntentId: paymentIntentId,
            );
            if (data?.status == true) {
              final purchasedCoins = data?.history?.coin?.toInt() ?? 0;
              userCoins.value += purchasedCoins;
              Fluttertoast.showToast(
                msg: "Payment Successfully",
                backgroundColor: ThemeColor.pink,
                fontSize: 15,
                textColor: Colors.white,
                timeInSecForIosWeb: 4,
              );
              Get.back();
            }
          }).catchError((e) {
            log("Payment :: $e");
          });
        }).catchError((e) {
          throw 'Something Went Wrong $e';
        });
      }
      return jsonDecode(response.body);
    } catch (e) {
      debugPrint('err charging user: ${e.toString()}');
    }
  }
}
