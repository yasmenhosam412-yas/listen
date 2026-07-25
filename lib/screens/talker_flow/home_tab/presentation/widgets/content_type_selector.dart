import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/enums.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class ContentTypeSelector extends StatelessWidget {
  final ContentType selectedType;
  final Function(ContentType) onTypeChanged;

  const ContentTypeSelector({
    super.key,
    required this.selectedType,
    required this.onTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: HomePageTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HomePageTheme.hairline),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeButton(
              title: 'Audio',
              icon: Icons.mic_none_rounded,
              isSelected: selectedType == ContentType.audio,
              onTap: () => onTypeChanged(ContentType.audio),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: 'Video',
              icon: Icons.videocam_outlined,
              isSelected: selectedType == ContentType.video,
              onTap: () => onTypeChanged(ContentType.video),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: 'YouTube',
              icon: Icons.play_circle_outline,
              isSelected: selectedType == ContentType.youtube,
              onTap: () => onTypeChanged(ContentType.youtube),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: 'RSS',
              icon: Icons.rss_feed_rounded,
              isSelected: selectedType == ContentType.rss,
              onTap: () => onTypeChanged(ContentType.rss),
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.primary2],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? Colors.white : HomePageTheme.inkMuted,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? Colors.white : HomePageTheme.inkMuted,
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
