import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class DividerWithText extends StatelessWidget {
  final String? text;

  const DividerWithText({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        children: [
          Expanded(child: Divider(color: HomePageTheme.hairline)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text ?? AppTexts.orDivider,
              style: TextStyle(
                color: HomePageTheme.inkMuted,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(child: Divider(color: HomePageTheme.hairline)),
        ],
      ),
    );
  }
}
