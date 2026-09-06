import 'dart:io';

import 'package:flutter/foundation.dart';

/// Store products + AdMob units for Rawi Premium.
///
/// Before you can earn money:
/// 1. AdMob (https://admob.google.com): create the Android/iOS apps, then
///    banner + interstitial ad units. Paste the IDs below and set
///    [useTestAds] to false. Also replace the AdMob App ID in
///    `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
/// 2. Google Play Console → Monetize → Products → Subscriptions:
///    create `rawi_premium_monthly` (49 EGP / month) and
///    `rawi_premium_yearly` (299 EGP / year, featured).
/// 3. App Store Connect → Subscriptions: same product IDs and prices.
/// 4. Upload a build, then license testers can buy without being charged.
///
/// Never ship [useTestAds] = true. Test IDs pay nothing and can get an
/// AdMob account limited if used in production traffic.
abstract final class MonetizationConfig {
  /// Flip to false and fill [android*] / [ios*] IDs before a store release.
  static const bool useTestAds = true;

  static const String monthlyProductId = 'rawi_premium_monthly';
  static const String yearlyProductId = 'rawi_premium_yearly';

  static const Set<String> productIds = {monthlyProductId, yearlyProductId};

  /// Display prices shown in-app. Match these in Play Console / App Store.
  static const int monthlyPriceEgp = 49;
  static const int yearlyPriceEgp = 299;
  static const String featuredProductId = yearlyProductId;

  static int get yearlyEquivalentMonthlyEgp =>
      (yearlyPriceEgp / 12).round();

  static int get yearlySavingsPercent {
    final fullYear = monthlyPriceEgp * 12;
    if (fullYear <= yearlyPriceEgp) return 0;
    return (((fullYear - yearlyPriceEgp) / fullYear) * 100).round();
  }

  static int priceEgpFor(String productId) {
    if (productId == yearlyProductId) return yearlyPriceEgp;
    return monthlyPriceEgp;
  }

  static bool isFeatured(String productId) => productId == featuredProductId;

  static const int freeOfflineDownloadLimit = 3;
  static const int freeCreatorEpisodeLimit = 3;
  static const int freeCreatorArticleLimit = 3;

  static const String studioEffectClarity = 'e_volume:max,e_volume:10';
  static const String studioEffectRadio = 'e_pitch:-8,e_volume:30';
  static const String studioEffectPace = 'e_accelerate:5';
  static const String studioEffectReverb = 'e_echo:20';
  static const List<int> freeSleepTimerMinutes = [5, 10, 15];
  static const List<int> premiumSleepTimerMinutes = [
    5,
    10,
    15,
    30,
    45,
    60,
    90,
    120,
  ];
  static const List<double> freePlaybackSpeeds = [1.0, 1.25, 1.5, 2.0];
  static const List<double> premiumPlaybackSpeeds = [0.75, 1.75, 2.5];

  static int get yearlyDailyEgp => (yearlyPriceEgp / 365).ceil();

  /// Interstitials on podcast opens 2, 5, 8, … (skip the first, then every 3).
  static const int interstitialFirstAt = 2;
  static const int interstitialEvery = 3;

  /// AdMob hashed device IDs from logcat:
  /// `Use RequestConfiguration.Builder().setTestDeviceIds(...)`.
  /// Only applied in debug so store builds are unaffected.
  static const List<String> debugTestDeviceIds = [
    'AD488A00C7A51DDCBA3E885725C7956E',
  ];

  static const String androidAppId = 'ca-app-pub-xxxxxxxxxxxxxxxx~xxxxxxxxxx';
  static const String iosAppId = 'ca-app-pub-xxxxxxxxxxxxxxxx~xxxxxxxxxx';

  static const String androidBannerAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';
  static const String iosBannerAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';

  static const String androidInterstitialAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';
  static const String iosInterstitialAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';

  static const String _testAndroidAppId =
      'ca-app-pub-3940256099942544~3347511713';
  static const String _testIosAppId = 'ca-app-pub-3940256099942544~1458002511';
  static const String _testAndroidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';

  static bool get adsSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  static String get bannerAdUnitId {
    if (!adsSupported) return '';
    if (useTestAds || _looksLikePlaceholder(_liveBannerId)) {
      return Platform.isIOS ? _testIosBanner : _testAndroidBanner;
    }
    return _liveBannerId;
  }

  static String get interstitialAdUnitId {
    if (!adsSupported) return '';
    if (useTestAds || _looksLikePlaceholder(_liveInterstitialId)) {
      return Platform.isIOS ? _testIosInterstitial : _testAndroidInterstitial;
    }
    return _liveInterstitialId;
  }

  static String get appId {
    if (!adsSupported) return '';
    if (useTestAds || _looksLikePlaceholder(_liveAppId)) {
      return Platform.isIOS ? _testIosAppId : _testAndroidAppId;
    }
    return _liveAppId;
  }

  static String get _liveBannerId =>
      Platform.isIOS ? iosBannerAdUnitId : androidBannerAdUnitId;

  static String get _liveInterstitialId =>
      Platform.isIOS ? iosInterstitialAdUnitId : androidInterstitialAdUnitId;

  static String get _liveAppId => Platform.isIOS ? iosAppId : androidAppId;

  static bool _looksLikePlaceholder(String value) =>
      value.contains('xxxxxxxx') || value.trim().isEmpty;
}
