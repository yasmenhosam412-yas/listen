import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'monetization_config.dart';

class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  InterstitialAd? _interstitial;
  int _podcastOpensThisSession = 0;
  bool _loadingInterstitial = false;
  Future<void>? _initFuture;

  Future<void> init() {
    _initFuture ??= _doInit();
    return _initFuture!;
  }

  Future<void> _doInit() async {
    if (!MonetizationConfig.adsSupported) return;
    try {
      await MobileAds.instance.initialize();
      if (kDebugMode && MonetizationConfig.debugTestDeviceIds.isNotEmpty) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(
            testDeviceIds: MonetizationConfig.debugTestDeviceIds,
          ),
        );
      }
      await _loadInterstitial();
    } catch (e) {
      _initFuture = null;
      if (kDebugMode) debugPrint('AdMob init failed: $e');
    }
  }

  Future<void> maybeShowInterstitial({
    required bool isPremium,
    required VoidCallback onComplete,
  }) async {
    _podcastOpensThisSession += 1;
    if (isPremium ||
        !MonetizationConfig.adsSupported ||
        !_shouldShowForOpen(_podcastOpensThisSession)) {
      onComplete();
      return;
    }

    final ad = _interstitial;
    if (ad == null) {
      unawaited(_loadInterstitial());
      onComplete();
      return;
    }

    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (shown) {
        shown.dispose();
        unawaited(_loadInterstitial());
        onComplete();
      },
      onAdFailedToShowFullScreenContent: (shown, error) {
        shown.dispose();
        unawaited(_loadInterstitial());
        onComplete();
      },
    );

    try {
      await ad.show();
    } catch (_) {
      ad.dispose();
      unawaited(_loadInterstitial());
      onComplete();
    }
  }

  static bool _shouldShowForOpen(int openCount) {
    final firstAt = MonetizationConfig.interstitialFirstAt;
    final every = MonetizationConfig.interstitialEvery;
    if (every <= 0 || openCount < firstAt) return false;
    return openCount % every == 0;
  }

  Future<void> _loadInterstitial() async {
    if (_loadingInterstitial ||
        !MonetizationConfig.adsSupported ||
        _interstitial != null) {
      return;
    }
    _loadingInterstitial = true;
    try {
      await InterstitialAd.load(
        adUnitId: MonetizationConfig.interstitialAdUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial = ad;
            _loadingInterstitial = false;
          },
          onAdFailedToLoad: (error) {
            if (kDebugMode) debugPrint('Interstitial failed: $error');
            _interstitial = null;
            _loadingInterstitial = false;
          },
        ),
      );
    } catch (e) {
      _loadingInterstitial = false;
      if (kDebugMode) debugPrint('Interstitial load error: $e');
    }
  }

  void dispose() {
    _interstitial?.dispose();
    _interstitial = null;
  }
}
