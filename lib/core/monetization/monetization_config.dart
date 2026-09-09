import 'dart:io';

import 'package:flutter/foundation.dart';

/// Store products, Paymob checkout, and AdMob units for Rawi Premium.
///
/// Before you can earn money:
/// 1. AdMob (https://admob.google.com): create the Android/iOS apps, then
///    banner + interstitial ad units. Paste the IDs below.
///    Android App ID and `banner_home` are already set. Also set the App ID in
///    `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
/// 2. Paymob (https://accept.paymob.com): create card / wallet integrations,
///    then set secrets on the `paymob-premium` and `paymob-webhook` Edge
///    Functions. Never put the Paymob secret key in this app.
/// 3. Google Play / App Store IAP remains as a restore path for older buys.
///
/// Never ship [useTestAds] = true. Test IDs pay nothing and can get an
/// AdMob account limited if used in production traffic.
abstract final class MonetizationConfig {
  /// When true, ads stay off and every premium / creator lock is open.
  static const bool allFree = true;

  /// Extra switch to force Google test units even in a release build.
  /// Debug builds always use test banner/interstitial units via [kDebugMode].
  static const bool useTestAds = false;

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

  static int amountCentsFor(String productId) => priceEgpFor(productId) * 100;

  static Duration premiumDurationFor(String productId) {
    if (productId == yearlyProductId) return const Duration(days: 366);
    return const Duration(days: 31);
  }

  static const String paymobCurrency = 'EGP';
  static const String paymobFunctionName = 'paymob-premium';
  static const String paymobCheckoutHost = 'accept.paymob.com';
  static const String paymobReturnScheme = 'liste';
  static const String paymobReturnHost = 'paymob';

  /// Public key is optional in the client. The Edge Function returns the live
  /// key. Override only for local debugging:
  /// `--dart-define=PAYMOB_PUBLIC_KEY=egy_pk_...`
  static const String paymobPublicKey = String.fromEnvironment(
    'PAYMOB_PUBLIC_KEY',
  );

  static bool isFeatured(String productId) => productId == featuredProductId;

  static const int freeOfflineDownloadLimit = 3;
  static const int freeCreatorEpisodeLimit = 3;
  static const int freeCreatorArticleLimit = 3;
  static const int freeConcurrentChallenges = 2;
  static const int premiumConcurrentChallenges = 8;
  static const int freeStreakFreezesPerMonth = 0;
  static const int premiumStreakFreezesPerMonth = 2;
  static const int crossfadeSeconds = 3;
  static const double normalizeTargetGain = 0.6;

  /// Never lock these: search, background play, favorites, 3 reciters,
  /// 3 downloads, 3 publishes, likes/comments, and a basic duel.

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

  /// Interstitials on podcast opens 3, 6, 9, …
  static const int interstitialFirstAt = 3;
  static const int interstitialEvery = 3;

  /// AdMob hashed device IDs from logcat:
  /// `Use RequestConfiguration.Builder().setTestDeviceIds(...)`.
  /// Only applied in debug so store builds are unaffected.
  static const List<String> debugTestDeviceIds = [
    'AD488A00C7A51DDCBA3E885725C7956E',
  ];

  static const String androidAppId = 'ca-app-pub-6111585975150466~3566291552';
  static const String iosAppId = 'ca-app-pub-xxxxxxxxxxxxxxxx~xxxxxxxxxx';

  /// Google official Android test banner (`banner_home` uses production below).
  static const String testBannerAdUnitId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String productionBannerAdUnitId =
      'ca-app-pub-6111585975150466/5201328508';

  static const String androidBannerAdUnitId = productionBannerAdUnitId;
  static const String iosBannerAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';

  static const String testInterstitialAdUnitId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String productionInterstitialAdUnitId =
      'ca-app-pub-6111585975150466/6103346638';

  static const String androidInterstitialAdUnitId =
      productionInterstitialAdUnitId;
  static const String iosInterstitialAdUnitId =
      'ca-app-pub-xxxxxxxxxxxxxxxx/xxxxxxxxxx';

  static const String _testAndroidAppId =
      'ca-app-pub-3940256099942544~3347511713';
  static const String _testIosAppId = 'ca-app-pub-3940256099942544~1458002511';
  static const String _testIosBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String _testAndroidInterstitial = testInterstitialAdUnitId;
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';

  static bool get adsSupported {
    if (allFree) return false;
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  static bool get _useGoogleTestUnits =>
      kDebugMode || useTestAds;

  static String get bannerAdUnitId {
    if (!adsSupported) return '';
    if (_useGoogleTestUnits || _looksLikePlaceholder(_liveBannerId)) {
      return Platform.isIOS ? _testIosBanner : testBannerAdUnitId;
    }
    return _liveBannerId;
  }

  static String get interstitialAdUnitId {
    if (!adsSupported) return '';
    if (_useGoogleTestUnits || _looksLikePlaceholder(_liveInterstitialId)) {
      return Platform.isIOS ? _testIosInterstitial : _testAndroidInterstitial;
    }
    return _liveInterstitialId;
  }

  static String get appId {
    if (!adsSupported) return '';
    if (_looksLikePlaceholder(_liveAppId)) {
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
