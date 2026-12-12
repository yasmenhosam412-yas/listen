import 'dart:io';

import 'package:flutter/foundation.dart';

/// Free-feature and AdMob configuration for Rawi.
///
/// Before you can earn money:
/// 1. AdMob (https://admob.google.com): create the Android/iOS apps, then
///    banner + interstitial ad units. Paste the IDs below.
///    Android App ID and `banner_home` are already set. Also set the App ID in
///    `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`.
///
/// Never ship [useTestAds] = true. Test IDs pay nothing and can get an
/// AdMob account limited if used in production traffic.
abstract final class MonetizationConfig {
  /// When true, ads stay off and every premium / creator lock is open.
  static const bool allFree = false;

  /// Payment and subscription are removed. Previously paid features stay open.
  static const bool subscriptionsEnabled = false;

  /// Sell offline downloads + Listen+ + Continue+; other premium gates stay open.
  static const bool sellListenerCoreOnly = true;

  /// Extra switch to force Google test units even in a release build.
  /// Debug builds always use test banner/interstitial units via [kDebugMode].
  static const bool useTestAds = false;

  static const int freeOfflineDownloadLimit = 3;
  static const int freeCreatorEpisodeLimit = 3;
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
