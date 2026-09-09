import 'dart:async';

import 'package:flutter/foundation.dart';

/// AdMob is not shipped while the app is fully free.
class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  Future<void> init() async {}

  Future<void> maybeShowInterstitial({
    required bool isPremium,
    required VoidCallback onComplete,
  }) async {
    onComplete();
  }

  void dispose() {}
}
