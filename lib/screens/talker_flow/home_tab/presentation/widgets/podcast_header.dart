import 'package:flutter/material.dart';
import 'package:liste/core/utils/app_texts.dart';
import '../../../../../core/utils/app_text_styles.dart';
import '../../../../../core/utils/app_colors.dart';

class PodcastHeader extends StatelessWidget {
  final bool hasPodcast;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PodcastHeader({
    super.key,
    required this.hasPodcast,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final theme = Theme.of(context);
    return AppBar(
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      backgroundColor: theme.scaffoldBackgroundColor,
      centerTitle: true,
      title: Text(
        hasPodcast ? AppTexts.publishPodcastEpisode : AppTexts.createChannel,
        style:
            (isDark ? AppTextStyles.font14White : AppTextStyles.font16Black)
                .copyWith(fontWeight: FontWeight.bold),
      ),
      actions: hasPodcast
          ? [
              IconButton(
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_note_rounded,
                  color: AppColors.primary2,
                  size: 28,
                ),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                  size: 26,
                ),
              ),
              const SizedBox(width: 8),
            ]
          : null,
    );
  }
}
