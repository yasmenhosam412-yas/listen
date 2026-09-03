import 'package:flutter/material.dart';

import 'home_page_theme.dart';

class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.35,
        height: 1.2,
        color: HomePageTheme.inkPrimary,
      ),
    );
  }
}
