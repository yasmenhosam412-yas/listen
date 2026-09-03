import 'package:flutter/material.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PublishingOverlay extends StatelessWidget {
  final double progress;
  final String status;
  final VoidCallback onCancel;

  const PublishingOverlay({
    super.key,
    required this.progress,
    required this.status,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: HomePageTheme.canvas.withValues(alpha: 0.92),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(30),
          margin: const EdgeInsets.symmetric(horizontal: 40),
          decoration: BoxDecoration(
            color: HomePageTheme.surface,
            borderRadius: BorderRadius.circular(HomePageTheme.radiusLg),
            border: Border.all(color: HomePageTheme.hairline),
            boxShadow: HomePageTheme.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: CircularProgressIndicator(
                      value: progress,
                      color: HomePageTheme.inkPrimary,
                      strokeWidth: 8,
                      backgroundColor: HomePageTheme.surfaceMuted,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Text(
                    "${(progress * 100).toInt()}%",
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: HomePageTheme.inkPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                status,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: HomePageTheme.inkPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Please wait while we process your file",
                style: TextStyle(
                  color: HomePageTheme.inkMuted,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: onCancel,
                  child: const Text(
                    "Cancel Upload",
                    style: TextStyle(
                      color: Color(0xFFC44536),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
