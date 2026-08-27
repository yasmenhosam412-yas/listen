import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomeGreetingHeader extends StatelessWidget {
  const HomeGreetingHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.locale;
    return Text(
      timeBasedGreeting(),
      key: ValueKey('home_greeting_${locale.languageCode}'),
      style: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        height: 1.1,
        color: HomePageTheme.inkPrimary,
      ),
    );
  }
}
