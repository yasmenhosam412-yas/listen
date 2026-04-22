import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_text_styles.dart';
import 'package:liste/core/utils/enums.dart';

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
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: _buildTypeButton(
              title: "Audio",
              icon: Icons.mic_none_rounded,
              isSelected: selectedType == ContentType.audio,
              onTap: () => onTypeChanged(ContentType.audio),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: "Video",
              icon: Icons.videocam_outlined,
              isSelected: selectedType == ContentType.video,
              onTap: () => onTypeChanged(ContentType.video),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: "YouTube",
              icon: Icons.play_circle_outline,
              isSelected: selectedType == ContentType.youtube,
              onTap: () => onTypeChanged(ContentType.youtube),
            ),
          ),
          Expanded(
            child: _buildTypeButton(
              title: "RSS",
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
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppColors.primary2 : Colors.grey,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: AppTextStyles.font14Black.copyWith(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? AppColors.primary2 : Colors.grey,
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
