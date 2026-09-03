import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class InfoBox extends StatelessWidget {
  final String text;

  const InfoBox({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomePageTheme.surfaceMuted,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusSm),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: HomePageTheme.inkPrimary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: HomePageTheme.inkMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
