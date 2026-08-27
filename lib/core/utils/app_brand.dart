import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Localized product name (home screen + in-app wordmark).
class AppBrand {
  static const MethodChannel _localeChannel = MethodChannel(
    'com.yasmen.liste/locale',
  );

  static const String english = 'Rawi Podcast';
  static const String arabic = 'راوي بودكاست';
  static const String englishShort = 'Rawi';
  static const String arabicShort = 'راوي';
  static const String englishStudio = 'Rawi Studio';
  static const String arabicStudio = 'راوي ستوديو';

  static String nameFor(String languageCode) =>
      languageCode == 'ar' ? arabic : english;

  static String shortNameFor(String languageCode) =>
      languageCode == 'ar' ? arabicShort : englishShort;

  static String studioNameFor(String languageCode) =>
      languageCode == 'ar' ? arabicStudio : englishStudio;

  static Future<void> applyNativeLocale(Locale locale) async {
    if (kIsWeb) return;
    try {
      await _localeChannel.invokeMethod<void>(
        'setLocale',
        locale.languageCode,
      );
    } catch (_) {}
  }

  static Future<void> set(BuildContext context, Locale locale) async {
    await context.setLocale(locale);
    if (!context.mounted) return;
    await applyNativeLocale(locale);
  }

  static Future<void> toggle(BuildContext context) {
    final next = context.locale.languageCode == 'ar'
        ? const Locale('en')
        : const Locale('ar');
    return set(context, next);
  }
}
