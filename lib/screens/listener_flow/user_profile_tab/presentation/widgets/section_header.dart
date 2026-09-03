import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;
  final IconData? trailingIcon;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: HomePageTheme.inkPrimary,
            ),
          ),
        ),
        if (trailing != null || trailingIcon != null)
          Material(
            color: HomePageTheme.surfaceMuted,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTrailingTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (trailing != null)
                      Text(
                        trailing!,
                        style: TextStyle(
                          color: HomePageTheme.inkPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    if (trailing != null && trailingIcon != null)
                      const SizedBox(width: 6),
                    if (trailingIcon != null)
                      Icon(trailingIcon, size: 16, color: AppColors.primary2),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
