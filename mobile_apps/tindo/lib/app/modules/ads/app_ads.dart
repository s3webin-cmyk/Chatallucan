import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:chat_all_u_can/app/data/APP_variables/AppVariable.dart';

/// Banner ad widget — shows at the top or bottom of any screen.
/// Automatically hidden when isAdActive is false.
class AppBannerAd extends StatefulWidget {
  const AppBannerAd({Key? key}) : super(key: key);

  @override
  State<AppBannerAd> createState() => _AppBannerAdState();
}

class _AppBannerAdState extends State<AppBannerAd> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (!isAdActive || admobBannerId.isEmpty) return;
    _bannerAd = BannerAd(
      adUnitId: admobBannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (identical(_bannerAd, ad)) {
            _bannerAd = null;
          }
          debugPrint('Banner ad failed: $error');
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    final ad = _bannerAd;
    _bannerAd = null;
    ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!isAdActive || !_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      width: _bannerAd!.size.width.toDouble(),
      height: _bannerAd!.size.height.toDouble(),
      child: AdWidget(ad: _bannerAd!),
    );
  }
}

/// Interstitial ad manager — call [show] at appropriate moments (e.g., exit stream).
class AppInterstitialAd {
  static InterstitialAd? _interstitialAd;

  static Future<void> load() async {
    if (!isAdActive || admobInterstitialId.isEmpty) return;
    await InterstitialAd.load(
      adUnitId: admobInterstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => _interstitialAd = ad,
        onAdFailedToLoad: (error) => debugPrint('Interstitial failed: $error'),
      ),
    );
  }

  static void show() {
    if (!isAdActive) return;
    _interstitialAd?.show();
    _interstitialAd = null;
    load(); // Preload next ad
  }

  static void dispose() {
    final ad = _interstitialAd;
    _interstitialAd = null;
    ad?.dispose();
  }
}
