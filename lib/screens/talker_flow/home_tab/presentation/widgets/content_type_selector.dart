import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class ContentTypeSelector extends StatelessWidget {
  final ContentType selectedType;
  final Function(ContentType) onTypeChanged;
  final bool rssLocked;
  final VoidCallback? onRssLocked;

  const ContentTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
    this.rssLocked = false,
    this.onRssLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(HomePageTheme.radiusMd),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeButton(
              title: AppTexts.contentTypeAudio,
              icon: Icons.mic_none_rounded,
              isSelected: selectedType == ContentType.audio,
              onTap: () => onTypeChanged(ContentType.audio),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: AppTexts.video,
              icon: Icons.videocam_outlined,
              isSelected: selectedType == ContentType.video,
              onTap: () => onTypeChanged(ContentType.video),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: AppTexts.youtube,
              icon: Icons.play_circle_outline,
              isSelected: selectedType == ContentType.youtube,
              onTap: () => onTypeChanged(ContentType.youtube),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: AppTexts.contentTypeRss,
              icon: rssLocked ? Icons.lock_rounded : Icons.rss_feed_rounded,
              isSelected: selectedType == ContentType.rss,
              onTap: () {
                if (rssLocked) {
                  onRssLocked?.call();
                  return;
                }
                onTypeChanged(ContentType.rss);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeButton({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final fg = isSelected ? HomePageTheme.canvas : HomePageTheme.inkMuted;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? HomePageTheme.inkPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(HomePageTheme.radiusSm),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: fg),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: fg,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
