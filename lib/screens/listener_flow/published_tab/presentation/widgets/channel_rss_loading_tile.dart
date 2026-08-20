import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class ChannelRssLoadingTile extends StatelessWidget {
  const ChannelRssLoadingTile({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: HomePageTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: HomePageTheme.hairline),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Center(
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                color: AppColors.primary2,
                strokeWidth: 2.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
