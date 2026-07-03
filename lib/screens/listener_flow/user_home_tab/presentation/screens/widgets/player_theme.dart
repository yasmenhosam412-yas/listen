import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';

abstract final class PlayerTheme {
  static const Color canvas = Color(0xFFF0F6FB);
  static const Color surface = Colors.white;
  static const Color ink = Color(0xFF0F1419);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color hairline = Color(0xFFE2E8F0);

  static const LinearGradient sheetGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFEAF3FC), canvas],
  );

  static const LinearGradient playGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.primary, AppColors.primary2],
  );

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x14000000), blurRadius: 24, offset: Offset(0, 8)),
  ];

  static const List<BoxShadow> artShadow = [
    BoxShadow(color: Color(0x302172B3), blurRadius: 32, offset: Offset(0, 16)),
  ];

  static const List<BoxShadow> miniShadow = [
    BoxShadow(color: Color(0x18000000), blurRadius: 20, offset: Offset(0, 6)),
  ];
}
