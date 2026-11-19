import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:url_launcher/url_launcher.dart';

const MethodChannel _playStoreChannel = MethodChannel(
  'com.yasmen.liste/play_store',
);

const String listePlayStorePackageId = 'com.yasmen.liste';

const String joyPlayStorePackageId = 'com.yasmen.joy';

const String reminderyPlayStorePackageId = 'com.yasmen.remindery';

const String pocketlyPlayStorePackageId = 'com.yasmen.pocketly';

const String playoPlayStorePackageId = 'com.yasmen.playo';

final InAppReview _inAppReview = InAppReview.instance;

Future<bool> requestListeStoreReview() async {
  try {
    if (!kIsWeb && Platform.isAndroid) {
      final available = await _inAppReview.isAvailable();

      if (available) {
        await _inAppReview.requestReview();
        return true;
      }
    }
  } catch (e) {
    debugPrint('Review error: $e');
  }

  return openAppOnPlayStore(listePlayStorePackageId);
}

Future<bool> openListeOnPlayStore() {
  return openAppOnPlayStore(listePlayStorePackageId);
}

Future<bool> openAppOnPlayStore(String packageId) async {
  if (packageId.isEmpty) {
    return false;
  }

  if (!kIsWeb && Platform.isAndroid) {
    try {
      final opened = await _playStoreChannel.invokeMethod<bool>(
        'openAppListing',
        {'packageId': packageId},
      );
      if (opened == true) return true;
    } catch (e) {
      debugPrint('Could not open Google Play app: $e');
    }
  }

  return _openPlayStoreWeb(packageId);
}

Future<bool> _openPlayStoreWeb(String packageId) async {
  try {
    final uri = Uri.parse(
      'https://play.google.com/store/apps/details?id=$packageId',
    );

    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (e) {
    debugPrint('Could not open Google Play web: $e');

    return false;
  }
}

Future<bool> openJoyOnPlayStore() {
  return openAppOnPlayStore(joyPlayStorePackageId);
}

Future<bool> openReminderyOnPlayStore() {
  return openAppOnPlayStore(reminderyPlayStorePackageId);
}

Future<bool> openPocketlyOnPlayStore() {
  return openAppOnPlayStore(pocketlyPlayStorePackageId);
}

Future<bool> openPlayoOnPlayStore() {
  return openAppOnPlayStore(playoPlayStorePackageId);
}
