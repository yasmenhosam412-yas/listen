import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class StudioProcessingOverlay extends StatelessWidget {
  final VoidCallback onCancel;
  const StudioProcessingOverlay({super.key, required this.onCancel});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.canvas.withValues(alpha: 0.94),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 64,
              height: 64,
              child: CircularProgressIndicator(
                color: HomePageTheme.inkPrimary,
                strokeWidth: 5,
                strokeCap: StrokeCap.round,
              ),
            ),
            const SizedBox(height: 28),
            Text(
              AppTexts.masteringEpisode.toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
                fontSize: 18,
                color: HomePageTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              AppTexts.applyingFxSyncing,
              style: TextStyle(
                color: HomePageTheme.inkMuted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            TextButton(
              onPressed: onCancel,
              child: Text(
                AppTexts.cancel,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: HomePageTheme.inkMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
