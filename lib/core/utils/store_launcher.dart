import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const String listePlayStorePackageId = 'com.yasmen.liste';
const String joyPlayStorePackageId = 'com.yasmen.joy';
const String reminderyPlayStorePackageId = 'com.yasmen.remindery';
const String pocketlyPlayStorePackageId = 'com.yasmen.pocketly';

const String listePlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$listePlayStorePackageId';

const String joyPlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$joyPlayStorePackageId';

const String reminderyPlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$reminderyPlayStorePackageId';

const String pocketlyPlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$pocketlyPlayStorePackageId';

const MethodChannel _playStoreChannel = MethodChannel('com.yasmen.liste/play_store');

/// Opens this app's listing in Google Play so the user can rate it.
Future<bool> openListeOnPlayStore() =>
    openAppOnPlayStore(listePlayStorePackageId);

/// Shows Google Play's in-app rating sheet. Falls back to the store listing
/// when Play does not display the sheet (quota, sideload, missing Play).
Future<bool> requestListeStoreReview() async {
  try {
    final shown = await _playStoreChannel.invokeMethod<bool>('requestReview');
    if (shown == true && !kDebugMode) return true;
  } on PlatformException {
    // Fall through to the store listing.
  } on MissingPluginException {
    // Fall through to the store listing.
  }
  return openListeOnPlayStore();
}

/// Opens the Joy app install page in Google Play (Play Store app on Android).
Future<bool> openJoyOnPlayStore() =>
    openAppOnPlayStore(joyPlayStorePackageId);

/// Opens the Remindery app install page in Google Play.
Future<bool> openReminderyOnPlayStore() =>
    openAppOnPlayStore(reminderyPlayStorePackageId);

/// Opens the Pocketly app install page in Google Play.
Future<bool> openPocketlyOnPlayStore() =>
    openAppOnPlayStore(pocketlyPlayStorePackageId);

Future<bool> openAppOnPlayStore(String packageId) async {
  if (Platform.isAndroid) {
    try {
      final opened = await _playStoreChannel.invokeMethod<bool>(
        'openAppListing',
        <String, String>{'packageId': packageId},
      );
      if (opened == true) return true;
    } on PlatformException {
      // Fall through to url_launcher.
    }
  }

  return _openWithUrlLauncher(packageId);
}

Future<bool> _openWithUrlLauncher(String packageId) async {
  final marketUri = Uri.parse('market://details?id=$packageId');
  try {
    if (await launchUrl(marketUri, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } catch (_) {}

  final webUri = Uri.parse(
    'https://play.google.com/store/apps/details?id=$packageId',
  );
  return launchUrl(webUri, mode: LaunchMode.externalApplication);
}
