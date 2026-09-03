import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomeGreetingHeader extends StatelessWidget {
  const HomeGreetingHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppTexts.appNameShort.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.8,
            color: HomePageTheme.inkMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          timeBasedGreeting(),
          key: ValueKey('home_greeting_${locale.languageCode}'),
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            height: 1.08,
            color: HomePageTheme.inkPrimary,
          ),
        ),
      ],
    );
  }
}
