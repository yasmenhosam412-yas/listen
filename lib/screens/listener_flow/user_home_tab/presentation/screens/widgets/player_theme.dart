import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

abstract final class PlayerTheme {
  /// Kept in sync from the `MaterialApp` builder.
  static bool isDark = false;

  static Color get canvas => HomePageTheme.canvas;
  static Color get surface => HomePageTheme.surface;
  static Color get ink => HomePageTheme.inkPrimary;
  static Color get inkMuted => HomePageTheme.inkMuted;
  static Color get hairline => HomePageTheme.hairline;

  static LinearGradient get sheetGradient => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0xFF181410), Color(0xFF0E0C0A)]
            : const [Color(0xFFFFF8F0), Color(0xFFF4F0E8)],
      );

  static const LinearGradient playGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primary2],
  );

  static List<BoxShadow> get cardShadow => HomePageTheme.cardShadow;

  static List<BoxShadow> get artShadow => [
        BoxShadow(
          color: Color(isDark ? 0x99000000 : 0x33000000),
          blurRadius: 40,
          offset: const Offset(0, 22),
        ),
      ];

  static List<BoxShadow> get miniShadow => [
        BoxShadow(
          color: Color(isDark ? 0x73000000 : 0x1A000000),
          blurRadius: 24,
          offset: const Offset(0, 10),
        ),
      ];
}
