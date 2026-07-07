import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

abstract final class PlayerTheme {
  /// Kept in sync from the `MaterialApp` builder.
  static bool isDark = false;

  static Color get canvas =>
      isDark ? const Color(0xFF181A1F) : const Color(0xFFF0F6FB);
  static Color get surface =>
      isDark ? const Color(0xFF1E1E1E) : Colors.white;
  static Color get ink =>
      isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F1419);
  static Color get inkMuted =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get hairline =>
      isDark ? const Color(0xFF2C333B) : const Color(0xFFE2E8F0);

  static LinearGradient get sheetGradient => LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: isDark
        ? const [Color(0xFF20242B), Color(0xFF181A1F)]
        : const [Color(0xFFEAF3FC), Color(0xFFF0F6FB)],
  );

  static const LinearGradient playGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primary2],
  );

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Color(isDark ? 0x40000000 : 0x14000000),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];

  static List<BoxShadow> get artShadow => [
    BoxShadow(
      color: Color(isDark ? 0x50000000 : 0x302172B3),
      blurRadius: 32,
      offset: const Offset(0, 16),
    ),
  ];

  static List<BoxShadow> get miniShadow => [
    BoxShadow(
      color: Color(isDark ? 0x45000000 : 0x18000000),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];
}
