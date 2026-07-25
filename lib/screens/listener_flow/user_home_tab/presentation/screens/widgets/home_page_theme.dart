import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

abstract final class HomePageTheme {
  static const double scrollCacheExtent = 320;

  /// Reflects the currently active brightness. Kept in sync from the
  /// `MaterialApp` builder so the color getters below resolve correctly
  /// even for widgets rendered outside a [pageTheme] wrapper.
  static bool isDark = false;

  static Color get canvas =>
      isDark ? const Color(0xFF0B1220) : const Color(0xFFF3F7FC);
  static Color get surface =>
      isDark ? const Color(0xFF151D2E) : Colors.white;
  static Color get inkPrimary =>
      isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F1419);
  static Color get inkMuted =>
      isDark ? const Color(0xFF9AA6B2) : const Color(0xFF64748B);
  static Color get hairline =>
      isDark ? const Color(0xFF2C333B) : const Color(0xFFE2E8F0);

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Color(isDark ? 0x33000000 : 0x12000000),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> get heroShadow => [
    BoxShadow(
      color: Color(isDark ? 0x40000000 : 0x282172B3),
      blurRadius: 28,
      offset: const Offset(0, 10),
    ),
  ];

  /// Theme applied at the top of each listener tab. Adapts to the active
  /// brightness so dark mode propagates through these screens.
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
      cardColor: canvas,
      colorScheme: scheme,
      dividerColor: hairline,
    );
  }
}
