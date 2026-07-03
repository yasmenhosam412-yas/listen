import 'package:flutter/material.dart';

import '../home_page_utils.dart';
import 'home_page_theme.dart';

class HomeGreetingHeader extends StatelessWidget {
  const HomeGreetingHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      timeBasedGreeting(),
      style: const TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
        height: 1.1,
        color: HomePageTheme.inkPrimary,
      ),
    );
  }
}
