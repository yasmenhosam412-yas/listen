import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

/// Editorial studio palette for the listener flow.
abstract final class HomePageTheme {
  static const double scrollCacheExtent = 320;
  static const double radiusLg = 22;
  static const double radiusMd = 16;
  static const double radiusSm = 12;

  /// Reflects the currently active brightness. Kept in sync from the
  /// `MaterialApp` builder so the color getters below resolve correctly
  /// even for widgets rendered outside a [pageTheme] wrapper.
  static bool isDark = false;

  static Color get canvas =>
      isDark ? const Color(0xFF0E0C0A) : const Color(0xFFF4F0E8);
  static Color get surface =>
      isDark ? const Color(0xFF1A1714) : const Color(0xFFFFFBF6);
  static Color get surfaceMuted =>
      isDark ? const Color(0xFF221E1A) : const Color(0xFFEDE6DA);
  static Color get inkPrimary =>
      isDark ? const Color(0xFFF4EFE6) : const Color(0xFF1A1714);
  static Color get inkMuted =>
      isDark ? const Color(0xFFA89F93) : const Color(0xFF7A7268);
  static Color get hairline =>
      isDark ? const Color(0xFF2C2722) : const Color(0xFFE6DFD4);
  static Color get accent => AppColors.primary;
  static Color get accentDeep => AppColors.primary2;

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: Color(isDark ? 0x66000000 : 0x14000000),
          blurRadius: 18,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get heroShadow => [
        BoxShadow(
          color: Color(isDark ? 0x80000000 : 0x22000000),
          blurRadius: 28,
          offset: const Offset(0, 14),
        ),
      ];

  static ThemeData pageTheme(BuildContext context) {
    final base = Theme.of(context);
    final dark = base.brightness == Brightness.dark;
    isDark = dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: dark ? Brightness.dark : Brightness.light,
      surface: surface,
    );
    return base.copyWith(
      brightness: dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: surface,
      colorScheme: scheme,
      dividerColor: hairline,
    );
  }
}
