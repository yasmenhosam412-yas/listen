import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const String joyPlayStorePackageId = 'com.yasmen.joy';

const String joyPlayStoreWebUrl =
    'https://play.google.com/store/apps/details?id=$joyPlayStorePackageId';

const MethodChannel _playStoreChannel = MethodChannel('com.yasmen.liste/play_store');

/// Opens the Joy app install page in Google Play (Play Store app on Android).
Future<bool> openJoyOnPlayStore() async {
  if (Platform.isAndroid) {
    try {
      final opened = await _playStoreChannel.invokeMethod<bool>(
        'openAppListing',
        <String, String>{'packageId': joyPlayStorePackageId},
      );
      if (opened == true) return true;
    } on PlatformException {
      // Fall through to url_launcher.
    }
  }

  return _openWithUrlLauncher();
}

Future<bool> _openWithUrlLauncher() async {
  final marketUri = Uri.parse('market://details?id=$joyPlayStorePackageId');
  try {
    if (await launchUrl(marketUri, mode: LaunchMode.externalApplication)) {
      return true;
    }
  } catch (_) {}

  final webUri = Uri.parse(joyPlayStoreWebUrl);
  return launchUrl(webUri, mode: LaunchMode.externalApplication);
}
