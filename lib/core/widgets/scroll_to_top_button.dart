import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

/// Compact control that appears after the user scrolls down.
class ScrollToTopButton extends StatelessWidget {
  const ScrollToTopButton({
    super.key,
    required this.visible,
    required this.onPressed,
    this.bottom = 0,
  });

  final bool visible;
  final VoidCallback onPressed;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      bottom: bottom,
      child: IgnorePointer(
        ignoring: !visible,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: AnimatedScale(
            scale: visible ? 1 : 0.85,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: Material(
              elevation: 4,
              color: HomePageTheme.surface,
              shape: const CircleBorder(),
              shadowColor: Colors.black.withValues(alpha: 0.25),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onPressed();
                },
                child: Tooltip(
                  message: AppTexts.scrollToTop,
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.keyboard_arrow_up_rounded,
                      color: AppColors.primary2,
                      size: 28,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
