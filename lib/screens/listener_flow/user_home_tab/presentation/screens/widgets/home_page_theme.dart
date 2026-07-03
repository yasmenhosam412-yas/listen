import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

abstract final class HomePageTheme {
  static const double scrollCacheExtent = 320;

  static const Color canvas = Color(0xFFF6F9FC);
  static const Color surface = Colors.white;
  static const Color inkPrimary = Color(0xFF0F1419);
  static const Color hairline = Color(0xFFE2E8F0);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x12000000), blurRadius: 20, offset: Offset(0, 6)),
  ];

  static const List<BoxShadow> heroShadow = [
    BoxShadow(color: Color(0x282172B3), blurRadius: 28, offset: Offset(0, 10)),
  ];

  static ThemeData lightTheme(BuildContext context) {
    final base = Theme.of(context);
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    );
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: canvas,
      colorScheme: scheme,
      dividerColor: hairline,
    );
  }
}
